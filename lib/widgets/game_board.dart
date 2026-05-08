import 'dart:math';
import 'package:flutter/material.dart';
import 'piece_painter.dart';

class GameBoard extends StatefulWidget {
  final List<int> board;
  final List<int> pieceOrderX;
  final List<int> pieceOrderO;
  final String currentTurn;
  final String mySymbol;
  final bool enabled;
  final List<int>? winLine;
  final String? winner;
  final void Function(int position) onCellClicked;

  const GameBoard({
    super.key,
    required this.board,
    required this.pieceOrderX,
    required this.pieceOrderO,
    required this.currentTurn,
    required this.mySymbol,
    required this.enabled,
    this.winLine,
    this.winner,
    required this.onCellClicked,
  });

  @override
  State<GameBoard> createState() => GameBoardState();
}

class GameBoardState extends State<GameBoard> with TickerProviderStateMixin {
  // Placement spring animations (per cell)
  final Map<int, AnimationController> _placementCtrls = {};
  final Map<int, double> _placementScales = {};

  // Ripple effects
  final List<RippleEffect> _ripples = [];

  // Blink/warning phase
  late AnimationController _blinkCtrl;
  double _blinkPhase = 0;

  // Disappear
  int _disappearingPos = -1;
  double _disappearProgress = 0;
  bool _disappearActive = false;

  // Particles
  final List<Particle> _particles = [];

  // Afterglows
  final List<AfterglowCell> _afterglows = [];

  // Win
  late AnimationController _winCtrl;
  double _winPulsePhase = 0;
  double _winFlash = 0;

  // Hover
  int _hoverPos = -1;
  double _hoverGlow = 0;
  late AnimationController _hoverCtrl;

  // Frame ticker for particles/ripples/afterglows
  late AnimationController _frameTicker;

  // Board hash for change detection
  int _prevBoardHash = 0;

  @override
  void initState() {
    super.initState();

    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _blinkCtrl.addListener(() {
      _blinkPhase = _blinkCtrl.value * 2 * pi;
    });

    _winCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _hoverCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _hoverCtrl.addListener(() {
      setState(() => _hoverGlow = _hoverCtrl.value);
    });

    _frameTicker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
    _frameTicker.addListener(_onFrame);

    _prevBoardHash = _boardHash();
  }

  int _boardHash() {
    int h = 0;
    for (final v in widget.board) {
      h = h * 31 + v;
    }
    return h;
  }

  @override
  void didUpdateWidget(GameBoard oldWidget) {
    super.didUpdateWidget(oldWidget);

    final newHash = _boardHash();
    if (newHash != _prevBoardHash) {
      _prevBoardHash = newHash;
      _detectChanges(oldWidget.board, widget.board);
    }

    if (widget.winLine != null && oldWidget.winLine == null) {
      _startWinAnimation();
    }
  }

  void _detectChanges(List<int> oldBoard, List<int> newBoard) {
    for (int i = 0; i < 9; i++) {
      if (oldBoard[i] == 0 && newBoard[i] != 0) {
        _startPlacementAnimation(i);
      } else if (oldBoard[i] != 0 && newBoard[i] == 0) {
        final symbol = oldBoard[i] == 1 ? 'X' : 'O';
        _startDisappearAnimation(i, symbol);
      }
    }
  }

