import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_colors.dart';
import '../../data/batch2015_roster.dart';
import 'bell_rush_screen.dart';
import 'name_scramble_screen.dart';
import 'squad_maker_screen.dart';
import 'who_got_caught_screen.dart';

class PlayZoneScreen extends StatefulWidget {
  const PlayZoneScreen({super.key});

  @override
  State<PlayZoneScreen> createState() => _PlayZoneScreenState();
}

class _PlayZoneScreenState extends State<PlayZoneScreen> {
  int _rushBest = 0;
  int _scrambleBest = 0;

  @override
  void initState() {
    super.initState();
    _loadBestScores();
  }

  Future<void> _loadBestScores() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _rushBest = prefs.getInt('bell_rush_best_score') ?? 0;
      _scrambleBest = prefs.getInt('name_scramble_best_score') ?? 0;
    });
  }

  Future<void> _openGame(Widget screen) async {
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    _loadBestScores();
  }

  @override
  Widget build(BuildContext context) {
    final totalFriends = Batch2015Roster.friends.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDeep,
        elevation: 0,
        title: Text(
          "Play Zone",
          style: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // Top Showcase Banner
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.deepWine],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: AppColors.metallicGold.withAlpha(150), width: 1.1),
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.metallicGold.withAlpha(45),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.metallicGold.withAlpha(140)),
                  ),
                  child: Text(
                    "BATCH 2015 • $totalFriends FRIENDS ROSTER",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "MDRS Fun & Reunion Arcade",
                  style: GoogleFonts.playfairDisplay(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Spin fate, build your hostel squad, beat the 30-second bell, and unscramble all 36 classmates.",
                  style: GoogleFonts.poppins(
                    color: Colors.white.withAlpha(220),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                if (_rushBest > 0 || _scrambleBest > 0) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (_rushBest > 0)
                        _buildMiniScoreBadge("🔔 Bell Rush Best: $_rushBest"),
                      if (_scrambleBest > 0)
                        _buildMiniScoreBadge("🔤 Scramble Best: $_scrambleBest"),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          _buildGameTile(
            title: "Who Got Caught?",
            subtitle:
                "Pick or write a funny MDRS question first, then spin the 36-friend wheel to catch fate's choice!",
            icon: Icons.touch_app,
            badge: "IDEA 1 • SPIN WHEEL",
            accentColor: AppColors.primary,
            onTap: () => _openGame(const WhoGotCaughtScreen()),
          ),
          const SizedBox(height: 10),

          _buildGameTile(
            title: "Hostel Squad Maker",
            subtitle:
                "3-slot spin for Exam Bench Partner, Midnight Snack Partner & Last-Over Cricket Hero!",
            icon: Icons.groups_rounded,
            badge: "IDEA 2 • SQUAD SPIN",
            accentColor: const Color(0xFFB45309),
            onTap: () => _openGame(const SquadMakerScreen()),
          ),
          const SizedBox(height: 10),

          _buildGameTile(
            title: "30s Hostel Bell Rush",
            subtitle:
                "Beat the bell! Tap the right 2015 classmates for each MDRS prompt before 30 seconds end.",
            icon: Icons.campaign_rounded,
            badge: "IDEA 3 • FAST REFLEX",
            accentColor: const Color(0xFFBE185D),
            onTap: () => _openGame(const BellRushScreen()),
          ),
          const SizedBox(height: 10),

          _buildGameTile(
            title: "Name Scramble",
            subtitle:
                "Tap scrambled letter tiles to guess the hidden 2015 batchmate — zero reveal shortcuts!",
            icon: Icons.translate_rounded,
            badge: "WORD PUZZLE • 36 NAMES",
            accentColor: const Color(0xFF047857),
            onTap: () => _openGame(const NameScrambleScreen()),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniScoreBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(30),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildGameTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required String badge,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: AppColors.roseGold.withAlpha(100), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withAlpha(16),
              blurRadius: 14,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withAlpha(10),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accentColor.withAlpha(25),
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: accentColor.withAlpha(80), width: 1.0),
              ),
              child: Icon(icon, color: accentColor, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: accentColor.withAlpha(25),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: accentColor.withAlpha(70), width: 0.9),
                          ),
                          child: Text(
                            badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: accentColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.blushPink,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.roseGold.withAlpha(70),
                              width: 0.8),
                        ),
                        child: const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF4A343F),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
