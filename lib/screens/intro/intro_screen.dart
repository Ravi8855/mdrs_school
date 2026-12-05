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
  // Preserved signature pink gradient backdrop & deep Navy Blue text palette
  static const Color _pinkCenter = Color(0xFFFFB6D2);
  static const Color _pinkMid = Color(0xFFF68CB8);
  static const Color _pinkEdge = Color(0xFFEA6EA3);

  static const Color _navyDeep = Color(0xFF071947);
  static const Color _navyRoyal = Color(0xFF123688);

  static const List<String> _letters = ['M', 'D', 'R', 'S'];

  late final AnimationController _controller;

  late final List<Animation<double>> _letterFades;
  late final List<Animation<double>> _letterScales;
  late final List<Animation<Offset>> _letterSlides;
  late final List<Animation<double>> _letterTilts;
  late final List<Animation<double>> _waveBounces;

  late final Animation<double> _trackingAnim;
  late final Animation<double> _shineSweep;
  late final Animation<double> _arcDrawAnim;
  late final Animation<double> _impactPulse;
  late final Animation<double> _exitScale;
  late final Animation<double> _exitFade;

  bool _hasCompleted = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2350),
    );

    // Distinct directional kinetic entrances for M, D, R, S
    const startOffsets = [
      Offset(-42.0, -26.0), // M sweeps in from top-left
      Offset(-10.0, 34.0),  // D springs up from below
      Offset(10.0, -34.0),  // R drops dynamically from above
      Offset(42.0, 26.0),   // S sweeps in from bottom-right
    ];
    const startTilts = [-0.26, 0.16, -0.16, 0.26];
    const startScales = [0.35, 1.85, 1.85, 0.35];

    _letterFades = List.generate(_letters.length, (i) {
      final start = i * 0.055;
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.16, curve: Curves.easeOut),
        ),
      );
    });

    _letterScales = List.generate(_letters.length, (i) {
      final start = i * 0.055;
      return Tween<double>(begin: startScales[i], end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.26, curve: Curves.easeOutBack),
        ),
      );
    });

    _letterSlides = List.generate(_letters.length, (i) {
      final start = i * 0.055;
      return Tween<Offset>(begin: startOffsets[i], end: Offset.zero).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.28, curve: Curves.easeOutBack),
        ),
      );
    });

    _letterTilts = List.generate(_letters.length, (i) {
      final start = i * 0.055;
      return Tween<double>(begin: startTilts[i], end: 0.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, start + 0.26, curve: Curves.easeOutCubic),
        ),
      );
    });

    // Sequential celebratory wave ripple after letters lock into position
    _waveBounces = List.generate(_letters.length, (i) {
      final wStart = 0.42 + i * 0.055;
      return TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 0.0, end: -10.0)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 45,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: -10.0, end: 0.0)
              .chain(CurveTween(curve: Curves.bounceOut)),
          weight: 55,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(wStart, (wStart + 0.22).clamp(0.0, 0.92)),
        ),
      );
    });

    // Letters compress slightly cleanly into tight iconic spacing
    _trackingAnim = Tween<double>(begin: 18.0, end: 5.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.06, 0.42, curve: Curves.easeOutCubic),
      ),
    );

    // Dual kinetic shockwave + sparkles when all 4 letters lock at 0.34
    _impactPulse = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.26, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    // High-contrast light glint sweeping diagonally across bold italic letters
    _shineSweep = Tween<double>(begin: -0.45, end: 1.45).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.46, 0.82, curve: Curves.easeInOut),
      ),
    );

    // Sweeping underline & top flare ribbon
    _arcDrawAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.72, curve: Curves.easeOutExpo),
      ),
    );

    // Punchy scale-out dissolve into MainShell
    _exitScale = Tween<double>(begin: 1.0, end: 1.16).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.86, 1.0, curve: Curves.easeInCubic),
      ),
    );

    _exitFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.88, 1.0, curve: Curves.easeIn),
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
        transitionDuration: const Duration(milliseconds: 420),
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
        _controller.value >= 0.46 && _controller.value <= 0.82;

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_letters.length, (i) {
        final slide = _letterSlides[i].value;
        final waveY = _waveBounces[i].value;
        final scale = _letterScales[i].value;
        final tilt = _letterTilts[i].value;

        return Transform.translate(
          offset: Offset(slide.dx, slide.dy + waveY),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: _letterFades[i].value,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: gap * 0.5),
                  child: Text(
                    _letters[i],
                    style: GoogleFonts.montserrat(
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      height: 1.0,
                      color: _navyDeep,
                      // Crisp multi-layer 3D bevel extrusion matching the MDRS app emblem
                      shadows: [
                        const Shadow(
                          color: Color(0xFF040D29),
                          offset: Offset(1.5, 2.5),
                        ),
                        const Shadow(
                          color: Color(0xFF020718),
                          offset: Offset(3.0, 5.0),
                        ),
                        Shadow(
                          color: const Color(0xFF040B24).withAlpha(90),
                          blurRadius: 16,
                          offset: const Offset(0, 10),
                        ),
                        Shadow(
                          color: Colors.white.withAlpha(135),
                          blurRadius: 1.5,
                          offset: const Offset(-1, -1),
                        ),
                      ],
                    ),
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
            (p - 0.22).clamp(0.0, 1.0),
            (p - 0.08).clamp(0.0, 1.0),
            p.clamp(0.0, 1.0),
            (p + 0.08).clamp(0.0, 1.0),
            (p + 0.22).clamp(0.0, 1.0),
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

  Widget _buildDynamicNavyRibbon() {
    final t = _arcDrawAnim.value;
    return SizedBox(
      width: 210,
      height: 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 196 * t,
            height: 3.5,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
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
                  color: _navyDeep.withAlpha((85 * t).round()),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
          if (t > 0.25)
            Container(
              width: 10,
              height: 10,
              transform: Matrix4.rotationZ(math.pi / 4),
              decoration: BoxDecoration(
                color: _navyDeep,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: Colors.white.withAlpha(190),
                  width: 1.2,
                ),
              ),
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
                      painter: _KineticPinkNavyPainter(
                        pulse: _impactPulse.value,
                        navyColor: _navyDeep,
                      ),
                    ),
                    Center(
                      child: Transform.scale(
                        scale: _exitScale.value,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildNavyMdrsLetters(),
                            const SizedBox(height: 14),
                            _buildDynamicNavyRibbon(),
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

class _KineticPinkNavyPainter extends CustomPainter {
  final double pulse;
  final Color navyColor;

  const _KineticPinkNavyPainter({
    required this.pulse,
    required this.navyColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (pulse <= 0 || pulse >= 1) return;

    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) * 0.52;

    // 1. Primary crisp white highlight shockwave
    final outerRadius = maxRadius * (0.18 + pulse * 0.88);
    final outerAlpha = ((1.0 - pulse) * 145).round().clamp(0, 255);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * (1.0 - pulse * 0.45)
      ..color = Colors.white.withAlpha(outerAlpha);
    canvas.drawCircle(center, outerRadius, ringPaint);

    // 2. Trailing subtle navy orbit ring
    final innerPulse = ((pulse - 0.14) / 0.86).clamp(0.0, 1.0);
    if (innerPulse > 0) {
      final innerRadius = maxRadius * (0.14 + innerPulse * 0.72);
      final innerAlpha = ((1.0 - innerPulse) * 80).round().clamp(0, 255);
      final navyRingPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = navyColor.withAlpha(innerAlpha);
      canvas.drawCircle(center, innerRadius, navyRingPaint);
    }

    // 3. Radial micro sparkle bursts around MDRS emblem
    const sparkCount = 10;
    final sparkAlpha = ((1.0 - pulse) * 195).round().clamp(0, 255);
    final whiteSparkPaint = Paint()..color = Colors.white.withAlpha(sparkAlpha);
    final navySparkPaint = Paint()
      ..color = navyColor.withAlpha((sparkAlpha * 0.6).round());

    for (var i = 0; i < sparkCount; i++) {
      final angle = (i * (2 * math.pi / sparkCount)) + (pulse * 0.35);
      final dist = maxRadius * (0.24 + pulse * (0.52 + (i % 3) * 0.10));
      final pt = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist,
      );
      final radius = (i % 2 == 0 ? 3.2 : 2.1) * (1.0 - pulse * 0.55);
      canvas.drawCircle(pt, radius, i % 2 == 0 ? whiteSparkPaint : navySparkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _KineticPinkNavyPainter oldDelegate) {
    return oldDelegate.pulse != pulse;
  }
}
