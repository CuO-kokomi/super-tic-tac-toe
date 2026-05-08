class GameState {
  final List<int> board;
  final List<int> pieceOrderX;
  final List<int> pieceOrderO;
  final String currentTurn;
  final String mySymbol;
  final String myName;
  final String roomCode;
  final String playerId;
  final String opponentName;
  final String? winner;
  final List<int>? winLine;
  final String? reason;
  final int wins;
  final int losses;
  final bool opponentConnected;
  final int moveCount;

  const GameState({
    this.board = const [0, 0, 0, 0, 0, 0, 0, 0, 0],
    this.pieceOrderX = const [],
    this.pieceOrderO = const [],
    this.currentTurn = 'X',
    this.mySymbol = 'X',
    this.myName = '',
    this.roomCode = '',
    this.playerId = '',
    this.opponentName = '',
    this.winner,
    this.winLine,
    this.reason,
    this.wins = 0,
    this.losses = 0,
    this.opponentConnected = true,
    this.moveCount = 0,
  });

  bool get isMyTurn => currentTurn == mySymbol;

  int? get oldestX =>
      pieceOrderX.length >= 3 ? pieceOrderX[0] : null;
  int? get oldestO =>
      pieceOrderO.length >= 3 ? pieceOrderO[0] : null;

  int? getOldestPiece(String symbol) {
    if (symbol == 'X') return oldestX;
    return oldestO;
  }

  GameState copyWith({
    List<int>? board,
    List<int>? pieceOrderX,
    List<int>? pieceOrderO,
    String? currentTurn,
    String? mySymbol,
    String? myName,
    String? roomCode,
    String? playerId,
    String? opponentName,
    String? winner,
    List<int>? winLine,
    String? reason,
    int? wins,
    int? losses,
    bool? opponentConnected,
    int? moveCount,
    bool clearWinner = false,
    bool clearWinLine = false,
    bool clearReason = false,
    bool clearBoard = false,
    bool clearPieceOrders = false,
  }) {
    return GameState(
      board: clearBoard ? List.filled(9, 0) : (board ?? this.board),
      pieceOrderX: clearPieceOrders ? [] : (pieceOrderX ?? this.pieceOrderX),
      pieceOrderO: clearPieceOrders ? [] : (pieceOrderO ?? this.pieceOrderO),
      currentTurn: currentTurn ?? this.currentTurn,
      mySymbol: mySymbol ?? this.mySymbol,
      myName: myName ?? this.myName,
      roomCode: roomCode ?? this.roomCode,
      playerId: playerId ?? this.playerId,
      opponentName: opponentName ?? this.opponentName,
      winner: clearWinner ? null : (winner ?? this.winner),
      winLine: clearWinLine ? null : (winLine ?? this.winLine),
      reason: clearReason ? null : (reason ?? this.reason),
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      opponentConnected: opponentConnected ?? this.opponentConnected,
      moveCount: moveCount ?? this.moveCount,
    );
  }
}
