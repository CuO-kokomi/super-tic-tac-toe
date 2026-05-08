import asyncio
import json
import sys
import os
import time
from contextlib import asynccontextmanager
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from server.config import HOST, PORT, HEARTBEAT_INTERVAL, ROOM_CLEANUP_INTERVAL, ROOM_IDLE_TIMEOUT
from server.connection_manager import ConnectionManager
from server.room_manager import RoomManager

cm = ConnectionManager()
rm = RoomManager(cm)


async def cleanup_idle_rooms():
    while True:
        await asyncio.sleep(ROOM_CLEANUP_INTERVAL)
        now = time.time()
        to_remove = []
        for code, room in rm.rooms.items():
            all_disconnected = all(not p.connected for p in room.players.values())
            if all_disconnected and room.players:
                oldest = min(
                    (p.disconnected_at for p in room.players.values() if p.disconnected_at),
                    default=None,
                )
                if oldest and (now - oldest.timestamp()) > ROOM_IDLE_TIMEOUT:
                    to_remove.append(code)
            elif not room.players:
                to_remove.append(code)
        for code in to_remove:
            for pid in list(rm.rooms[code].players.keys()):
                rm._cleanup_player(pid)


@asynccontextmanager
async def lifespan(app):
    task = asyncio.create_task(cleanup_idle_rooms())
    yield
    task.cancel()


app = FastAPI(lifespan=lifespan)


@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):
    await websocket.accept()
    player_id = None

    try:
        while True:
            try:
                data = await asyncio.wait_for(websocket.receive_json(), timeout=HEARTBEAT_INTERVAL + 5)
            except asyncio.TimeoutError:
                if player_id and cm.is_stale(player_id):
                    await rm.handle_disconnect(player_id)
                    player_id = None
                continue

            msg_type = data.get("type")

            if msg_type == "create_room":
                result = await rm.create_room(data.get("player_name", "Player"))
                player_id = result["player_id"]
                cm.active_connections[player_id] = websocket
                cm.last_heartbeat[player_id] = time.time()
                await cm.send_to_player(player_id, result)

            elif msg_type == "join_room":
                pid, result = await rm.join_room(
                    data.get("room_code", ""), data.get("player_name", "Player")
                )
                if pid:
                    player_id = pid
                    cm.active_connections[player_id] = websocket
                    cm.last_heartbeat[player_id] = time.time()
                    await cm.send_to_player(player_id, result)
                    room_code = data.get("room_code", "")
                    room = rm.rooms.get(room_code)
                    if room and len(room.players) >= 2:
                        await rm.start_game(room_code)
                else:
                    await websocket.send_json(result)

            elif msg_type == "reconnect":
                pid = data.get("player_id", "")
                room_code = data.get("room_code", "")
                result = await rm.handle_reconnect(pid, room_code, websocket)
                if result:
                    player_id = pid
                    await cm.send_to_player(player_id, result)

            elif msg_type == "move":
                if player_id:
                    error = await rm.handle_move(player_id, data.get("position", -1))
                    if error:
                        await cm.send_to_player(player_id, error)

            elif msg_type == "rematch_request":
                if player_id:
                    await rm.handle_rematch(player_id)

            elif msg_type == "leave_room":
                if player_id:
                    await rm.handle_leave(player_id)
                    player_id = None

            elif msg_type == "heartbeat":
                if player_id:
                    cm.update_heartbeat(player_id)
                    await cm.send_to_player(player_id, {
                        "type": "heartbeat_ack",
                        "timestamp": data.get("timestamp", time.time()),
                    })

    except WebSocketDisconnect:
        if player_id:
            await rm.handle_disconnect(player_id)
    except Exception:
        if player_id:
            await rm.handle_disconnect(player_id)


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host=HOST, port=PORT)