  void _startPlacementAnimation(int pos) {
    _placementCtrls[pos]?.dispose();
    final ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _placementCtrls[pos] = ctrl;

    final spring = CurvedAnimation(
      parent: ctrl,
      curve: Curves.elasticOut,
    );
    spring.addListener(() {
      setState(() {
        _placementScales[pos] = spring.value;
      });
    });
    ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _placementScales[pos] = 1.0;
      }
    });
    _placementScales[pos] = 0.0;
    ctrl.forward();

    // Spawn ripple
    final size = _getCellSize();
    final row = pos ~/ 3;
    final col = pos % 3;
    _ripples.add(RippleEffect(
      col * size + size / 2,
      row * size + size / 2,
    ));
  }

  void _startDisappearAnimation(int pos, String symbol) {
    _disappearingPos = pos;
    _disappearProgress = 0;
    _disappearActive = true;

    // Spawn shatter fragments
    final size = _getCellSize();
    final row = pos ~/ 3;
    final col = pos % 3;
    final cx = col * size + size / 2;
    final cy = row * size + size / 2;
    final color = symbol == 'X' ? xColor : oColor;

    for (int i = 0; i < 6; i++) {
      _particles.add(Particle(cx, cy, color, isFragment: true));
    }

    // Schedule afterglow
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _afterglows.add(AfterglowCell(pos));
      }
    });
  }

  void _startWinAnimation() {
    _winCtrl.reset();
    _winCtrl.forward();
    _winFlash = 1.0;

    // Spawn gold particles along win line
    if (widget.winLine != null && widget.winLine!.length >= 3) {
      final size = _getCellSize();
      for (final pos in widget.winLine!) {
        final row = pos ~/ 3;
        final col = pos % 3;
        final cx = col * size + size / 2;
        final cy = row * size + size / 2;
        for (int i = 0; i < 5; i++) {
          _particles.add(Particle(cx, cy, winHighlight));
        }
      }
    }
  }

  void _onFrame() {
    if (!mounted) return;
    setState(() {
      // Update ripples
      for (final r in _ripples) {
        r.update(16);
      }
      _ripples.removeWhere((r) => r.isDead);

      // Update particles
      for (final p in _particles) {
        p.update(16);
      }
      _particles.removeWhere((p) => p.isDead);

      // Update afterglows
      for (final ag in _afterglows) {
        ag.update(16);
      }
      _afterglows.removeWhere((ag) => ag.isDead);

      // Update disappear
      if (_disappearActive) {
        _disappearProgress += 0.04;
        if (_disappearProgress >= 1.0) {
          _disappearingPos = -1;
          _disappearActive = false;
        }
      }

      // Update win
      if (_winFlash > 0) {
        _winFlash = max(0.0, _winFlash - 0.03);
      }
      if (_winCtrl.isAnimating || (_winCtrl.isCompleted && widget.winLine != null)) {
        _winPulsePhase += 0.06;
      }
    });
  }

  double _getCellSize() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      return min(renderBox.size.width, renderBox.size.height) / 3;
    }
    return 100;
  }

  void _onTapUp(TapUpDetails details) {
    if (!widget.enabled) return;
    final size = _getCellSize();
    final col = (details.localPosition.dx / size).floor();
    final row = (details.localPosition.dy / size).floor();
    if (row >= 0 && row < 3 && col >= 0 && col < 3) {
      final pos = row * 3 + col;
      if (widget.board[pos] == 0) {
        widget.onCellClicked(pos);
      }
    }
  }

  void _onHover(Offset position) {
    final size = _getCellSize();
    final col = (position.dx / size).floor();
    final row = (position.dy / size).floor();
    final pos = (row >= 0 && row < 3 && col >= 0 && col < 3)
        ? row * 3 + col
        : -1;
    if (pos != _hoverPos) {
      _hoverPos = pos;
      if (pos >= 0 && widget.board[pos] == 0 && widget.enabled) {
        _hoverCtrl.forward();
      } else {
        _hoverCtrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _blinkCtrl.dispose();
    _winCtrl.dispose();
    _hoverCtrl.dispose();
    _frameTicker.dispose();
    for (final ctrl in _placementCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = min(constraints.maxWidth, constraints.maxHeight);
        final cellSize = size / 3;

        return GestureDetector(
          onTapUp: _onTapUp,
          child: MouseRegion(
            onHover: (event) => _onHover(event.localPosition),
            onExit: (_) {
              _hoverPos = -1;
              _hoverCtrl.reverse();
            },
            child: CustomPaint(
              size: Size(size, size),
              painter: PiecePainter(
                board: widget.board,
                pieceOrderX: widget.pieceOrderX,
                pieceOrderO: widget.pieceOrderO,
                currentTurn: widget.currentTurn,
                mySymbol: widget.mySymbol,
                hoverPos: _hoverPos,
                hoverGlow: _hoverGlow,
                enabled: widget.enabled,
                placementScales: _placementScales,
                ripples: _ripples,
                blinkPhase: _blinkPhase,
                disappearingPos: _disappearingPos,
                disappearProgress: _disappearProgress,
                disappearShake: 3.0,
                particles: _particles,
                afterglows: _afterglows,
                winProgress: _winCtrl.value,
                winPulsePhase: _winPulsePhase,
                winFlash: _winFlash,
                winLine: widget.winLine,
                winner: widget.winner,
                cellSize: cellSize,
              ),
            ),
          ),
        );
      },
    );
  }
}
