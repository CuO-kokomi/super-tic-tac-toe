import 'dart:math';
import 'package:flutter/material.dart';

class PlayerInfoBar extends StatefulWidget {
  final String name;
  final String symbol;
  final int wins;
  final int losses;
  final bool isCurrentTurn;
  final bool isMe;

  const PlayerInfoBar({
    super.key,
    required this.name,
    required this.symbol,
    required this.wins,
    required this.losses,
    required this.isCurrentTurn,
    required this.isMe,
  });

  @override
  State<PlayerInfoBar> createState() => _PlayerInfoBarState();
}

class _PlayerInfoBarState extends State<PlayerInfoBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final symbolColor = widget.symbol == 'X'
        ? const Color(0xFFE74C3C)
        : const Color(0xFF3498DB);

    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, _) {
        final pulseAlpha = widget.isCurrentTurn
            ? 0.4 + 0.6 * (0.5 + 0.5 * sin(_pulseCtrl.value * 2 * pi))
            : 0.0;

        return Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: widget.isCurrentTurn
                ? symbolColor.withValues(alpha: 0.08)
                : Colors.transparent,
            border: widget.isCurrentTurn
                ? Border(
                    left: BorderSide(color: symbolColor, width: 3),
                  )
                : null,
          ),
          child: Row(
            children: [
              // Turn indicator dot
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.isCurrentTurn
                      ? symbolColor.withValues(alpha: pulseAlpha)
                      : const Color(0xFF4A4A6A),
                ),
              ),
              const SizedBox(width: 10),
              // Name + symbol
              Text(
                '${widget.name} ',
                style: TextStyle(
                  color: widget.isCurrentTurn
                      ? const Color(0xFFECF0F1)
                      : const Color(0xFF7F8C8D),
                  fontSize: 14,
                  fontWeight: widget.isCurrentTurn
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
              Text(
                '(${widget.symbol})',
                style: TextStyle(
                  color: symbolColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (widget.isMe) ...[
                const SizedBox(width: 6),
                const Text(
                  '我',
                  style: TextStyle(
                    color: Color(0xFF7F8C8D),
                    fontSize: 11,
                  ),
                ),
              ],
              const Spacer(),
              // Win/loss record
              Text(
                '${widget.wins}胜 / ${widget.losses}负',
                style: const TextStyle(
                  color: Color(0xFF7F8C8D),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
