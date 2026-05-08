from collections import deque
from typing import Optional, List, Tuple
from dataclasses import dataclass, field
from server.config import MAX_PIECES_PER_PLAYER

WIN_LINES = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8],
    [0, 3, 6], [1, 4, 7], [2, 5, 8],
    [0, 4, 8], [2, 4, 6],
]

SYMBOL_MAP = {"X": 1, "O": 2}
INT_MAP = {0: None, 1: "X", 2: "O"}


@dataclass
class MoveResult:
    position: int
    symbol: str
    disappeared: Optional[int] = None
    winner: Optional[str] = None
    win_line: Optional[List[int]] = None


class Game:
    def __init__(self):
        self.board: List[int] = [0] * 9
        self.piece_order: dict = {"X": deque(), "O": deque()}
        self.current_turn: str = "X"
        self.move_count: int = 0
        self.winner: Optional[str] = None
        self.win_line: Optional[List[int]] = None

    def place_piece(self, position: int, symbol: str) -> MoveResult:
        if self.winner:
            return MoveResult(position, symbol, winner=self.winner, win_line=self.win_line)
        if symbol != self.current_turn:
            return MoveResult(position, symbol)
        if not (0 <= position <= 8):
            return MoveResult(position, symbol)
        if self.board[position] != 0:
            return MoveResult(position, symbol)

        self.board[position] = SYMBOL_MAP[symbol]
        self.piece_order[symbol].append(position)
        self.move_count += 1

        disappeared = None
        if len(self.piece_order[symbol]) > MAX_PIECES_PER_PLAYER:
            disappeared = self.piece_order[symbol].popleft()
            self.board[disappeared] = 0

        win_line = self._check_win(SYMBOL_MAP[symbol])
        if win_line:
            self.winner = symbol
            self.win_line = win_line
        else:
            self.current_turn = "O" if symbol == "X" else "X"

        return MoveResult(position, symbol, disappeared, self.winner, self.win_line)

    def _check_win(self, symbol_int: int) -> Optional[List[int]]:
        for line in WIN_LINES:
            if all(self.board[pos] == symbol_int for pos in line):
                return line
        return None

    def get_piece_order_list(self, symbol: str) -> List[int]:
        return list(self.piece_order[symbol])

    def reset(self):
        self.board = [0] * 9
        self.piece_order = {"X": deque(), "O": deque()}
        self.current_turn = "X"
        self.move_count = 0
        self.winner = None
        self.win_line = None
