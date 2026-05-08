import 'package:flutter/material.dart';

class StatusBar extends StatelessWidget {
  final String roomCode;
  final bool opponentConnected;

  const StatusBar({
    super.key,
    required this.roomCode,
    required this.opponentConnected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      color: const Color(0xFF1A1A2E),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            '房间: $roomCode',
            style: const TextStyle(color: Color(0xFF7F8C8D), fontSize: 12),
          ),
          const Spacer(),
          if (!opponentConnected)
            const Text(
              '对手已断线',
              style: TextStyle(color: Color(0xFFE74C3C), fontSize: 12),
            ),
        ],
      ),
    );
  }
}
