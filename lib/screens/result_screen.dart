import 'package:flutter/material.dart';
import '../models/game_state.dart';

class ResultScreen extends StatefulWidget {
  final GameState state;
  final VoidCallback onRematch;
  final VoidCallback onLeave;

  const ResultScreen({
    super.key,
    required this.state,
    required this.onRematch,
    required this.onLeave,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _rematchRequested = false;
  bool _rematchOffered = false;

  @override
  void didUpdateWidget(ResultScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.winner != oldWidget.state.winner ||
        widget.state.reason != oldWidget.state.reason) {
      if (widget.state.reason == 'rematch_offered') {
        setState(() => _rematchOffered = true);
      } else {
        setState(() {
          _rematchRequested = false;
          _rematchOffered = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final isWin = state.winner == state.mySymbol;
    final isDraw = state.winner == null;

    String title;
    Color titleColor;
    if (isDraw) {
      title = '平局';
      titleColor = const Color(0xFFECF0F1);
    } else if (isWin) {
      title = '你赢了！';
      titleColor = const Color(0xFFF1C40F);
    } else {
      title = '你输了';
      titleColor = const Color(0xFFE74C3C);
    }

    final reasonMap = {
      'win': '三连获胜',
      'disconnect': '对手断线',
      'forfeit': '对手认输',
    };
    final reasonText = reasonMap[state.reason] ?? '';

    final bool disableRematch = _rematchRequested;

    return Container(
      color: const Color(0xFF1A1A2E),
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          Text(
            title,
            style: TextStyle(
              color: titleColor,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            reasonText,
            style: const TextStyle(color: Color(0xFF7F8C8D), fontSize: 14),
          ),
          const SizedBox(height: 16),
          Text(
            '战绩: ${state.wins} 胜 / ${state.losses} 负',
            style: const TextStyle(color: Color(0xFFECF0F1), fontSize: 16),
          ),
          const SizedBox(height: 36),
          if (_rematchOffered)
            const Text(
              '对手请求再来一局',
              style: TextStyle(color: Color(0xFFF1C40F), fontSize: 13),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: disableRematch ? null : () {
                setState(() => _rematchRequested = true);
                widget.onRematch();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF1C40F),
                disabledBackgroundColor: const Color(0xFF7F8C8D),
                foregroundColor: const Color(0xFF1A1A2E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              child: Text(_rematchRequested
                  ? '等待对方确认...'
                  : _rematchOffered
                      ? '确认再战'
                      : '再来一局'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton(
              onPressed: widget.onLeave,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFECF0F1),
                side: const BorderSide(color: Color(0xFF4A4A6A), width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(fontSize: 14),
              ),
              child: const Text('离开房间'),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}
