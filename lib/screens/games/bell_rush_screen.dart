import 'dart:async';
import 'dart:math' as math;
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_colors.dart';
import '../../data/batch2015_roster.dart';

class BellRushScreen extends StatefulWidget {
  const BellRushScreen({super.key});

  @override
  State<BellRushScreen> createState() => _BellRushScreenState();
}

enum _RushPhase { ready, playing, finished }

class _BellRushScreenState extends State<BellRushScreen> {
  static const String _bestScorePrefKey = 'bell_rush_best_score';

  final math.Random _rng = math.Random();
  late final ConfettiController _confettiController;
  Timer? _timer;

  _RushPhase _phase = _RushPhase.ready;
  int _timeLeft = 30;
  int _score = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _bestScore = 0;
  bool _newRecord = false;

  late BellRushChallenge _currentChallenge;
  List<Batch2015Friend> _choices = [];
  String _feedbackText = "";
  bool _feedbackPositive = true;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(milliseconds: 1400));
    _currentChallenge = Batch2015Roster.bellRushChallenges.first;
    _loadBestScore();
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bestScore = prefs.getInt(_bestScorePrefKey) ?? 0;
    });
  }

  Future<void> _saveBestScoreIfHigher(int score) async {
    if (score <= _bestScore) return;
    _bestScore = score;
    _newRecord = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bestScorePrefKey, score);
  }

  void _startChallenge() {
    _timer?.cancel();
    HapticFeedback.mediumImpact();
    setState(() {
      _phase = _RushPhase.playing;
      _timeLeft = 30;
      _score = 0;
      _streak = 0;
      _bestStreak = 0;
      _newRecord = false;
      _feedbackText = "";
    });
    _loadNextRound();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_timeLeft <= 1) {
        timer.cancel();
        _finishChallenge();
      } else {
        setState(() => _timeLeft--);
      }
    });
  }

  void _loadNextRound() {
    final challenges = Batch2015Roster.bellRushChallenges;
    final ch = challenges[_rng.nextInt(challenges.length)];
    final rightPool = Batch2015Roster.friends.where(ch.matcher).toList()
      ..shuffle(_rng);
    final wrongPool =
        Batch2015Roster.friends.where((f) => !ch.matcher(f)).toList()
          ..shuffle(_rng);

    final options = <Batch2015Friend>[
      rightPool.first,
      ...wrongPool.take(5),
    ]..shuffle(_rng);

    setState(() {
      _currentChallenge = ch;
      _choices = options;
    });
  }

  void _tapChoice(Batch2015Friend friend) {
    if (_phase != _RushPhase.playing || _timeLeft <= 0) return;
    if (_currentChallenge.matcher(friend)) {
      HapticFeedback.lightImpact();
      final nextStreak = _streak + 1;
      final int gained = 20 + math.min<int>(nextStreak * 5, 25);
      setState(() {
        _streak = nextStreak;
        _bestStreak = math.max(_bestStreak, nextStreak);
        _score += gained;
        _feedbackPositive = true;
        _feedbackText = "✅ +$gained pts! ${friend.name} (${friend.house})";
      });
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _streak = 0;
        _score = math.max(0, _score - 5);
        _feedbackPositive = false;
        _feedbackText = "❌ Oops! ${friend.name} is ${friend.house} (-5 pts)";
      });
    }
    _loadNextRound();
  }

  Future<void> _finishChallenge() async {
    await _saveBestScoreIfHigher(_score);
    if (!mounted) return;
    setState(() {
      _timeLeft = 0;
      _phase = _RushPhase.finished;
    });
    HapticFeedback.heavyImpact();
    if (_newRecord || _score >= 120) {
      _confettiController.play();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  String get _rankTitle {
    if (_score >= 180) return "👑 Hostel Bell Legend!";
    if (_score >= 100) return "⚡ Corridor Flash!";
    return "😴 Missed the 6 AM Bell!";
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
          "30s Hostel Bell Rush",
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
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top HUD
                Row(
                  children: [
                    _buildHudPill(
                      label: "TIME",
                      value: "${_timeLeft}s",
                      valueColor: _timeLeft <= 5 && _phase == _RushPhase.playing
                          ? AppColors.error
                          : AppColors.textPrimary,
                    ),
                    const SizedBox(width: 10),
                    _buildHudPill(
                      label: "SCORE",
                      value: "$_score",
                      valueColor: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    _buildHudPill(
                      label: "STREAK",
                      value: "🔥 x$_streak",
                      valueColor: const Color(0xFFB45309),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                if (_phase == _RushPhase.ready) _buildReadyCard(),
                if (_phase == _RushPhase.playing) _buildPlayingView(),
                if (_phase == _RushPhase.finished) _buildFinishedCard(),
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHudPill({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.roseGold.withAlpha(110)),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: GoogleFonts.poppins(
                color: valueColor,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadyCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.roseGold.withAlpha(110)),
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
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.blushPink,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.campaign_rounded,
              color: AppColors.primary,
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "Race the Hostel Bell!",
            textAlign: TextAlign.center,
            style: GoogleFonts.playfairDisplay(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "You have 30 seconds! Read each MDRS challenge (House Leaders, Scholars, Comedians, Houses) and tap the matching 2015 friend from 6 cards before the bell rings!",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          if (_bestScore > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.warmPeach,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.metallicGold.withAlpha(140)),
              ),
              child: Text(
                "🏆 Personal Best: $_bestScore pts",
                style: GoogleFonts.poppins(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _startChallenge,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 3,
              ),
              icon: const Icon(Icons.touch_app, size: 22),
              label: Text(
                "Start 30s Challenge!",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayingView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Prompt card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8B1538), Color(0xFF650D2B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: AppColors.cardShadow,
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.metallicGold.withAlpha(45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _currentChallenge.tag,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _currentChallenge.prompt,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 6 Friend Option Cards
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.35,
          children: _choices.map((friend) {
            return InkWell(
              onTap: () => _tapChoice(friend),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: AppColors.roseGold.withAlpha(130), width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    friend.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Instant feedback line
        SizedBox(
          height: 24,
          child: Center(
            child: Text(
              _feedbackText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: _feedbackPositive ? AppColors.success : AppColors.error,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFinishedCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.metallicGold, width: 1.3),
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
          Text(
            _rankTitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.playfairDisplay(
              color: AppColors.primary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (_newRecord) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.blushPink,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "🌟 NEW PERSONAL RECORD!",
                style: GoogleFonts.poppins(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            "Final Score: $_score pts",
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Best Combo Streak: 🔥 x$_bestStreak • High Score: $_bestScore pts",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _startChallenge,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: Text(
                "Play Again",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
