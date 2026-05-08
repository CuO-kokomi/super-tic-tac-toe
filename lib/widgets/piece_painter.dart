import 'dart:math';
import 'package:flutter/material.dart';

const bgColor = Color(0xFF1A1A2E);
const gridColor = Color(0xFF4A4A6A);
const xColor = Color(0xFFE74C3C);
const oColor = Color(0xFF3498DB);
const winHighlight = Color(0xFFF1C40F);

class Particle {
  double x, y;
  late double vx, vy;
  double alpha = 1.0;
  late double size;
  final Color color;
  late double life;
  double age = 0;
  double rotation = 0;
  double rotSpeed = 0;
  final bool isFragment;

  Particle(this.x, this.y, this.color, {this.isFragment = false}) {
    if (isFragment) {
      vx = (Random().nextDouble() - 0.5) * 5;
      vy = -Random().nextDouble() * 2.5;
      size = 6 + Random().nextDouble() * 10;
      life = 500 + Random().nextDouble() * 200;
      rotation = Random().nextDouble() * 2 * pi;
      rotSpeed = (Random().nextDouble() - 0.5) * 6;
    } else {
      final angle = Random().nextDouble() * 2 * pi;
      final speed = 0.5 + Random().nextDouble() * 1.5;
      vx = cos(angle) * speed;
      vy = -speed.abs() - Random().nextDouble() * 0.5;
      size = 1.5 + Random().nextDouble() * 2.5;
      life = 400 + Random().nextDouble() * 300;
      rotation = 0;
      rotSpeed = 0;
    }
  }

  void update(double dt) {
    x += vx;
    y += vy;
    if (isFragment) {
      vy += 0.25;
      rotation += rotSpeed * 0.016;
    } else {
      vy += 0.02;
    }
    age += dt;
    alpha = max(0.0, 1.0 - age / life);
    if (!isFragment) {
      size *= 0.995;
    }
  }

  bool get isDead => alpha <= 0;
}

class RippleEffect {
  final double cx, cy;
  double progress = 0;
  double alpha = 0.6;

  RippleEffect(this.cx, this.cy);

  void update(double dt) {
    progress += 0.03;
    alpha = max(0.0, 0.6 * (1.0 - progress));
  }

  bool get isDead => progress >= 1.0;
}

class AfterglowCell {
  final int pos;
  double alpha = 0.5;

  AfterglowCell(this.pos);

  void update(double dt) {
    alpha -= 0.015;
  }

  bool get isDead => alpha <= 0;
}

class PiecePainter extends CustomPainter {
  final List<int> board;
  final List<int> pieceOrderX;
  final List<int> pieceOrderO;
  final String currentTurn;
  final String? mySymbol;
  final int hoverPos;
  final double hoverGlow;
  final bool enabled;

  final Map<int, double> placementScales;
  final List<RippleEffect> ripples;
  final double blinkPhase;

  final int disappearingPos;
  final double disappearProgress;
  final double disappearShake;

  final List<Particle> particles;
  final List<AfterglowCell> afterglows;

  final double winProgress;
  final double winPulsePhase;
  final double winFlash;
  final List<int>? winLine;
  final String? winner;

  final double cellSize;
  final double turnSpotlight;

  PiecePainter({
    required this.board,
    required this.pieceOrderX,
    required this.pieceOrderO,
    required this.currentTurn,
    this.mySymbol,
    this.hoverPos = -1,
    this.hoverGlow = 0,
    this.enabled = false,
    this.placementScales = const {},
    this.ripples = const [],
    this.blinkPhase = 0,
    this.disappearingPos = -1,
    this.disappearProgress = 0,
    this.disappearShake = 0,
    this.particles = const [],
    this.afterglows = const [],
    this.winProgress = 0,
    this.winPulsePhase = 0,
    this.winFlash = 0,
    this.winLine,
    this.winner,
    this.cellSize = 100,
    this.turnSpotlight = 0,
  });

  int? get oldestX => pieceOrderX.length >= 3 ? pieceOrderX[0] : null;
  int? get oldestO => pieceOrderO.length >= 3 ? pieceOrderO[0] : null;

