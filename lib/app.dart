import 'package:flutter/material.dart';
import 'models/game_state.dart';
import 'services/ws_service.dart';
import 'screens/connect_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/game_screen.dart';
import 'screens/result_screen.dart';

class SuperTicTacToeApp extends StatelessWidget {
  const SuperTicTacToeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Super 井字棋',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF3498DB),
          secondary: Color(0xFFE74C3C),
          surface: Color(0xFF2C2C54),
        ),
        fontFamily: 'Arial',
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with TickerProviderStateMixin {
  final WsService _ws = WsService();
  GameState _state = const GameState();

  int _screenIndex = 0;
  String? _errorMessage;
  int _errorScreen = 0;
  // 0=connect, 1=lobby, 2=game, 3=result

  @override
  void initState() {
    super.initState();
    _ws.statusStream.listen((status) {
      if (status == WsStatus.connected) {
        setState(() => _screenIndex = 1);
      } else if (status == WsStatus.error) {
        setState(() {
          _errorMessage = '连接失败，请检查服务器地址';
          _errorScreen = 0;
        });
      } else if (status == WsStatus.disconnected) {
        setState(() {
          _errorMessage = '与服务器断开连接';
          _errorScreen = _screenIndex == 0 ? 0 : 1;
        });
      }
    });

    _ws.messageStream.listen(_handleMessage);
  }

  @override
  void dispose() {
    _ws.dispose();
    super.dispose();
  }

  Future<void> _connect(String host) async {
    await _ws.connect(host);
  }

  void _send(Map<String, dynamic> msg) {
    _ws.send(msg);
  }

  void _handleMessage(Map<String, dynamic> msg) {
    final type = msg['type'] as String?;

    switch (type) {
      case 'room_created':
        setState(() {
          _state = _state.copyWith(
            roomCode: msg['room_code'] as String,
            playerId: msg['player_id'] as String,
            mySymbol: msg['player_symbol'] as String,
          );
        });
        break;

      case 'room_joined':
        setState(() {
          _state = _state.copyWith(
            roomCode: msg['room_code'] as String,
            playerId: msg['player_id'] as String,
            mySymbol: msg['player_symbol'] as String,
            opponentName: msg['opponent_name'] as String,
          );
        });
        break;

      case 'opponent_joined':
        setState(() {
          _state = _state.copyWith(
            opponentName: msg['opponent_name'] as String,
          );
        });
        break;

      case 'game_start':
        setState(() {
          _state = _state.copyWith(
            currentTurn: msg['first_turn'] as String,
            mySymbol: msg['your_symbol'] as String,
            clearBoard: true,
            clearPieceOrders: true,
            clearWinner: true,
            clearWinLine: true,
            clearReason: true,
            opponentConnected: true,
            moveCount: 0,
          );
          _screenIndex = 2;
        });
        break;

      case 'game_state':
        setState(() {
          _state = _state.copyWith(
            board: List<int>.from(msg['board'] as List),
            pieceOrderX: List<int>.from(msg['piece_order_x'] as List),
            pieceOrderO: List<int>.from(msg['piece_order_o'] as List),
            currentTurn: msg['current_turn'] as String,
            mySymbol: msg['your_symbol'] as String,
            moveCount: msg['move_count'] as int,
          );
          _screenIndex = 2;
        });
        break;

      case 'move_made':
        _handleMoveMade(msg);
        break;

      case 'game_over':
        setState(() {
          _state = _state.copyWith(
            winner: msg['winner'] as String?,
            winLine: msg['win_line'] != null
                ? List<int>.from(msg['win_line'] as List)
                : null,
            reason: msg['reason'] as String?,
            wins: msg['your_wins'] as int? ?? _state.wins,
            losses: msg['your_losses'] as int? ?? _state.losses,
          );
        });
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) setState(() => _screenIndex = 3);
        });
        break;

      case 'opponent_disconnected':
        setState(() {
          _state = _state.copyWith(opponentConnected: false);
        });
        break;

      case 'opponent_reconnected':
        setState(() {
          _state = _state.copyWith(opponentConnected: true);
        });
        break;

      case 'rematch_offered':
        setState(() {
          _state = _state.copyWith(reason: 'rematch_offered');
        });
        break;

      case 'rematch_confirmed':
        setState(() {
          _state = _state.copyWith(
            mySymbol: msg['your_symbol'] as String,
            currentTurn: msg['first_turn'] as String,
            clearBoard: true,
            clearPieceOrders: true,
            clearWinner: true,
            clearWinLine: true,
            clearReason: true,
            moveCount: 0,
          );
          _screenIndex = 2;
        });
        break;

      case 'error':
        setState(() {
          _errorMessage = msg['message'] as String?;
          _errorScreen = _screenIndex;
        });
        // Clear error after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _errorMessage = null;
            });
          }
        });
        break;
    }
  }

  void _handleMoveMade(Map<String, dynamic> msg) {
    final position = msg['position'] as int;
    final symbol = msg['symbol'] as String;
    final disappeared = msg['disappeared'] as int?;
    final currentTurn = msg['current_turn'] as String;

    final newBoard = List<int>.from(_state.board);
    newBoard[position] = symbol == 'X' ? 1 : 2;
    if (disappeared != null) {
      newBoard[disappeared] = 0;
    }

    List<int> newOrderX = List<int>.from(_state.pieceOrderX);
    List<int> newOrderO = List<int>.from(_state.pieceOrderO);

    if (symbol == 'X') {
      newOrderX.add(position);
      if (disappeared != null) newOrderX.remove(disappeared);
    } else {
      newOrderO.add(position);
      if (disappeared != null) newOrderO.remove(disappeared);
    }

    setState(() {
      _state = _state.copyWith(
        board: newBoard,
        pieceOrderX: newOrderX,
        pieceOrderO: newOrderO,
        currentTurn: currentTurn,
        moveCount: _state.moveCount + 1,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ConnectScreen(
        key: const ValueKey('connect'),
        onConnect: _connect,
        errorMessage: _errorScreen == 0 ? _errorMessage : null,
      ),
      LobbyScreen(
        key: const ValueKey('lobby'),
        state: _state,
        errorMessage: _errorScreen == 1 ? _errorMessage : null,
        onCreateRoom: (name) {
          setState(() => _state = _state.copyWith(myName: name));
          _send({'type': 'create_room', 'player_name': name});
        },
        onJoinRoom: (code, name) {
          setState(() => _state = _state.copyWith(myName: name));
          _send({'type': 'join_room', 'room_code': code, 'player_name': name});
        },
      ),
      GameScreen(
        key: const ValueKey('game'),
        state: _state,
        onMove: (pos) => _send({'type': 'move', 'position': pos}),
      ),
      ResultScreen(
        key: const ValueKey('result'),
        state: _state,
        onRematch: () => _send({'type': 'rematch_request'}),
        onLeave: () {
          _send({'type': 'leave_room'});
          setState(() {
            _state = GameState(myName: _state.myName);
            _screenIndex = 1;
          });
        },
      ),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: screens[_screenIndex],
      ),
    );
  }
}
