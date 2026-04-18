import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/dice_button.dart' hide AnimatedBuilder;
import '../widgets/add_habit_button.dart';

/// A WhatsApp-style expandable FAB that reveals the dice and add-habit buttons
/// with a smooth staggered animation.
class ExpandableFab extends ConsumerStatefulWidget {
  const ExpandableFab({super.key});

  @override
  ConsumerState<ExpandableFab> createState() => _ExpandableFabState();
}

class _ExpandableFabState extends ConsumerState<ExpandableFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _expandAnimation;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.lightImpact();
    setState(() => _isOpen = !_isOpen);
    if (_isOpen) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _close() {
    if (_isOpen) {
      setState(() => _isOpen = false);
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {

    // Premium neutral glass (fixed)
    final fabColor = Colors.white.withOpacity(0.12);

    // Icon color: Always white for premium glass look
    const iconColor = Colors.white;

    // Child glass color: neutral white frost
    final childGlassColor = Colors.white.withOpacity(0.15);
    const childIconColor = Colors.white;

    return Positioned(
      right: 20,
      bottom: 28,
      child: SizedBox(
        width: 54,
        height: 180,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            // Transparent catch-tap overlay when open (to close menu)
            if (_isOpen)
              Positioned(
                right: -MediaQuery.of(context).size.width,
                bottom: -100,
                width: MediaQuery.of(context).size.width * 2,
                height: MediaQuery.of(context).size.height * 2,
                child: GestureDetector(
                  onTap: _close,
                  child: Container(color: Colors.transparent),
                ),
              ),

            // Add Habit Button (top item)
            AnimatedBuilder(
              animation: _expandAnimation,
              builder: (context, child) {
                final offset = 144.0 * _expandAnimation.value;
                final scale = _expandAnimation.value;
                return Positioned(
                  bottom: offset,
                  child: Transform.scale(
                    scale: 0.4 + (0.6 * scale),
                    child: Opacity(
                      opacity: scale.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                );
              },
              child: _FabChildButton(
                icon: Icons.add_rounded,
                color: childGlassColor,
                iconColor: childIconColor,
                onTap: () {
                  HapticFeedback.lightImpact();
                  _close();
                  showAddHabitSheet(context);
                },
              ),
            ),

            // Dice Button (middle item)
            AnimatedBuilder(
              animation: _expandAnimation,
              builder: (context, child) {
                final offset = 76.0 * _expandAnimation.value;
                final scale = _expandAnimation.value;
                return Positioned(
                  bottom: offset,
                  child: Transform.scale(
                    scale: 0.4 + (0.6 * scale),
                    child: Opacity(
                      opacity: scale.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                );
              },
              child: DiceButton(isChildFab: true, forceColor: childGlassColor),
            ),

            // Main toggle FAB (Glassmorphic)
            Positioned(
              bottom: 0,
              child: GestureDetector(
                onTap: _toggle,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 10,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: fabColor,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.35),
                            width: 1.2,
                          ),
                        ),
                        child: AnimatedIcon(
                          icon: AnimatedIcons.menu_close,
                          progress: _controller,
                          color: iconColor,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small circular button used as a child of the expandable FAB.
class _FabChildButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  const _FabChildButton({
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color, // which is now 'childGlassColor' from main
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}
