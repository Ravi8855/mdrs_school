import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../main_shell.dart';

class IntroScreen extends StatefulWidget {
  final VoidCallback? onCompleted;

  const IntroScreen({super.key, this.onCompleted});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  static const Color _pinkCenter = Color(0xFFFFB6D2);
  static const Color _pinkMid = Color(0xFFF68CB8);
  static const Color _pinkEdge = Color(0xFFEA6EA3);

  static const Color _navyDeep = Color(0xFF071947);
  static const Color _navyRoyal = Color(0xFF123688);

  static const List<String> _letters = ['M', 'D', 'R', 'S'];

  late final AnimationController _controller;

  late final Animation<double> _ring1Progress;
  late final Animation<double> _ring2Progress;

  late final List<Animation<double>> _letterFades;
  late final List<Animation<double>> _letterScales;
  late final List<Animation<double>> _letterDrops;
  late final List<Animation<double>> _letterRotations;

  late final Animation<double> _trackingAnim;
  late final Animation<double> _shineSweep;
  late final Animation<double> _underlineAnim;
  late final Animation<double> _breathScale;
  late final Animation<double> _exitFade;

  bool _hasCompleted = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _ring1Progress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
      ),
    );

    _ring2Progress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.16, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    _letterFades = List.generate(_letters.length, (i) {
      final start = 0.04 + i * 0.075;
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.20, curve: Curves.easeOut),
        ),
      );
    });

    _letterScales = List.generate(_letters.length, (i) {
      final start = 0.04 + i * 0.075;
      return Tween<double>(begin: 0.48, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.28, curve: Curves.easeOutBack),
        ),
      );
    });

    _letterDrops = List.generate(_letters.length, (i) {
      final start = 0.04 + i * 0.075;
      return Tween<double>(begin: 30.0, end: 0.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.26, curve: Curves.easeOutCubic),
        ),
      );
    });

    _letterRotations = List.generate(_letters.length, (i) {
      final start = 0.04 + i * 0.075;
      return Tween<double>(begin: 0.65, end: 0.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.28, curve: Curves.easeOutCubic),
        ),
      );
    });

    _trackingAnim = Tween<double>(begin: 16.0, end: 7.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.10, 0.54, curve: Curves.easeOutCubic),
      ),
    );

    _shineSweep = Tween<double>(begin: -0.5, end: 1.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.78, curve: Curves.easeInOut),
      ),
    );

    _underlineAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.36, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _breathScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.045)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.045, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.68, 0.90),
      ),
    );

    _exitFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.90, 1.0, curve: Curves.easeIn),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });

    _controller.forward();
  }

  void _finish() {
    if (!mounted || _hasCompleted) return;
    _hasCompleted = true;

    if (widget.onCompleted != null) {
      widget.onCompleted!();
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 460),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const MainShell(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildNavyMdrsLetters() {
    final gap = _trackingAnim.value;
    final sweepActive =
        _controller.value >= 0.40 && _controller.value <= 0.80;

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_letters.length, (i) {
        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.0022)
          ..rotateY(_letterRotations[i].value)
          ..scaleByDouble(
            _letterScales[i].value,
            _letterScales[i].value,
            1.0,
            1.0,
          );

        return Transform.translate(
          offset: Offset(0, _letterDrops[i].value),
          child: Transform(
            alignment: Alignment.center,
            transform: transform,
            child: Opacity(
              opacity: _letterFades[i].value,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: gap * 0.5),
                child: Text(
                  _letters[i],
                  style: GoogleFonts.cinzel(
                    fontSize: 60,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: _navyDeep,
                    shadows: [
                      Shadow(
                        color: const Color(0xFF040B24).withAlpha(72),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                      Shadow(
                        color: Colors.white.withAlpha(115),
                        blurRadius: 2,
                        offset: const Offset(0, -1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );

    if (!sweepActive) return row;

    final p = _shineSweep.value;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [
            (p - 0.24).clamp(0.0, 1.0),
            (p - 0.08).clamp(0.0, 1.0),
            p.clamp(0.0, 1.0),
            (p + 0.08).clamp(0.0, 1.0),
            (p + 0.24).clamp(0.0, 1.0),
          ],
          colors: const [
            _navyDeep,
            _navyRoyal,
            Color(0xFFFFFFFF),
            _navyRoyal,
            _navyDeep,
          ],
        ).createShader(bounds);
      },
      child: row,
    );
  }

  Widget _buildNavyAccentLine() {
    final t = _underlineAnim.value;
    return Container(
      width: 150 * t,
      height: 3.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          colors: [
            _navyDeep.withAlpha(0),
            _navyRoyal,
            _navyDeep,
            _navyRoyal,
            _navyDeep.withAlpha(0),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: _navyDeep.withAlpha((70 * t).round()),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pinkMid,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 0.92,
              colors: [_pinkCenter, _pinkMid, _pinkEdge],
              stops: [0.0, 0.56, 1.0],
            ),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Opacity(
                opacity: _exitFade.value,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _PinkNavyBackdropPainter(
                        ring1: _ring1Progress.value,
                        ring2: _ring2Progress.value,
                        navyColor: _navyDeep,
                      ),
                    ),
                    Center(
                      child: Transform.scale(
                        scale: _breathScale.value,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildNavyMdrsLetters(),
                            const SizedBox(height: 16),
                            _buildNavyAccentLine(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PinkNavyBackdropPainter extends CustomPainter {
  final double ring1;
  final double ring2;
  final Color navyColor;

  const _PinkNavyBackdropPainter({
    required this.ring1,
    required this.ring2,
    required this.navyColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) * 0.48;

    if (ring1 > 0 && ring1 < 1) {
      final r1 = maxRadius * (0.24 + ring1 * 0.76);
      final alpha1 = ((1.0 - ring1) * 58).round().clamp(0, 255);
      final p1 = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = navyColor.withAlpha(alpha1);
      canvas.drawCircle(center, r1, p1);
    }

    if (ring2 > 0 && ring2 < 1) {
      final r2 = maxRadius * (0.20 + ring2 * 0.85);
      final alpha2 = ((1.0 - ring2) * 115).round().clamp(0, 255);
      final p2 = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = Colors.white.withAlpha(alpha2);
      canvas.drawCircle(center, r2, p2);
    }
  }

  @override
  bool shouldRepaint(covariant _PinkNavyBackdropPainter oldDelegate) {
    return oldDelegate.ring1 != ring1 || oldDelegate.ring2 != ring2;
  }
}
