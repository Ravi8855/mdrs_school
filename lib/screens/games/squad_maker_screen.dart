import 'dart:async';
import 'dart:math' as math;
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_colors.dart';
import '../../data/batch2015_roster.dart';

class SquadMakerScreen extends StatefulWidget {
  const SquadMakerScreen({super.key});

  @override
  State<SquadMakerScreen> createState() => _SquadMakerScreenState();
}

class _SquadMakerScreenState extends State<SquadMakerScreen> {
  final math.Random _rng = math.Random();
  late final ConfettiController _confettiController;

  static const List<({String emoji, String title, String placeholder})> _roles = [
    (emoji: "📝", title: "Exam Bench Partner", placeholder: "Who lets you peek in exams?"),
    (emoji: "🍲", title: "Midnight Snack Partner", placeholder: "Who raids the mess jalebis?"),
    (emoji: "🏏", title: "Last-Over Cricket Hero", placeholder: "6 runs off 1 ball on ground!"),
  ];

  final List<Batch2015Friend?> _picks = [null, null, null];
  final List<String> _rollingLabels = ["—", "—", "—"];
  final Set<int> _spinningSlots = {};
  bool _spinningAll = false;
  SquadVerdict? _verdict;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(milliseconds: 1300));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _animateSlot(int idx, int durationMs) async {
    if (!mounted) return;
    setState(() => _spinningSlots.add(idx));

    final takenNames = <String>{
      for (int i = 0; i < _picks.length; i++)
        if (i != idx && _picks[i] != null) _picks[i]!.name,
    };
    final candidates = Batch2015Roster.friends
        .where((f) => !takenNames.contains(f.name))
        .toList();
    final chosen = candidates[_rng.nextInt(candidates.length)];

    final steps = (durationMs / 70).round().clamp(6, 20);
    for (int s = 0; s < steps; s++) {
      await Future.delayed(const Duration(milliseconds: 70));
      if (!mounted) return;
      final preview =
          Batch2015Roster.friends[_rng.nextInt(Batch2015Roster.friends.length)];
      setState(() {
        _rollingLabels[idx] = preview.name;
      });
    }

    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _picks[idx] = chosen;
      _rollingLabels[idx] = chosen.name;
      _spinningSlots.remove(idx);
    });
  }

  Future<void> _spinFullSquad() async {
    if (_spinningAll || _spinningSlots.isNotEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _spinningAll = true;
      _verdict = null;
      _picks[0] = null;
      _picks[1] = null;
      _picks[2] = null;
      _rollingLabels[0] = "—";
      _rollingLabels[1] = "—";
      _rollingLabels[2] = "—";
    });

    await _animateSlot(0, 720);
    await _animateSlot(1, 720);
    await _animateSlot(2, 760);

    if (!mounted) return;
    setState(() {
      _spinningAll = false;
      _verdict = Batch2015Roster
          .squadVerdicts[_rng.nextInt(Batch2015Roster.squadVerdicts.length)];
    });
    HapticFeedback.heavyImpact();
    _confettiController.play();
  }

  Future<void> _respinSingleSlot(int idx) async {
    if (_spinningAll || _spinningSlots.contains(idx)) return;
    HapticFeedback.lightImpact();
    await _animateSlot(idx, 620);
    if (!mounted) return;
    if (_picks[0] != null && _picks[1] != null && _picks[2] != null) {
      setState(() {
        _verdict = Batch2015Roster
            .squadVerdicts[_rng.nextInt(Batch2015Roster.squadVerdicts.length)];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
          "2015 Hostel Squad",
          style: GoogleFonts.playfairDisplay(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          ListView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // Header CTA card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.roseGold.withAlpha(110)),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 16,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      "Build Your 3-Friend Hostel Squad",
                      style: GoogleFonts.poppins(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Spin 3 classmates out of all 36 names into classic MDRS roles & unlock your Squad Verdict!",
                      style: GoogleFonts.poppins(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: _spinningAll ? null : _spinFullSquad,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppColors.roseGold.withAlpha(130),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 3,
                      ),
                      icon: Icon(
                        _spinningAll
                            ? Icons.sync_rounded
                            : Icons.touch_app,
                        size: 20,
                      ),
                      label: Text(
                        _spinningAll
                            ? "Drafting Your 2015 Squad..."
                            : "Spin Full Squad!",
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3 Role Slots
              for (int i = 0; i < 3; i++) ...[
                _buildSlotCard(i),
                const SizedBox(height: 12),
              ],

              // Squad Verdict Card
              if (_verdict != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B1538), Color(0xFF650D2B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border:
                        Border.all(color: AppColors.metallicGold, width: 1.3),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _verdict!.title,
                        style: GoogleFonts.playfairDisplay(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _verdict!.subtitle,
                        style: GoogleFonts.poppins(
                          color: Colors.white.withAlpha(225),
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSlotCard(int idx) {
    final role = _roles[idx];
    final picked = _picks[idx];
    final spinning = _spinningSlots.contains(idx);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: picked != null
              ? AppColors.primary.withAlpha(90)
              : AppColors.roseGold.withAlpha(100),
          width: 1.1,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.blushPink,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(role.emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.title.toUpperCase(),
                  style: GoogleFonts.poppins(
                    color: AppColors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  spinning ? _rollingLabels[idx] : (picked?.name ?? "—"),
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  spinning
                      ? "Rolling batch roster..."
                      : (picked?.role ?? role.placeholder),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: "Re-spin this role",
            onPressed: (_spinningAll || spinning)
                ? null
                : () => _respinSingleSlot(idx),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.blushPink,
              foregroundColor: AppColors.primary,
            ),
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
