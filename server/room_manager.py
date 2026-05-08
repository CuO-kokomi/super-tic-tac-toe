import asyncio
import random
import uuid
from datetime import datetime
from typing import Dict, Optional
from dataclasses import dataclass, field
from server.config import DISCONNECT_TIMEOUT, ROOM_CODE_LENGTH
from server.game_logic import Game
from server.models import RoomState
from server.connection_manager import ConnectionManager


@dataclass
class Player:
    id: str
    name: str
    symbol: str
    connected: bool = True
    disconnected_at: Optional[datetime] = None
    wins: int = 0
    losses: int = 0


@dataclass
class Room:
    code: str
    players: Dict[str, Player] = field(default_factory=dict)
    state: RoomState = RoomState.WAITING
    game: Optional[Game] = None
    created_at: datetime = field(default_factory=datetime.now)
    rematch_requests: set = field(default_factory=set)
    disconnect_task: Optional[asyncio.Task] = None


class RoomManager:
    def __init__(self, connection_manager: ConnectionManager):
        self.rooms: Dict[str, Room] = {}
        self.player_to_room: Dict[str, str] = {}
        self.cm = connection_manager

    def _generate_room_code(self) -> str:
        existing = set(self.rooms.keys())
        while True:
            code = f"{random.randint(0, 10**ROOM_CODE_LENGTH - 1):0{ROOM_CODE_LENGTH}d}"
            if code not in existing:
                return code

    async def create_room(self, player_name: str) -> dict:
        player_id = str(uuid.uuid4())
        code = self._generate_room_code()
        player = Player(id=player_id, name=player_name, symbol="X")
        room = Room(code=code)
        room.players[player_id] = player
        self.rooms[code] = room
        self.player_to_room[player_id] = code

        return {
            "type": "room_created",
            "room_code": code,
            "player_id": player_id,
            "player_symbol": "X",
        }

    async def join_room(self, room_code: str, player_name: str) -> tuple:
        room = self.rooms.get(room_code)
        if not room:
            return None, {"type": "error", "code": "ROOM_NOT_FOUND", "message": "房间不存在"}
        if len(room.players) >= 2:
            return None, {"type": "error", "code": "ROOM_FULL", "message": "房间已满"}
        if room.state not in (RoomState.WAITING, RoomState.REMATCH_PENDING):
            return None, {"type": "error", "code": "ROOM_BUSY", "message": "房间正在游戏中"}

        player_id = str(uuid.uuid4())
        player = Player(id=player_id, name=player_name, symbol="O")
        room.players[player_id] = player
        self.player_to_room[player_id] = room_code

        creator = [p for p in room.players.values() if p.id != player_id][0]

        await self.cm.send_to_player(creator.id, {
            "type": "opponent_joined",
            "opponent_name": player_name,
        })

        room_msg = {
            "type": "room_joined",
            "room_code": room_code,
            "player_id": player_id,
            "player_symbol": "O",
            "opponent_name": creator.name,
        }
        return player_id, room_msg

    async def start_game(self, room_code: str):
        room = self.rooms.get(room_code)
        if not room or len(room.players) < 2:
            return

        room.game = Game()
        room.state = RoomState.PLAYING
        room.rematch_requests.clear()

        players = list(room.players.values())
        for p in players:
            await self.cm.send_to_player(p.id, {
                "type": "game_start",
                "first_turn": "X",
                "your_symbol": p.symbol,
            })

    async def handle_move(self, player_id: str, position: int) -> Optional[dict]:
        room_code = self.player_to_room.get(player_id)
        if not room_code:
            return {"type": "error", "code": "NOT_IN_ROOM", "message": "你不在任何房间中"}

        room = self.rooms.get(room_code)
        if not room or not room.game or room.state != RoomState.PLAYING:
            return {"type": "error", "code": "GAME_NOT_ACTIVE", "message": "游戏未开始"}

        player = room.players.get(player_id)
        if not player:
            return {"type": "error", "code": "INVALID_PLAYER", "message": "无效玩家"}

        result = room.game.place_piece(position, player.symbol)

        if result.winner is None and result.disappeared is None and room.game.current_turn == player.symbol:
            return {"type": "error", "code": "INVALID_MOVE", "message": "无效落子"}

        move_msg = {
            "type": "move_made",
            "position": result.position,
            "symbol": result.symbol,
            "disappeared": result.disappeared,
            "current_turn": room.game.current_turn,
        }
        pids = list(room.players.keys())
        await self.cm.send_to_room(pids, move_msg)

        if result.winner:
            room.state = RoomState.FINISHED
            winner = room.players[player_id]
            winner.wins += 1
            loser_id = [pid for pid in pids if pid != player_id][0]
            room.players[loser_id].losses += 1

            for p in room.players.values():
                await self.cm.send_to_player(p.id, {
                    "type": "game_over",
                    "winner": result.winner,
                    "win_line": result.win_line,
                    "reason": "win",
                    "your_wins": p.wins,
                    "your_losses": p.losses,
                })

        return None

    async def handle_rematch(self, player_id: str):
        room_code = self.player_to_room.get(player_id)
        if not room_code:
            return

        room = self.rooms.get(room_code)
        if not room or room.state != RoomState.FINISHED:
            return

        room.rematch_requests.add(player_id)

        pids = list(room.players.keys())
        other_id = [pid for pid in pids if pid != player_id][0]
        await self.cm.send_to_player(other_id, {"type": "rematch_offered"})

        if len(room.rematch_requests) >= 2:
            for p in room.players.values():
                p.symbol = "O" if p.symbol == "X" else "X"
            room.game = Game()
            room.state = RoomState.PLAYING
            room.rematch_requests.clear()

            for p in room.players.values():
                await self.cm.send_to_player(p.id, {
                    "type": "rematch_confirmed",
                    "first_turn": "X",
                    "your_symbol": p.symbol,
                })

    async def handle_disconnect(self, player_id: str):
        room_code = self.player_to_room.get(player_id)
        if not room_code:
            return

        room = self.rooms.get(room_code)
        if not room:
            return

        player = room.players.get(player_id)
        if not player:
            return

        player.connected = False
        player.disconnected_at = datetime.now()
        self.cm.disconnect(player_id)

        pids = list(room.players.keys())
        other_id = [pid for pid in pids if pid != player_id][0]

        await self.cm.send_to_player(other_id, {
            "type": "opponent_disconnected",
            "reconnect_timeout": DISCONNECT_TIMEOUT,
        })

        async def timeout_kick():
            await asyncio.sleep(DISCONNECT_TIMEOUT)
            if not player.connected and room.code in self.rooms:
                p = room.players.get(other_id)
                if p:
                    p.wins += 1
                    await self.cm.send_to_player(other_id, {
                        "type": "game_over",
                        "winner": p.symbol,
                        "win_line": None,
                        "reason": "disconnect",
                        "your_wins": p.wins,
                        "your_losses": p.losses,
                    })
                room.state = RoomState.FINISHED

        room.disconnect_task = asyncio.create_task(timeout_kick())

    async def handle_reconnect(self, player_id: str, room_code: str, websocket) -> Optional[dict]:
        room = self.rooms.get(room_code)
        if not room:
            return {"type": "error", "code": "ROOM_NOT_FOUND", "message": "房间不存在"}

        player = room.players.get(player_id)
        if not player:
            return {"type": "error", "code": "INVALID_PLAYER", "message": "无效玩家"}

        if not player.connected:
            player.connected = True
            player.disconnected_at = None

            if room.disconnect_task:
                room.disconnect_task.cancel()
                room.disconnect_task = None

            pids = list(room.players.keys())
            other_id = [pid for pid in pids if pid != player_id][0]
            await self.cm.send_to_player(other_id, {
                "type": "opponent_reconnected",
                "message": "Opponent reconnected",
            })

        self.cm.active_connections[player_id] = websocket
        from server.config import HEARTBEAT_TIMEOUT
        import time
        self.cm.last_heartbeat[player_id] = time.time()

        if room.game:
            return {
                "type": "game_state",
                "board": room.game.board,
                "piece_order_x": room.game.get_piece_order_list("X"),
                "piece_order_o": room.game.get_piece_order_list("O"),
                "current_turn": room.game.current_turn,
                "your_symbol": player.symbol,
                "move_count": room.game.move_count,
            }

        return None

    async def handle_leave(self, player_id: str):
        room_code = self.player_to_room.get(player_id)
        if not room_code:
            return

        room = self.rooms.get(room_code)
        if not room:
            return

        pids = list(room.players.keys())
        other_id = [pid for pid in pids if pid != player_id][0]

        if room.state == RoomState.PLAYING:
            other = room.players.get(other_id)
            if other:
                other.wins += 1
                await self.cm.send_to_player(other_id, {
                    "type": "game_over",
                    "winner": other.symbol,
                    "win_line": None,
                    "reason": "forfeit",
                    "your_wins": other.wins,
                    "your_losses": other.losses,
                })

        self._cleanup_player(player_id)

    def _cleanup_player(self, player_id: str):
        room_code = self.player_to_room.pop(player_id, None)
        self.cm.disconnect(player_id)
        if room_code:
            room = self.rooms.get(room_code)
            if room:
                room.players.pop(player_id, None)
                if not room.players:
                    if room.disconnect_task:
                        room.disconnect_task.cancel()
                    self.rooms.pop(room_code, None)

    def get_room_code(self, player_id: str) -> Optional[str]:
        return self.player_to_room.get(player_id)

    def get_player(self, player_id: str) -> Optional[Player]:
        room_code = self.player_to_room.get(player_id)
        if room_code:
            room = self.rooms.get(room_code)
            if room:
                return room.players.get(player_id)
        return None
