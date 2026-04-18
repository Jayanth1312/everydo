import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';

/// A 3D interactive spinning dice button that changes the app theme.
class DiceButton extends ConsumerStatefulWidget {
  final bool isChildFab;
  final Color? forceColor;

  const DiceButton({super.key, this.isChildFab = false, this.forceColor});

  @override
  ConsumerState<DiceButton> createState() => _DiceButtonState();
}

class _DiceButtonState extends ConsumerState<DiceButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotation;
  bool _isRolling = false;
  int _displayNumber = 1;
  int _targetThemeIndex = 0;
  double _lastHapticValue = 0;

  /// Local tracker for the current theme index.
  /// This is the KEY fix: we track locally instead of reading from async provider
  /// every time, which was causing stale reads and apparently "random" behavior.
  int _localCurrentThemeIndex = 0;
  bool _hasInitializedLocal = false;

  static const double S = 20.0;

  final List<_CubeFace> _faces = [
    _CubeFace(1, Matrix4.identity()..translate(0.0, 0.0, S / 2)),
    _CubeFace(
      6,
      Matrix4.identity()
        ..translate(0.0, 0.0, -S / 2)
        ..rotateY(pi),
    ),
    _CubeFace(
      2,
      Matrix4.identity()
        ..translate(-S / 2, 0.0, 0.0)
        ..rotateY(-pi / 2),
    ),
    _CubeFace(
      4,
      Matrix4.identity()
        ..translate(S / 2, 0.0, 0.0)
        ..rotateY(pi / 2),
    ),
    _CubeFace(
      3,
      Matrix4.identity()
        ..translate(0.0, -S / 2, 0.0)
        ..rotateX(pi / 2),
    ),
    _CubeFace(
      5,
      Matrix4.identity()
        ..translate(0.0, S / 2, 0.0)
        ..rotateX(-pi / 2),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1550),
    );

    _controller.addListener(() {
      if (_isRolling) {
        if ((_controller.value - _lastHapticValue).abs() > 0.07) {
          HapticFeedback.selectionClick();
          _lastHapticValue = _controller.value;
        }
        setState(() {});
      }
    });

    _rotation = Tween<double>(
      begin: 0,
      end: 3 * 2 * pi,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _rollDice() async {
    if (_isRolling) return;
    _lastHapticValue = 0;
    HapticFeedback.mediumImpact();

    // Sequential theme rolling (1-6 order):
    // 1 (Muted) -> 2 (Azure) -> 3 (Teal) -> 4 (Sakura) -> 5 (Stone) -> 6 (Peach)
    final int nextIdx = (_localCurrentThemeIndex + 1) % 6;
    _targetThemeIndex = nextIdx;

    // Update local tracker immediately to keep sequence stable
    _localCurrentThemeIndex = nextIdx;

    setState(() {
      _isRolling = true;
      // Dice mapping: Face 1=Muted, 2=Azure, 3=Teal, 4=Sakura, 5=Stone, 6=Peach
      _displayNumber = _targetThemeIndex + 1;
    });

    // Start rotation animation
    final animationFuture = _controller.forward(from: 0).orCancel;

    // STAGGERED THEME CHANGE:
    // Wave effect updates days sequentially while the dice spins.
    for (int i = 0; i < 7; i++) {
      await Future.delayed(const Duration(milliseconds: 140));
      if (mounted) {
        await ref.read(themeIndexProvider.notifier).setDayTheme(i, nextIdx);
      }
    }

    try {
      await animationFuture;
    } on TickerCanceled {
      // cancelled
    }

    if (mounted) {
      setState(() {
        _isRolling = false;
      });
      HapticFeedback.heavyImpact();
    }
  }

  Matrix4 _getTargetRotation(int number) {
    switch (number) {
      case 1:
        return Matrix4.identity();
      case 6:
        return Matrix4.identity()..rotateY(pi);
      case 2:
        return Matrix4.identity()..rotateY(pi / 2);
      case 4:
        return Matrix4.identity()..rotateY(-pi / 2);
      case 3:
        return Matrix4.identity()..rotateX(-pi / 2);
      case 5:
        return Matrix4.identity()..rotateX(pi / 2);
      default:
        return Matrix4.identity();
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDayIdx = ref.watch(selectedDayProvider);
    final themeIndex = ref.watch(
      currentThemeIndicesProvider.select((list) => list[selectedDayIdx]),
    );

    // Sync local tracker from provider on first build (or when provider changes externally)
    if (!_hasInitializedLocal ||
        (!_isRolling && _localCurrentThemeIndex != themeIndex)) {
      _localCurrentThemeIndex = themeIndex;
      _hasInitializedLocal = true;
    }

    // Use target theme color immediately if rolling to make assignment feel snappier
    final displayThemeIndex = _isRolling ? _targetThemeIndex : themeIndex;
    final palette = AppTheme.getSurfaceShades(displayThemeIndex);

    // Dice surface shade (index 4)
    final diceColor = palette[4];
    final dotColor = diceColor.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;

    final diceWidget = GestureDetector(
      onTap: _rollDice,
      child: AnimatedBuilder(
        animation: _rotation,
        builder: (context, child) {
          final int staticNumber = themeIndex + 1;
          final int activeNumber = _isRolling ? _displayNumber : staticNumber;
          final targetRotation = _getTargetRotation(activeNumber);

          final masterTransform = Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateX(_isRolling ? _rotation.value * 1.5 : 0)
            ..rotateY(_isRolling ? _rotation.value * 2.5 : 0)
            ..rotateZ(_isRolling ? _rotation.value * 1.0 : 0)
            ..multiply(targetRotation);

          final sortedFaces = List<_CubeFace>.from(_faces);
          sortedFaces.sort((a, b) {
            final aCombined = masterTransform.clone()
              ..multiply(a.baseTransform);
            final bCombined = masterTransform.clone()
              ..multiply(b.baseTransform);
            return bCombined.storage[14].compareTo(aCombined.storage[14]);
          });

          return Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: widget.isChildFab
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: widget.isChildFab ? 12.0 : 16.0,
                  sigmaY: widget.isChildFab ? 12.0 : 16.0,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.isChildFab
                        ? Colors.white.withOpacity(0.12)
                        : (diceColor.computeLuminance() < 0.5
                              ? Colors.white.withOpacity(0.08)
                              : Colors.white.withOpacity(0.2)),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.25),
                      width: widget.isChildFab ? 1.2 : 0,
                    ),
                  ),
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform(
                          alignment: Alignment.center,
                          transform: masterTransform,
                          child: Container(
                            width: S - 0.5,
                            height: S - 0.5,
                            decoration: BoxDecoration(color: diceColor),
                          ),
                        ),
                        ...sortedFaces.map((face) {
                          final faceTransform = masterTransform.clone()
                            ..multiply(face.baseTransform);
                          return Transform(
                            alignment: Alignment.center,
                            transform: faceTransform,
                            child: Container(
                              width: S,
                              height: S,
                              decoration: BoxDecoration(
                                color: diceColor,
                                border: Border.all(
                                  color: Colors.black.withOpacity(0.1),
                                  width: 0.2,
                                ),
                              ),
                              child: CustomPaint(
                                painter: _DiceFacePainter(
                                  number: face.number,
                                  dotColor: dotColor,
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    if (widget.isChildFab) {
      return diceWidget;
    }

    return Positioned(right: 20, bottom: 28, child: diceWidget);
  }
}

class _CubeFace {
  final int number;
  final Matrix4 baseTransform;

  _CubeFace(this.number, this.baseTransform);
}

class _DiceFacePainter extends CustomPainter {
  final int number;
  final Color dotColor;

  _DiceFacePainter({required this.number, required this.dotColor});

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width;
    final Paint dotPaint = Paint()..color = dotColor;
    final double r = s * 0.12;

    void drawDot(double x, double y) {
      canvas.drawCircle(Offset(x, y), r, dotPaint);
    }

    switch (number) {
      case 1:
        drawDot(s / 2, s / 2);
        break;
      case 2:
        drawDot(s * 0.25, s * 0.25);
        drawDot(s * 0.75, s * 0.75);
        break;
      case 3:
        drawDot(s * 0.25, s * 0.25);
        drawDot(s * 0.5, s * 0.5);
        drawDot(s * 0.75, s * 0.75);
        break;
      case 4:
        drawDot(s * 0.25, s * 0.25);
        drawDot(s * 0.25, s * 0.75);
        drawDot(s * 0.75, s * 0.25);
        drawDot(s * 0.75, s * 0.75);
        break;
      case 5:
        drawDot(s * 0.25, s * 0.25);
        drawDot(s * 0.25, s * 0.75);
        drawDot(s * 0.75, s * 0.25);
        drawDot(s * 0.75, s * 0.75);
        drawDot(s * 0.5, s * 0.5);
        break;
      case 6:
        drawDot(s * 0.25, s * 0.25);
        drawDot(s * 0.25, s * 0.5);
        drawDot(s * 0.25, s * 0.75);
        drawDot(s * 0.75, s * 0.25);
        drawDot(s * 0.75, s * 0.5);
        drawDot(s * 0.75, s * 0.75);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _DiceFacePainter oldDelegate) =>
      oldDelegate.number != number || oldDelegate.dotColor != dotColor;
}
