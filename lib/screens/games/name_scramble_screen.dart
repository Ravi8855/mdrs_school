import 'dart:math' as math;
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_colors.dart';
import '../../data/batch2015_roster.dart';

class NameScrambleScreen extends StatefulWidget {
  const NameScrambleScreen({super.key});

  @override
  State<NameScrambleScreen> createState() => _NameScrambleScreenState();
}

class _NameScrambleScreenState extends State<NameScrambleScreen> {
  static const String _bestScorePrefKey = 'name_scramble_best_score';

  final math.Random _rng = math.Random();
  late final ConfettiController _confettiController;

  late List<int> _poolIndices;
  final Set<String> _solvedNames = {};
  late Batch2015Friend _currentFriend;
  late List<String> _trayLetters;
  late List<int?> _placedTrayIndices;

  bool _showClue = false;
  bool _isSolved = false;
  bool _wrongAttempt = false;
  bool _completedAll = false;

  int _score = 0;
  int _streak = 0;
  int _bestScore = 0;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(milliseconds: 1300));
    _poolIndices = List.generate(Batch2015Roster.friends.length, (i) => i)
      ..shuffle(_rng);
    _loadNextPuzzle(initial: true);
    _loadBestScore();
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bestScore = prefs.getInt(_bestScorePrefKey) ?? 0;
    });
  }

  Future<void> _saveBestScoreIfHigher() async {
    if (_score <= _bestScore) return;
    _bestScore = _score;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bestScorePrefKey, _score);
  }

  List<String> _extractLetters(String name) {
    return name
        .toUpperCase()
        .split('')
        .where((ch) => ch.trim().isNotEmpty)
        .toList();
  }

  void _loadNextPuzzle({bool initial = false, String? excludeName}) {
    final remaining = _poolIndices.where((idx) {
      final friend = Batch2015Roster.friends[idx];
      return !_solvedNames.contains(friend.name);
    }).toList();

    if (remaining.isEmpty) {
      setState(() {
        _completedAll = true;
      });
      return;
    }

    int chosenPoolPos = 0;
    if (excludeName != null && remaining.length > 1) {
      final altIdx = remaining.indexWhere(
        (idx) => Batch2015Roster.friends[idx].name != excludeName,
      );
      if (altIdx != -1) chosenPoolPos = altIdx;
    }

    final chosenFriendIdx = remaining[chosenPoolPos];
    // Move chosen index to back of _poolIndices so skipped friends cycle nicely
    _poolIndices.remove(chosenFriendIdx);
    _poolIndices.add(chosenFriendIdx);

    final friend = Batch2015Roster.friends[chosenFriendIdx];
    final targetLetters = _extractLetters(friend.name);
    final scrambled = List<String>.from(targetLetters);

    if (targetLetters.toSet().length > 1) {
      for (int attempt = 0; attempt < 12; attempt++) {
        scrambled.shuffle(_rng);
        if (scrambled.join() != targetLetters.join()) break;
      }
    }

    void assignState() {
      _currentFriend = friend;
      _trayLetters = scrambled;
      _placedTrayIndices = List<int?>.filled(targetLetters.length, null);
      _showClue = false;
      _isSolved = false;
      _wrongAttempt = false;
    }

    if (initial) {
      assignState();
    } else {
      setState(assignState);
    }
  }

  void _tapTrayTile(int trayIndex) {
    if (_isSolved || _completedAll) return;
    if (_placedTrayIndices.contains(trayIndex)) return;
    final emptySlot = _placedTrayIndices.indexWhere((e) => e == null);
    if (emptySlot == -1) return;

    HapticFeedback.selectionClick();
    setState(() {
      _placedTrayIndices[emptySlot] = trayIndex;
      _wrongAttempt = false;
    });

    if (!_placedTrayIndices.contains(null)) {
      _checkAnswer();
    }
  }

  void _tapAnswerSlot(int slotIndex) {
    if (_isSolved || _completedAll) return;
    if (_placedTrayIndices[slotIndex] == null) return;

    HapticFeedback.lightImpact();
    setState(() {
      _placedTrayIndices[slotIndex] = null;
      _wrongAttempt = false;
    });
  }

  void _backspace() {
    if (_isSolved || _completedAll) return;
    final lastFilled = _placedTrayIndices.lastIndexWhere((e) => e != null);
    if (lastFilled == -1) return;
    HapticFeedback.lightImpact();
    setState(() {
      _placedTrayIndices[lastFilled] = null;
      _wrongAttempt = false;
    });
  }

  void _clearAll() {
    if (_isSolved || _completedAll) return;
    HapticFeedback.lightImpact();
    setState(() {
      _placedTrayIndices = List<int?>.filled(_placedTrayIndices.length, null);
      _wrongAttempt = false;
    });
  }

  void _reshuffleTray() {
    if (_isSolved || _completedAll) return;
    HapticFeedback.selectionClick();
    final targetLetters = _extractLetters(_currentFriend.name);
    final fresh = List<String>.from(targetLetters);
    if (targetLetters.toSet().length > 1) {
      for (int attempt = 0; attempt < 10; attempt++) {
        fresh.shuffle(_rng);
        if (fresh.join() != targetLetters.join()) break;
      }
    }
    setState(() {
      _trayLetters = fresh;
      _placedTrayIndices = List<int?>.filled(targetLetters.length, null);
      _wrongAttempt = false;
    });
  }

  void _skipWithoutRevealing() {
    if (_isSolved || _completedAll) return;
    HapticFeedback.lightImpact();
    _streak = 0;
    _loadNextPuzzle(excludeName: _currentFriend.name);
  }

  Future<void> _checkAnswer() async {
    final guess = _placedTrayIndices
        .map((trayIdx) => _trayLetters[trayIdx!])
        .join();
    final expected = _extractLetters(_currentFriend.name).join();

    if (guess == expected) {
      HapticFeedback.heavyImpact();
      final nextStreak = _streak + 1;
      final int earned = 25 + math.min<int>(nextStreak * 5, 25);
      setState(() {
        _isSolved = true;
        _wrongAttempt = false;
        _streak = nextStreak;
        _score += earned;
        _solvedNames.add(_currentFriend.name);
      });
      await _saveBestScoreIfHigher();
      _confettiController.play();
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _wrongAttempt = true;
      });
    }
  }

  void _restartRoster() {
    HapticFeedback.mediumImpact();
    setState(() {
      _solvedNames.clear();
      _completedAll = false;
      _streak = 0;
      _score = 0;
      _poolIndices.shuffle(_rng);
    });
    _loadNextPuzzle();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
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
          "Name Scramble",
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
                "${_solvedNames.length}/$total",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 11.5,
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Score & Streak Strip
                Row(
                  children: [
                    _buildStatCard("SCORE", "$_score", AppColors.primary),
                    const SizedBox(width: 10),
                    _buildStatCard("STREAK", "🔥 x$_streak", const Color(0xFFB45309)),
                    const SizedBox(width: 10),
                    _buildStatCard("BEST", "$_bestScore", AppColors.textPrimary),
                  ],
                ),
                const SizedBox(height: 16),

                if (_completedAll)
                  _buildAllCompletedCard()
                else ...[
                  _buildPuzzleCard(),
                  const SizedBox(height: 14),
                  _buildTrayCard(),
                ],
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

  Widget _buildStatCard(String label, String value, Color valueColor) {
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
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPuzzleCard() {
    final rawUpper = _currentFriend.name.toUpperCase();
    final letterCount = _placedTrayIndices.length;
    final boxWidth = letterCount >= 11 ? 30.0 : 37.0;
    final boxHeight = letterCount >= 11 ? 38.0 : 44.0;

    final slotWidgets = <Widget>[];
    int slotIdx = 0;
    for (int i = 0; i < rawUpper.length; i++) {
      final ch = rawUpper[i];
      if (ch == ' ') {
        slotWidgets.add(const SizedBox(width: 12));
        continue;
      }
      final capturedSlot = slotIdx;
      final trayIdx = _placedTrayIndices[capturedSlot];
      final placedLetter = trayIdx != null ? _trayLetters[trayIdx] : '';

      slotWidgets.add(
        GestureDetector(
          onTap: () => _tapAnswerSlot(capturedSlot),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: boxWidth,
            height: boxHeight,
            decoration: BoxDecoration(
              color: _isSolved
                  ? AppColors.success
                  : (trayIdx != null ? AppColors.primary : AppColors.warmIvory),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: _isSolved
                    ? AppColors.success
                    : (_wrongAttempt
                        ? AppColors.error
                        : (trayIdx != null
                            ? AppColors.primary
                            : AppColors.roseGold.withAlpha(150))),
                width: 1.4,
              ),
            ),
            child: Center(
              child: Text(
                placedLetter,
                style: GoogleFonts.poppins(
                  color: trayIdx != null ? Colors.white : AppColors.textMuted,
                  fontSize: letterCount >= 11 ? 15 : 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      );
      slotIdx++;
    }

    return Container(
      padding: const EdgeInsets.all(18),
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
                    "$letterCount LETTERS • 2015",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: AppColors.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _isSolved
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _showClue = !_showClue);
                      },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(
                  _showClue ? Icons.verified_rounded : Icons.search_rounded,
                  size: 16,
                ),
                label: Text(
                  _showClue ? "Hide Clue" : "Need Clue?",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (_showClue) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warmPeach,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.metallicGold.withAlpha(120)),
              ),
              child: Text(
                "💡 Clue: ${_currentFriend.scrambleClue}",
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            "Unscramble the Batchmate's Name",
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 8,
            children: slotWidgets,
          ),
          const SizedBox(height: 14),
          if (_wrongAttempt)
            Text(
              "Not quite! Tap any placed letter to return it or press Clear.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: AppColors.error,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            )
          else if (_isSolved)
            Column(
              children: [
                Text(
                  "🎉 Spot on! That's ${_currentFriend.name}!",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: AppColors.success,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${_currentFriend.house} • ${_currentFriend.role}",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _loadNextPuzzle(excludeName: _currentFriend.name);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.chevron_right_rounded, size: 19),
                    label: Text(
                      "Next Friend",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Text(
              "Tap the jumbled letters below in the right order.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTrayCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.roseGold.withAlpha(110)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: List.generate(_trayLetters.length, (idx) {
              final used = _placedTrayIndices.contains(idx);
              return InkWell(
                onTap: used ? null : () => _tapTrayTile(idx),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 42,
                  height: 46,
                  decoration: BoxDecoration(
                    color: used ? AppColors.warmIvory : AppColors.blushPink,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: used
                          ? AppColors.roseGold.withAlpha(60)
                          : AppColors.primary.withAlpha(110),
                      width: 1.2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      used ? '' : _trayLetters[idx],
                      style: GoogleFonts.poppins(
                        color: AppColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSolved ? null : _backspace,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: AppColors.roseGold.withAlpha(150)),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: Text(
                    "Undo",
                    style: GoogleFonts.poppins(
                        fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSolved ? null : _clearAll,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: AppColors.roseGold.withAlpha(150)),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: Text(
                    "Clear",
                    style: GoogleFonts.poppins(
                        fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSolved ? null : _reshuffleTray,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.roseGold.withAlpha(150)),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.sync_rounded, size: 17),
                  label: Text(
                    "Shuffle",
                    style: GoogleFonts.poppins(
                        fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: _isSolved ? null : _skipWithoutRevealing,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              label: Text(
                "Skip to Another Friend",
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllCompletedCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.metallicGold, width: 1.4),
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
          const Text("🏆", style: TextStyle(fontSize: 42)),
          const SizedBox(height: 10),
          Text(
            "All 36 Friends Unscrambled!",
            textAlign: TextAlign.center,
            style: GoogleFonts.playfairDisplay(
              color: AppColors.primary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "You know every single 2015 MDRS batchmate by heart! Final Score: $_score pts.",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _restartRoster,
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
                "Play Full Roster Again",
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
