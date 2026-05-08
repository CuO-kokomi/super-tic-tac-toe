import 'package:flutter/material.dart';
import '../models/game_state.dart';
import '../widgets/game_board.dart';
import '../widgets/status_bar.dart';
import '../widgets/player_info_bar.dart';

class GameScreen extends StatefulWidget {
  final GameState state;
  final void Function(int position) onMove;

  const GameScreen({
    super.key,
    required this.state,
    required this.onMove,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _spotlightCtrl;
  double _spotlightValue = 0;

  @override
  void initState() {
    super.initState();
    _spotlightCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _spotlightCtrl.addListener(() {
      setState(() => _spotlightValue = _spotlightCtrl.value);
    });
    _updateSpotlight();
  }

  @override
  void didUpdateWidget(GameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.currentTurn != oldWidget.state.currentTurn) {
      _updateSpotlight();
    }
  }

  void _updateSpotlight() {
    final isMyTurn = widget.state.currentTurn == widget.state.mySymbol;
    if (isMyTurn) {
      _spotlightCtrl.forward();
    } else {
      _spotlightCtrl.reverse();
    }
  }

  @override
  void dispose() {
    _spotlightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final opponentSymbol = state.mySymbol == 'X' ? 'O' : 'X';
    final isMyTurn = state.currentTurn == state.mySymbol;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
              const Color(0xFF1A1A2E),
              const Color(0xFF252545),
              1.0 - _spotlightValue,
            )!,
            const Color(0xFF1A1A2E),
            Color.lerp(
              const Color(0xFF1A1A2E),
              const Color(0xFF252545),
              _spotlightValue,
            )!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: Column(
        children: [
          StatusBar(
            roomCode: state.roomCode,
            opponentConnected: state.opponentConnected,
          ),
          PlayerInfoBar(
            name: state.opponentName.isNotEmpty ? state.opponentName : '对手',
            symbol: opponentSymbol,
            wins: state.losses,
            losses: state.wins,
            isCurrentTurn: !isMyTurn && state.winner == null,
            isMe: false,
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: GameBoard(
                    board: state.board,
                    pieceOrderX: state.pieceOrderX,
                    pieceOrderO: state.pieceOrderO,
                    currentTurn: state.currentTurn,
                    mySymbol: state.mySymbol,
                    enabled: isMyTurn && state.winner == null,
                    winLine: state.winLine,
                    winner: state.winner,
                    onCellClicked: widget.onMove,
                  ),
                ),
              ),
            ),
          ),
          PlayerInfoBar(
            name: state.myName.isNotEmpty ? state.myName : '我',
            symbol: state.mySymbol,
            wins: state.wins,
            losses: state.losses,
            isCurrentTurn: isMyTurn && state.winner == null,
            isMe: true,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
