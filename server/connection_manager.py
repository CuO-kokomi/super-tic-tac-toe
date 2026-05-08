import asyncio
import json
import time
from typing import Dict, Optional
from fastapi import WebSocket
from server.config import HEARTBEAT_TIMEOUT


class ConnectionManager:
    def __init__(self):
        self.active_connections: Dict[str, WebSocket] = {}
        self.last_heartbeat: Dict[str, float] = {}

    async def connect(self, player_id: str, websocket: WebSocket):
        await websocket.accept()
        self.active_connections[player_id] = websocket
        self.last_heartbeat[player_id] = time.time()

    def disconnect(self, player_id: str):
        self.active_connections.pop(player_id, None)
        self.last_heartbeat.pop(player_id, None)

    def update_heartbeat(self, player_id: str):
        self.last_heartbeat[player_id] = time.time()

    def is_stale(self, player_id: str) -> bool:
        last = self.last_heartbeat.get(player_id, 0)
        return (time.time() - last) > HEARTBEAT_TIMEOUT

    async def send_to_player(self, player_id: str, message: dict):
        ws = self.active_connections.get(player_id)
        if ws:
            try:
                await ws.send_json(message)
            except Exception:
                self.disconnect(player_id)

    async def send_to_room(self, player_ids: list, message: dict, exclude: Optional[str] = None):
        for pid in player_ids:
            if pid != exclude:
                await self.send_to_player(pid, message)

    def is_connected(self, player_id: str) -> bool:
        return player_id in self.active_connections
