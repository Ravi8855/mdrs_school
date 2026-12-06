import 'dart:math' as math;
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_colors.dart';
import '../../data/batch2015_roster.dart';

class WhoGotCaughtScreen extends StatefulWidget {
  const WhoGotCaughtScreen({super.key});

  @override
  State<WhoGotCaughtScreen> createState() => _WhoGotCaughtScreenState();
}

class _WhoGotCaughtScreenState extends State<WhoGotCaughtScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _customController = TextEditingController();
  late final AnimationController _wheelController;
  late final ConfettiController _confettiController;
  final math.Random _rng = math.Random();

  int _questionIndex = 0;
  late List<int> _remainingIndices;
  double _currentAngle = 0;
  double _startAngle = 0;
  double _endAngle = 0;
  bool _isSpinning = false;
  int? _pendingWinnerIdx;
  Batch2015Friend? _winner;

  @override
  void initState() {
    super.initState();
    _remainingIndices =
        List.generate(Batch2015Roster.friends.length, (i) => i);
    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addListener(() {
        final t = Curves.easeOutQuart.transform(_wheelController.value);
        setState(() {
          _currentAngle = _startAngle + (_endAngle - _startAngle) * t;
        });
      });

    _wheelController.addStatusListener((status) {
      if (status == AnimationStatus.completed && _isSpinning) {
        final idx = _pendingWinnerIdx;
        setState(() {
          _isSpinning = false;
          _currentAngle = _endAngle % (2 * math.pi);
          if (idx != null) {
            _winner = Batch2015Roster.friends[idx];
          }
        });
        HapticFeedback.heavyImpact();
        _confettiController.play();
      }
    });

    _confettiController =
        ConfettiController(duration: const Duration(milliseconds: 1400));
  }

  @override
  void dispose() {
    _wheelController.dispose();
    _confettiController.dispose();
    _customController.dispose();
    super.dispose();
  }

  String get _activeQuestion {
    final custom = _customController.text.trim();
    if (custom.isNotEmpty) return custom;
    return Batch2015Roster.whoGotCaughtQuestions[_questionIndex];
  }

  void _nextPresetQuestion() {
    HapticFeedback.selectionClick();
    _customController.clear();
    setState(() {
      _questionIndex =
          (_questionIndex + 1) % Batch2015Roster.whoGotCaughtQuestions.length;
    });
  }

  void _resetWheelPool() {
    if (_isSpinning) return;
    HapticFeedback.lightImpact();
    setState(() {
      _remainingIndices =
          List.generate(Batch2015Roster.friends.length, (i) => i);
      _winner = null;
    });
  }

  void _spinWheel() {
    if (_isSpinning) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();

    if (_remainingIndices.isEmpty) {
      _remainingIndices =
          List.generate(Batch2015Roster.friends.length, (i) => i);
    }

    final pickPos = _rng.nextInt(_remainingIndices.length);
    final chosenIdx = _remainingIndices.removeAt(pickPos);

    final n = Batch2015Roster.friends.length;
    final sliceAngle = (2 * math.pi) / n;
    final targetCenterAngle = -math.pi / 2 - (chosenIdx + 0.5) * sliceAngle;
    const twoPi = 2 * math.pi;
    final delta =
        (((targetCenterAngle - _currentAngle) % twoPi) + twoPi) % twoPi;

    _startAngle = _currentAngle;
    _endAngle = _startAngle + (6 * twoPi) + delta;
    _pendingWinnerIdx = chosenIdx;
    _isSpinning = true;
    setState(() {});

    _wheelController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final total = Batch2015Roster.friends.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Who Got Caught?",
          style: GoogleFonts.playfairDisplay(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(35),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                "${_remainingIndices.length}/$total left",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // STEP 1: QUESTION CARD BEFORE SPIN
                _buildQuestionCard(),
                const SizedBox(height: 18),

                // STEP 2: 36-FRIEND SPIN WHEEL
                _buildWheelSection(),
                const SizedBox(height: 18),

                // STEP 3: FATE REVEAL CARD
                _buildWinnerCard(),
              ],
            ),
          ),
          ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            numberOfParticles: 24,
            colors: const [
              AppColors.primary,
              AppColors.metallicGold,
              AppColors.roseGold,
              AppColors.success,
              Color(0xFFDB2777),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.roseGold.withAlpha(110), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.blushPink,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "STEP 1 • SET QUESTION FIRST",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: AppColors.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _nextPresetQuestion,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.sync_rounded, size: 16),
                label: Text(
                  "Next Question",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _activeQuestion,
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              height: 1.38,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customController,
                  maxLength: 130,
                  onChanged: (_) => setState(() {}),
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    counterText: "",
                    isDense: true,
                    prefixIcon: const Icon(
                      Icons.chat_bubble_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    hintText: "Or write your own question (e.g. Who treats today?)...",
                    hintStyle: GoogleFonts.poppins(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                    filled: true,
                    fillColor: AppColors.warmIvory,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          BorderSide(color: AppColors.roseGold.withAlpha(110)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          BorderSide(color: AppColors.roseGold.withAlpha(110)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 1.4),
                    ),
                  ),
                ),
              ),
              if (_customController.text.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: "Use preset question",
                  onPressed: () {
                    _customController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded, color: AppColors.primary),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWheelSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.roseGold.withAlpha(110), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = math.min(constraints.maxWidth, 326.0);
                    return SizedBox(
                      width: size,
                      height: size,
                      child: CustomPaint(
                        painter: _FriendsWheelPainter(
                          friends: Batch2015Roster.friends,
                          remainingIndices: _remainingIndices.toSet(),
                          angle: _currentAngle,
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Golden Luxury Pointer at 12 o'clock
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.metallicGold, Color(0xFFB45309)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(80),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Transform.rotate(
                  angle: math.pi / 2,
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isSpinning ? null : _spinWheel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.roseGold.withAlpha(130),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 3,
                  ),
                  icon: Icon(
                    _isSpinning
                        ? Icons.history_toggle_off_rounded
                        : Icons.touch_app,
                    size: 20,
                  ),
                  label: Text(
                    _isSpinning
                        ? "Spinning 36 Friends..."
                        : "STEP 2: SPIN THE WHEEL!",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _isSpinning ? null : _resetWheelPool,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.roseGold.withAlpha(160)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "Reset",
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWinnerCard() {
    final winner = _winner;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: winner == null
            ? const LinearGradient(
                colors: [Colors.white, AppColors.warmIvory],
              )
            : const LinearGradient(
                colors: [Color(0xFF8B1538), Color(0xFF650D2B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: winner == null
              ? AppColors.roseGold.withAlpha(100)
              : AppColors.metallicGold,
          width: 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: winner == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "WAITING FOR FATE",
                  style: GoogleFonts.poppins(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Pick or type a funny question above, then spin the wheel to catch someone from the 2015 batch!",
                  style: GoogleFonts.poppins(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.metallicGold.withAlpha(45),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.metallicGold.withAlpha(150)),
                      ),
                      child: Text(
                        "🎯 CAUGHT BY FATE!",
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  "${winner.name}!",
                  style: GoogleFonts.playfairDisplay(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "${winner.house} • ${winner.role}",
                  style: GoogleFonts.poppins(
                    color: Colors.white.withAlpha(220),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
    );
  }
}

class _FriendsWheelPainter extends CustomPainter {
  final List<Batch2015Friend> friends;
  final Set<int> remainingIndices;
  final double angle;

  _FriendsWheelPainter({
    required this.friends,
    required this.remainingIndices,
    required this.angle,
  });

  static const List<Color> _palette = [
    Color(0xFF8B1538),
    Color(0xFFBE185D),
    Color(0xFFB45309),
    Color(0xFF1D4ED8),
    Color(0xFF047857),
    Color(0xFF6D28D9),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 4;
    final n = friends.length;
    final sliceAngle = (2 * math.pi) / n;
    final wheelRect = Rect.fromCircle(center: center, radius: radius);

    // Outer metallic ring
    final ringPaint = Paint()
      ..color = AppColors.metallicGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius + 1.5, ringPaint);

    final borderPaint = Paint()
      ..color = Colors.white.withAlpha(150)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    for (int i = 0; i < n; i++) {
      final start = angle + i * sliceAngle;
      final isAvailable = remainingIndices.contains(i);
      final baseColor = _palette[i % _palette.length];

      final slicePaint = Paint()
        ..color = isAvailable ? baseColor : baseColor.withAlpha(70)
        ..style = PaintingStyle.fill;

      canvas.drawArc(wheelRect, start, sliceAngle, true, slicePaint);
      canvas.drawArc(wheelRect, start, sliceAngle, true, borderPaint);

      // Draw crisp radial label
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(start + sliceAngle / 2);

      final rawName = friends[i].name;
      final displayName =
          rawName.length > 10 ? '${rawName.substring(0, 9)}.' : rawName;

      final tp = TextPainter(
        text: TextSpan(
          text: displayName,
          style: TextStyle(
            color: isAvailable ? Colors.white : AppColors.textPrimary,
            fontSize: 8.6,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(radius - tp.width - 7, -tp.height / 2));
      canvas.restore();
    }

    // Center hub badge
    final hubPaint = Paint()..color = Colors.white;
    final hubBorder = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, 27, hubPaint);
    canvas.drawCircle(center, 27, hubBorder);

    final centerText = TextPainter(
      text: TextSpan(
        text: "2015",
        style: GoogleFonts.poppins(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    centerText.paint(
      canvas,
      Offset(center.dx - centerText.width / 2,
          center.dy - centerText.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _FriendsWheelPainter oldDelegate) {
    return oldDelegate.angle != angle ||
        oldDelegate.remainingIndices.length != remainingIndices.length;
  }
}
