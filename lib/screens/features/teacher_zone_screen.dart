import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_colors.dart';
import '../../data/models.dart';
import '../../data/static_data.dart';
import '../teachers_soundboard/teachers_soundboard_screen.dart';

class _TeacherMoment {
  final String asset;
  final String tag;
  final String category;
  final String title;
  final String caption;
  final double aspectRatio;

  const _TeacherMoment({
    required this.asset,
    required this.tag,
    required this.category,
    required this.title,
    required this.caption,
    required this.aspectRatio,
  });
}

class TeacherZoneScreen extends StatefulWidget {
  const TeacherZoneScreen({super.key});

  @override
  State<TeacherZoneScreen> createState() => _TeacherZoneScreenState();
}

class _TeacherZoneScreenState extends State<TeacherZoneScreen> {
  static const List<String> _categories = [
    'All',
    'Celebrations',
    'Campus',
    'Masters',
  ];

  static const List<_TeacherMoment> _moments = [
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_republic_assembly.jpg',
      tag: 'REPUBLIC DAY',
      category: 'Celebrations',
      title: 'Morning Flag Hoisting & Campus Assembly',
      caption:
          'Teachers and students gathered beside the tricolor flag, garlanded portraits, and our hand-drawn India map rangoli.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_school_banner.jpg',
      tag: 'MDRS DORIGUDDA',
      category: 'Campus',
      title: 'Beneath the MDRS Dorigudda Signboard',
      caption:
          'Standing proud under the Morarji Desai Residential School (S.C.) board with the Indian flag waving high above the courtyard.',
      aspectRatio: 3 / 4,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_rajyotsava_trip.jpg',
      tag: 'KANNADA RAJYOTSAVA',
      category: 'Masters',
      title: 'Masters On Campus Tour in Yellow-Red Scarves',
      caption:
          'A candid highway trip selfie of our faculty wearing the iconic Kannada Rajyotsava shawls together.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_tricolor_tribute.jpg',
      tag: 'NATIONAL TRIBUTE',
      category: 'Celebrations',
      title: 'Honoring Mahatma Gandhi & Dr. B.R. Ambedkar',
      caption:
          'Faculty members standing beside floral portraits at the main entrance during morning Republic Day celebrations.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_india_map_rangoli.jpg',
      tag: 'CAMPUS PRIDE',
      category: 'Campus',
      title: 'Teachers Together With India Map Rangoli',
      caption:
          'Lady and sir mentors framed together behind the tricolor map of India crafted on the school ground.',
      aspectRatio: 16 / 9,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_classroom_jayanti.jpg',
      tag: 'GANDHI JAYANTI',
      category: 'Celebrations',
      title: 'Indoor Jayanti Ceremony With Students',
      caption:
          'Teachers seated alongside students beneath the official school banner honoring Mahatma Gandhi & Lal Bahadur Shastri.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_faculty_portraits.jpg',
      tag: 'FACULTY UNITY',
      category: 'Masters',
      title: 'Courtyard Portrait Before Morning Speeches',
      caption:
          'Six MDRS masters sharing a formal moment together right beside the garlanded portraits in the courtyard.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_flag_pedestal.jpg',
      tag: 'PATRIOTIC MORNING',
      category: 'Campus',
      title: 'Around the Tiered Flagpost & Floral Rangoli',
      caption:
          'A warm wide frame of teachers standing beside the flagpole pedestal surrounded by colorful courtyard rangoli.',
      aspectRatio: 4 / 3,
    ),
  ];

  String _selectedCategory = 'All';

  List<_TeacherMoment> get _filteredMoments {
    if (_selectedCategory == 'All') return _moments;
    return _moments.where((m) => m.category == _selectedCategory).toList();
  }

  void _openLightbox(int initialIndex, List<_TeacherMoment> list) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TeacherPhotoLightbox(
          moments: list,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  void _openSoundboard() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeachersSoundboardScreen()),
    );
  }

  void _showMentorQuickCard(Teacher mentor, {bool isPrincipal = false}) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withAlpha(180),
      builder: (ctx) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4A0A1E), Color(0xFF280511)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.metallicGold, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(120),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: InkWell(
                    onTap: () => Navigator.pop(ctx),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(24),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.metallicGold, width: 2.2),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      mentor.image,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => const Icon(
                        Icons.person_rounded,
                        color: Colors.white,
                        size: 44,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.metallicGold.withAlpha(40),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.metallicGold.withAlpha(140),
                    ),
                  ),
                  child: Text(
                    isPrincipal ? 'PRINCIPAL • HEADMASTER' : mentor.subject.toUpperCase(),
                    style: GoogleFonts.poppins(
                      color: const Color(0xFFFDE68A),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  mentor.name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (mentor.bio != null && mentor.bio!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    mentor.bio!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withAlpha(215),
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 6),
                  Text(
                    'MDRS Dorigudda Faculty • Teaching ${mentor.subject}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withAlpha(200),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleMoments = _filteredMoments;
    final allMentors = [StaticData.principal, ...StaticData.teachers];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Teacher Zone',
          style: GoogleFonts.cinzel(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: 1.1,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: "Teachers' Soundboard",
            onPressed: _openSoundboard,
            icon: const Icon(Icons.record_voice_over_rounded, color: Colors.white),
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // 1. Luxury Editorial Hero Banner
          SliverToBoxAdapter(
            child: _buildHeroBanner(allMentors.length),
          ),

          // 2. Quick Jump 8-Photo Gallery Strip
          SliverToBoxAdapter(
            child: _buildQuickPreviewStrip(),
          ),

          // 3. Category Filter Pills
          SliverToBoxAdapter(
            child: _buildCategoryFilterBar(),
          ),

          // 4. Adaptive Full-Uncropped Photo Editorial Cards
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            sliver: SliverList.separated(
              itemCount: visibleMoments.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, index) => _buildPhotoMomentCard(
                visibleMoments[index],
                index,
                visibleMoments,
              ),
            ),
          ),

          // 5. Guiding Faculty Portrait Strip + Soundboard Shortcut
          SliverToBoxAdapter(
            child: _buildFacultyFooterSection(allMentors),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(int mentorCount) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4A0A1E),
            Color(0xFF7B1134),
            AppColors.deepWine,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.metallicGold.withAlpha(140),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(65),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.metallicGold.withAlpha(42),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.metallicGold.withAlpha(140),
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFFFDE68A),
                  size: 13,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'ಗುರು ದೇವೋ ಭವ • FACULTY HERITAGE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFFFDE68A),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mentors of MDRS Dorigudda',
            style: GoogleFonts.playfairDisplay(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Real campus ceremonies, morning assemblies & unforgettable moments of our teachers who guided every batch.',
            style: GoogleFonts.poppins(
              color: Colors.white.withAlpha(220),
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatChip('${_moments.length}', 'Campus Photos'),
              const SizedBox(width: 8),
              _buildStatChip('$mentorCount', 'Guiding Mentors'),
              const SizedBox(width: 8),
              _buildStatChip('Tap Photo', 'Zoom & Swipe'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(20),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withAlpha(38)),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: const Color(0xFFFDE68A),
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: Colors.white.withAlpha(210),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickPreviewStrip() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Gallery Reel (${_moments.length} Photos)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.playfairDisplay(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Tap to zoom',
                style: GoogleFonts.poppins(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _moments.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final moment = _moments[index];
              return GestureDetector(
                onTap: () => _openLightbox(index, _moments),
                child: Container(
                  width: 106,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.roseGold.withAlpha(150),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withAlpha(20),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.5),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          moment.asset,
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, -0.25),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withAlpha(190),
                                ],
                              ),
                            ),
                            child: Text(
                              '0${index + 1}',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilterBar() {
    return Container(
      height: 52,
      margin: const EdgeInsets.only(top: 12, bottom: 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = _selectedCategory == cat;
          final count = cat == 'All'
              ? _moments.length
              : _moments.where((m) => m.category == cat).length;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedCategory = cat);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.roseGold.withAlpha(110),
                  width: 1.1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withAlpha(45),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  '$cat ($count)',
                  style: GoogleFonts.poppins(
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPhotoMomentCard(
    _TeacherMoment moment,
    int index,
    List<_TeacherMoment> list,
  ) {
    return InkWell(
      onTap: () => _openLightbox(index, list),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppColors.roseGold.withAlpha(115),
            width: 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withAlpha(18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Full uncropped image preserving each photo's exact natural ratio
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: moment.aspectRatio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: moment.asset,
                        child: Image.asset(
                          moment.asset,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (c, e, s) => Container(
                            color: AppColors.blushPink,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.photo_rounded,
                              color: AppColors.primary,
                              size: 40,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(165),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.metallicGold.withAlpha(190),
                              width: 0.9,
                            ),
                          ),
                          child: Text(
                            moment.tag,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFFDE68A),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(155),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.zoom_out_map_rounded,
                                color: Colors.white,
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'View',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    moment.title,
                    style: GoogleFonts.playfairDisplay(
                      color: AppColors.textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    moment.caption,
                    style: GoogleFonts.poppins(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.45,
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

  Widget _buildFacultyFooterSection(List<Teacher> allMentors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.metallicGold,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Our Guiding Faculty',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.playfairDisplay(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: allMentors.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final mentor = allMentors[index];
                final isPrincipal = index == 0;
                return GestureDetector(
                  onTap: () =>
                      _showMentorQuickCard(mentor, isPrincipal: isPrincipal),
                  child: Container(
                    width: 86,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isPrincipal
                            ? AppColors.metallicGold
                            : AppColors.roseGold.withAlpha(100),
                        width: isPrincipal ? 1.4 : 1.0,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isPrincipal
                                  ? AppColors.metallicGold
                                  : AppColors.primary.withAlpha(90),
                              width: 1.5,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              mentor.image,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => const Icon(
                                Icons.person_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          mentor.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: AppColors.textPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          mentor.subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: AppColors.textSecondary,
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: _openSoundboard,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.blushPink,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.roseGold.withAlpha(130),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.record_voice_over_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Open Teachers' Soundboard",
                          style: GoogleFonts.poppins(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Listen to iconic classroom dialogues & voice lines',
                          style: GoogleFonts.poppins(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeacherPhotoLightbox extends StatefulWidget {
  final List<_TeacherMoment> moments;
  final int initialIndex;

  const _TeacherPhotoLightbox({
    required this.moments,
    required this.initialIndex,
  });

  @override
  State<_TeacherPhotoLightbox> createState() => _TeacherPhotoLightboxState();
}

class _TeacherPhotoLightboxState extends State<_TeacherPhotoLightbox> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.moments[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${_currentIndex + 1} / ${widget.moments.length}  •  ${current.tag}',
          style: GoogleFonts.poppins(
            color: const Color(0xFFFDE68A),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.moments.length,
              onPageChanged: (idx) => setState(() => _currentIndex = idx),
              itemBuilder: (context, idx) {
                final item = widget.moments[idx];
                return Center(
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Hero(
                      tag: item.asset,
                      child: Image.asset(
                        item.asset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withAlpha(0),
                  Colors.black.withAlpha(235),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current.title,
                  style: GoogleFonts.playfairDisplay(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  current.caption,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withAlpha(210),
                    fontSize: 12.5,
                    height: 1.4,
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
