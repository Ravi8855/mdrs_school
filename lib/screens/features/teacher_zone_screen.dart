import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_colors.dart';

class _TeacherMoment {
  final String asset;
  final String tag;
  final String title;
  final String caption;
  final double aspectRatio;

  const _TeacherMoment({
    required this.asset,
    required this.tag,
    required this.title,
    required this.caption,
    required this.aspectRatio,
  });
}

class TeacherZoneScreen extends StatelessWidget {
  const TeacherZoneScreen({super.key});

  static const List<_TeacherMoment> _moments = [
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_republic_assembly.jpg',
      tag: 'REPUBLIC DAY',
      title: 'Morning Flag Hoisting & Campus Assembly',
      caption:
          'Teachers and students gathered beside the tricolor flag, garlanded portraits, and our hand-drawn India map rangoli.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_school_banner.jpg',
      tag: 'MDRS DORIGUDDA',
      title: 'Beneath the MDRS Dorigudda Signboard',
      caption:
          'Standing proud under the Morarji Desai Residential School (S.C.) board with the Indian flag waving high above the courtyard.',
      aspectRatio: 3 / 4,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_rajyotsava_trip.jpg',
      tag: 'KANNADA RAJYOTSAVA',
      title: 'Masters On Campus Tour in Yellow-Red Scarves',
      caption:
          'A candid highway trip selfie of our faculty wearing the iconic Kannada Rajyotsava shawls together.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_tricolor_tribute.jpg',
      tag: 'NATIONAL TRIBUTE',
      title: 'Honoring Mahatma Gandhi & Dr. B.R. Ambedkar',
      caption:
          'Faculty members standing beside floral portraits at the main entrance during morning Republic Day celebrations.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_india_map_rangoli.jpg',
      tag: 'CAMPUS PRIDE',
      title: 'Teachers Together With India Map Rangoli',
      caption:
          'Lady and sir mentors framed together behind the tricolor map of India crafted on the school ground.',
      aspectRatio: 16 / 9,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_classroom_jayanti.jpg',
      tag: 'GANDHI JAYANTI',
      title: 'Indoor Jayanti Ceremony With Students',
      caption:
          'Teachers seated alongside students beneath the official school banner honoring Mahatma Gandhi & Lal Bahadur Shastri.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_faculty_portraits.jpg',
      tag: 'FACULTY UNITY',
      title: 'Courtyard Portrait Before Morning Speeches',
      caption:
          'Six MDRS masters sharing a formal moment together right beside the garlanded portraits in the courtyard.',
      aspectRatio: 4 / 3,
    ),
    _TeacherMoment(
      asset: 'assets/images/teacher_zone_flag_pedestal.jpg',
      tag: 'PATRIOTIC MORNING',
      title: 'Around the Tiered Flagpost & Floral Rangoli',
      caption:
          'A warm wide frame of teachers standing beside the flagpole pedestal surrounded by colorful courtyard rangoli.',
      aspectRatio: 4 / 3,
    ),
  ];

  void _openLightbox(BuildContext context, int initialIndex) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TeacherPhotoLightbox(
          moments: _moments,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
      ),
      body: ListView.separated(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        itemCount: _moments.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) => _buildPhotoMomentCard(
          context,
          _moments[index],
          index,
        ),
      ),
    );
  }

  Widget _buildPhotoMomentCard(
    BuildContext context,
    _TeacherMoment moment,
    int index,
  ) {
    return InkWell(
      onTap: () => _openLightbox(context, index),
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