  Offset _cellCenter(int pos) {
    final row = pos ~/ 3;
    final col = pos % 3;
    return Offset(col * cellSize + cellSize / 2, row * cellSize + cellSize / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = cellSize * 3;
    canvas.clipRect(Rect.fromLTWH(0, 0, w, w));

    // Background with subtle gradient
    final bgGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF1E1E36),
        bgColor,
      ],
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, w),
      Paint()..shader = bgGradient.createShader(Rect.fromLTWH(0, 0, w, w)),
    );

    // Win flash overlay
    if (winFlash > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, w),
        Paint()..color = winHighlight.withValues(alpha: winFlash * 0.15),
      );
    }

    // Afterglow cells
    for (final ag in afterglows) {
      final center = _cellCenter(ag.pos);
      final gradient = RadialGradient(
        colors: [
          const Color(0xFFECF0F1).withValues(alpha: ag.alpha * 0.3),
          Colors.transparent,
        ],
      );
      canvas.drawRect(
        Rect.fromCenter(center: center, width: cellSize * 0.8, height: cellSize * 0.8),
        Paint()..shader = gradient.createShader(
          Rect.fromCenter(center: center, width: cellSize * 0.8, height: cellSize * 0.8),
        ),
      );
    }

    // Hover glow
    if (hoverPos >= 0 && hoverGlow > 0 && enabled && board[hoverPos] == 0) {
      final center = _cellCenter(hoverPos);
      final glowGradient = RadialGradient(
        colors: [
          (currentTurn == 'X' ? xColor : oColor).withValues(alpha: hoverGlow * 0.15),
          Colors.transparent,
        ],
      );
      canvas.drawRect(
        Rect.fromCenter(center: center, width: cellSize, height: cellSize),
        Paint()..shader = glowGradient.createShader(
          Rect.fromCenter(center: center, width: cellSize, height: cellSize),
        ),
      );
    }

    // Grid lines
    _drawGrid(canvas, w);

    // Ripple effects
    for (final ripple in ripples) {
      _drawRipple(canvas, ripple, w);
    }

    // Draw pieces
    for (int pos = 0; pos < 9; pos++) {
      if (board[pos] == 0) continue;
      if (pos == disappearingPos) {
        _drawDisappearingPiece(canvas, pos);
        continue;
      }

      final symbol = board[pos] == 1 ? 'X' : 'O';
      double alpha = 1.0;
      double scale = placementScales[pos] ?? 1.0;

      // Warning for oldest piece: blink opacity only
      if (symbol == currentTurn && winLine == null) {
        final oldest = symbol == 'X' ? oldestX : oldestO;
        if (oldest == pos) {
          alpha = 0.3 + 0.5 * (0.5 + 0.5 * sin(blinkPhase));
        }
      }

      // Win state
      if (winLine != null && winProgress > 0) {
        if (winLine!.contains(pos)) {
          final pulse = 1.0 + 0.05 * sin(winPulsePhase);
          _drawPiece(canvas, pos, symbol, 1.0, pulse, useWinColor: true);
        } else {
          _drawPiece(canvas, pos, symbol, 0.2, scale);
        }
      } else {
        _drawPiece(canvas, pos, symbol, alpha, scale);
      }
    }

    // Hover ghost piece
    if (enabled && hoverPos >= 0 && board[hoverPos] == 0 &&
        hoverGlow > 0 && disappearingPos == -1) {
      _drawPiece(canvas, hoverPos, mySymbol ?? currentTurn, hoverGlow * 0.3, 1.0);
    }

    // Win line beam
    if (winLine != null && winProgress > 0) {
      _drawWinBeam(canvas);
    }

    // Particles & fragments
    for (final p in particles) {
      if (p.isFragment) {
        canvas.save();
        canvas.translate(p.x, p.y);
        canvas.rotate(p.rotation);
        final pen = Paint()
          ..color = p.color.withValues(alpha: p.alpha)
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(-p.size / 2, 0), Offset(p.size / 2, 0), pen);
        canvas.restore();
      } else {
        final paint = Paint()
          ..color = p.color.withValues(alpha: p.alpha)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(p.x, p.y), p.size, paint);
      }
    }
  }

  void _drawGrid(Canvas canvas, double w) {
    final pen = Paint()
      ..color = gridColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 1; i < 3; i++) {
      canvas.drawLine(Offset(i * cellSize, 8), Offset(i * cellSize, w - 8), pen);
      canvas.drawLine(Offset(8, i * cellSize), Offset(w - 8, i * cellSize), pen);
    }
  }

  void _drawRipple(Canvas canvas, RippleEffect ripple, double w) {
    final maxRadius = cellSize * 1.5;
    final radius = ripple.progress * maxRadius;
    final paint = Paint()
      ..color = const Color(0xFFECF0F1).withValues(alpha: ripple.alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(ripple.cx, ripple.cy), radius, paint);
  }

  void _drawPiece(Canvas canvas, int pos, String symbol, double alpha, double scale,
      {bool useWinColor = false}) {
    final center = _cellCenter(pos);
    final baseSize = cellSize * 0.32;
    final color = useWinColor
        ? winHighlight
        : (symbol == 'X' ? xColor : oColor);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (scale != 1.0) {
      canvas.scale(scale);
    }

    final pen = Paint()
      ..color = color.withValues(alpha: alpha)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (symbol == 'X') {
      canvas.drawLine(
        Offset(-baseSize, -baseSize),
        Offset(baseSize, baseSize),
        pen,
      );
      canvas.drawLine(
        Offset(-baseSize, baseSize),
        Offset(baseSize, -baseSize),
        pen,
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: baseSize * 2, height: baseSize * 2),
        pen,
      );
    }

    // Glow for win pieces
    if (useWinColor) {
      final glowPen = Paint()
        ..color = winHighlight.withValues(alpha: alpha * 0.3)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      if (symbol == 'X') {
        canvas.drawLine(Offset(-baseSize, -baseSize), Offset(baseSize, baseSize), glowPen);
        canvas.drawLine(Offset(-baseSize, baseSize), Offset(baseSize, -baseSize), glowPen);
      } else {
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: baseSize * 2, height: baseSize * 2),
          glowPen,
        );
      }
    }

    canvas.restore();
  }

  void _drawDisappearingPiece(Canvas canvas, int pos) {
    final p = disappearProgress;
    // Brief flash of the piece then gone — fragments take over
    if (p > 0.15) return;
    final alpha = max(0.0, 1.0 - p * 8);
    final center = _cellCenter(pos);
    final symbol = board[pos] == 1 ? 'X' : 'O';

    canvas.save();
    canvas.translate(center.dx, center.dy);

    final pen = Paint()
      ..color = (symbol == 'X' ? xColor : oColor).withValues(alpha: alpha)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final baseSize = cellSize * 0.32;
    if (symbol == 'X') {
      canvas.drawLine(Offset(-baseSize, -baseSize), Offset(baseSize, baseSize), pen);
      canvas.drawLine(Offset(-baseSize, baseSize), Offset(baseSize, -baseSize), pen);
    } else {
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: baseSize * 2, height: baseSize * 2),
        pen,
      );
    }
    canvas.restore();
  }

  void _drawWinBeam(Canvas canvas) {
    if (winLine == null || winLine!.length < 3) return;
    final mid = _cellCenter(winLine![1]);
    final start = _cellCenter(winLine![0]);
    final end = _cellCenter(winLine![2]);

    final p = min(winProgress, 1.0);
    // Beam grows from center outward
    final curStart = Offset(
      mid.dx + (start.dx - mid.dx) * p,
      mid.dy + (start.dy - mid.dy) * p,
    );
    final curEnd = Offset(
      mid.dx + (end.dx - mid.dx) * p,
      mid.dy + (end.dy - mid.dy) * p,
    );

    // Glow
    final glowPen = Paint()
      ..color = winHighlight.withValues(alpha: 0.4)
      ..strokeWidth = 16
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawLine(curStart, curEnd, glowPen);

    // Core beam
    final beamPen = Paint()
      ..color = winHighlight
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(curStart, curEnd, beamPen);
  }

  @override
  bool shouldRepaint(covariant PiecePainter oldDelegate) => true;
}
