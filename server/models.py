from typing import Optional, List
from pydantic import BaseModel
from enum import Enum


class RoomState(str, Enum):
    WAITING = "waiting"
    PLAYING = "playing"
    FINISHED = "finished"
    REMATCH_PENDING = "rematch_pending"


# --- Client -> Server messages ---

class CreateRoomMessage(BaseModel):
    type: str = "create_room"
    player_name: str


class JoinRoomMessage(BaseModel):
    type: str = "join_room"
    room_code: str
    player_name: str


class ReconnectMessage(BaseModel):
    type: str = "reconnect"
    room_code: str
    player_id: str


class MoveMessage(BaseModel):
    type: str = "move"
    position: int


class RematchRequestMessage(BaseModel):
    type: str = "rematch_request"


class LeaveRoomMessage(BaseModel):
    type: str = "leave_room"


class HeartbeatMessage(BaseModel):
    type: str = "heartbeat"
    timestamp: float


# --- Server -> Client messages ---

class RoomCreatedMessage(BaseModel):
    type: str = "room_created"
    room_code: str
    player_id: str
    player_symbol: str


class RoomJoinedMessage(BaseModel):
    type: str = "room_joined"
    room_code: str
    player_id: str
    player_symbol: str
    opponent_name: str


class OpponentJoinedMessage(BaseModel):
    type: str = "opponent_joined"
    opponent_name: str


class GameStartMessage(BaseModel):
    type: str = "game_start"
    first_turn: str
    your_symbol: str


class GameStateMessage(BaseModel):
    type: str = "game_state"
    board: List[int]
    piece_order_x: List[int]
    piece_order_o: List[int]
    current_turn: str
    your_symbol: str
    move_count: int


class MoveMadeMessage(BaseModel):
    type: str = "move_made"
    position: int
    symbol: str
    disappeared: Optional[int] = None
    current_turn: str


class GameOverMessage(BaseModel):
    type: str = "game_over"
    winner: Optional[str] = None
    win_line: Optional[List[int]] = None
    reason: str
    your_wins: int = 0
    your_losses: int = 0


class OpponentDisconnectedMessage(BaseModel):
    type: str = "opponent_disconnected"
    reconnect_timeout: int = 30


class OpponentReconnectedMessage(BaseModel):
    type: str = "opponent_reconnected"
    message: str = "Opponent reconnected"


class RematchOfferedMessage(BaseModel):
    type: str = "rematch_offered"


class RematchConfirmedMessage(BaseModel):
    type: str = "rematch_confirmed"
    first_turn: str
    your_symbol: str


class ErrorMessage(BaseModel):
    type: str = "error"
    code: str
    message: str


class HeartbeatAckMessage(BaseModel):
    type: str = "heartbeat_ack"
    timestamp: float
