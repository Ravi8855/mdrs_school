import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_colors.dart';
import '../../data/models.dart';

class AlumniProfileScreen extends StatelessWidget {
  final AlumniMember member;

  const AlumniProfileScreen({
    super.key,
    required this.member,
  });

  Widget _buildProfileImage(String imagePath) {
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return Image.network(
        imagePath,
        width: 125,
        height: 140,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 125,
          height: 140,
          color: AppColors.surfaceElevated,
          child: const Icon(Icons.person, color: AppColors.primary, size: 54),
        ),
      );
    }
    return Image.asset(
      imagePath,
      width: 125,
      height: 140,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        width: 125,
        height: 140,
        color: AppColors.surfaceElevated,
        child: const Icon(Icons.person, color: AppColors.primary, size: 54),
      ),
    );
  }

  String _deriveLocation() {
    if (member.location != null && member.location!.trim().isNotEmpty) {
      return member.location!.trim();
    }
    if (member.qual.toLowerCase().contains(' in ')) {
      final parts = member.qual.split(RegExp(r'\s+in\s+', caseSensitive: false));
      if (parts.length > 1 && parts.last.trim().isNotEmpty) {
        return parts.last.trim();
      }
    }
    return "Karnataka, India";
  }

  String _deriveDegree() {
    if (member.qualification != null && member.qualification!.trim().isNotEmpty) {
      return member.qualification!.trim();
    }
    if (member.qual.toLowerCase().contains(' in ')) {
      final parts = member.qual.split(RegExp(r'\s+in\s+', caseSensitive: false));
      if (parts.isNotEmpty && parts.first.trim().isNotEmpty) {
        return parts.first.trim();
      }
    }
    return member.qual;
  }

  String? _deriveInstitution() {
    if (member.collegeUniversity != null && member.collegeUniversity!.trim().isNotEmpty) {
      return member.collegeUniversity!.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final String degreeDisplay = _deriveDegree();
    final String locationDisplay = _deriveLocation();
    final String? institutionDisplay = _deriveInstitution();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.primary,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF8B1538), // Primary Burgundy
                Color(0xFF650D2B), // Deep Wine
                Color(0xFF4A041D), // Rich Imperial Wine
              ],
            ),
          ),
        ),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ),
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "ALUMNI PROFILE",
              style: GoogleFonts.cinzel(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
              ),
            ),
            Text(
              "MDRS DORIGUDDA",
              style: GoogleFonts.poppins(
                color: AppColors.metallicGold,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFD8A45B), Color(0xFFB45309)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD8A45B).withValues(alpha: 0.35),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified_rounded, color: Colors.white, size: 13),
                const SizedBox(width: 4),
                Text(
                  "VERIFIED",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Top Header Decorative Banner with slight overlap
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Burgundy Gradient Top Header Block
                Container(
                  width: double.infinity,
                  height: 90,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF650D2B),
                        Color(0xFF8B1538),
                      ],
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 25),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.school_rounded, color: AppColors.metallicGold.withValues(alpha: 0.8), size: 16),
                          const SizedBox(width: 6),
                          Text(
                            "HONOR ROLL OF MDRS ALUMNI",
                            style: GoogleFonts.cinzel(
                              color: AppColors.metallicGold,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Main Floating Hero Profile Card
                Padding(
                  padding: const EdgeInsets.only(top: 45, left: 16, right: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.cardBorder,
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: const Color(0xFFD8A45B).withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Portrait with Double Gold Luxury Border
                        Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Outer Gold Ring
                              Container(
                                width: 137,
                                height: 152,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFD8A45B),
                                      Color(0xFFC98B73),
                                      Color(0xFF8B1538),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFD8A45B).withValues(alpha: 0.35),
                                      blurRadius: 14,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                              // Inner White Framing
                              Container(
                                width: 131,
                                height: 146,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(21),
                                ),
                              ),
                              // Rounded Image
                              ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: _buildProfileImage(member.image),
                              ),
                              // Verified Badge on Bottom Right
                              Positioned(
                                bottom: 4,
                                right: 4,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF059669),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.25),
                                        blurRadius: 5,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Student Name
                        Text(
                          member.name,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cinzel(
                            color: AppColors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Subtitle Badge (Working or Qualification)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.lightRose,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.roseGold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                member.working != null ? Icons.work_outline_rounded : Icons.school_outlined,
                                color: AppColors.primary,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  member.working != null ? member.working! : member.qual,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    color: AppColors.primary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 3 Quick Highlights (Alma Mater • City • Education)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.cardBorder.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildStatItem(
                                  icon: Icons.account_balance_rounded,
                                  label: "ALMA MATER",
                                  value: "MDRS",
                                  accentColor: AppColors.primary,
                                ),
                              ),
                              Container(width: 1, height: 32, color: AppColors.cardBorder),
                              Expanded(
                                child: _buildStatItem(
                                  icon: Icons.location_on_rounded,
                                  label: "LOCATION",
                                  value: locationDisplay.split(',').first.trim(),
                                  accentColor: const Color(0xFFE11D48),
                                ),
                              ),
                              Container(width: 1, height: 32, color: AppColors.cardBorder),
                              Expanded(
                                child: _buildStatItem(
                                  icon: Icons.workspace_premium_rounded,
                                  label: "CREDENTIAL",
                                  value: degreeDisplay.split(' ').first.trim(),
                                  accentColor: const Color(0xFFD8A45B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Section Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "ACADEMIC & PROFESSIONAL DETAILS",
                  style: GoogleFonts.cinzel(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Card 1: Current Profession (if present)
            if (member.working != null && member.working!.trim().isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildInfoCard(
                  icon: Icons.business_center_rounded,
                  iconGradient: const [Color(0xFF0D9488), Color(0xFF0F766E)],
                  title: "Current Profession & Working",
                  primaryValue: member.working!,
                  subtitle: "Based in $locationDisplay",
                  badgeText: "Career Track",
                  badgeColor: const Color(0xFF0D9488),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Card 2: Higher Education & Degrees
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildInfoCard(
                icon: Icons.school_rounded,
                iconGradient: const [Color(0xFF8B1538), Color(0xFF650D2B)],
                title: "Higher Education & Stream",
                primaryValue: degreeDisplay,
                subtitle: institutionDisplay ?? "Pre-University & Higher Educational Track",
                badgeText: "Education",
                badgeColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // Card 3: Location / City Base
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildInfoCard(
                icon: Icons.location_on_rounded,
                iconGradient: const [Color(0xFFE11D48), Color(0xFFBE123C)],
                title: "Current City / Base",
                primaryValue: locationDisplay,
                subtitle: "Active Member • MDRS Alumni Network",
                badgeText: "City Base",
                badgeColor: const Color(0xFFE11D48),
              ),
            ),
            const SizedBox(height: 12),

            // Card 4: School Heritage
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildInfoCard(
                icon: Icons.account_balance_rounded,
                iconGradient: const [Color(0xFFD8A45B), Color(0xFFB45309)],
                title: "Alma Mater Institution",
                primaryValue: "Morarji Desai Residential School",
                subtitle: "Dorigudda Campus • Shahapur, Yadgir",
                badgeText: "Pride of MDRS",
                badgeColor: const Color(0xFFD8A45B),
              ),
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InkWell(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  final degree = _deriveDegree();
                  final loc = _deriveLocation();
                  final shareText =
                      "🎓 MDRS Alumni Profile: ${member.name}\n"
                      "📚 Qualification: $degree\n"
                      "${institutionDisplay != null ? '🏛️ Institute: $institutionDisplay\n' : ''}"
                      "${member.working != null ? '💼 Profession: ${member.working}\n' : ''}"
                      "📍 Location: $loc\n"
                      "🏫 Morarji Desai Residential School Dorigudda";
                  Clipboard.setData(ClipboardData(text: shareText));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: AppColors.deepWine,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.metallicGold, width: 1.2),
                      ),
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: AppColors.metallicGold),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "${member.name}'s profile copied to clipboard!",
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF8B1538),
                        Color(0xFF650D2B),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.metallicGold.withValues(alpha: 0.5),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.share_rounded, color: AppColors.metallicGold, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        "Share Alumni Profile",
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Back button
            TextButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textSecondary, size: 16),
              label: Text(
                "Back to Alumni Network",
                style: GoogleFonts.poppins(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color accentColor,
  }) {
    return Column(
      children: [
        Icon(icon, size: 18, color: accentColor),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            color: AppColors.textMuted,
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required List<Color> iconGradient,
    required String title,
    required String primaryValue,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.cardBorder,
          width: 0.9,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C8B1538),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon Container
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: iconGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: iconGradient.first.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title.toUpperCase(),
                        style: GoogleFonts.poppins(
                          color: AppColors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.3),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.poppins(
                          color: badgeColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  primaryValue,
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
