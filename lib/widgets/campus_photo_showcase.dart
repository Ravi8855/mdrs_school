import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/app_colors.dart';

class CampusPhotoMoment {
  final String asset;
  final String tag;
  final String title;
  final String caption;
  final double aspectRatio;

  const CampusPhotoMoment({
    required this.asset,
    required this.tag,
    required this.title,
    required this.caption,
    required this.aspectRatio,
  });
}

class CampusPhotoShowcaseScreen extends StatelessWidget {
  final String title;
  final List<CampusPhotoMoment> moments;
  final bool festiveAccent;

  const CampusPhotoShowcaseScreen({
    super.key,
    required this.title,
    required this.moments,
    this.festiveAccent = false,
  });

  void _openLightbox(BuildContext context, int initialIndex) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CampusPhotoLightboxPage(
          moments: moments,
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
          title,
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
        itemCount: moments.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) => _buildMomentCard(
          context,
          moments[index],
          index,
        ),
      ),
    );
  }

  Widget _buildMomentCard(
    BuildContext context,
    CampusPhotoMoment moment,
    int index,
  ) {
    final borderColor = festiveAccent
        ? AppColors.metallicGold.withAlpha(155)
        : AppColors.roseGold.withAlpha(115);

    return InkWell(
      onTap: () => _openLightbox(context, index),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          gradient: festiveAccent
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Color(0xFFFFF8F2)],
                )
              : null,
          color: festiveAccent ? null : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: borderColor,
            width: festiveAccent ? 1.3 : 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: (festiveAccent ? AppColors.metallicGold : AppColors.primary)
                  .withAlpha(festiveAccent ? 30 : 18),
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
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: festiveAccent
                      ? Border.all(
                          color: AppColors.metallicGold.withAlpha(90),
                          width: 1,
                        )
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: AspectRatio(
                    aspectRatio: moment.aspectRatio,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: '${title}_${moment.asset}',
                          child: _AdaptiveCampusPhoto(
                            assetPath: moment.asset,
                            fit: BoxFit.cover,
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

class CampusPhotoLightboxPage extends StatefulWidget {
  final List<CampusPhotoMoment> moments;
  final int initialIndex;

  const CampusPhotoLightboxPage({
    super.key,
    required this.moments,
    required this.initialIndex,
  });

  @override
  State<CampusPhotoLightboxPage> createState() =>
      _CampusPhotoLightboxPageState();
}

class _CampusPhotoLightboxPageState extends State<CampusPhotoLightboxPage> {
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
                    child: _AdaptiveCampusPhoto(
                      assetPath: item.asset,
                      fit: BoxFit.contain,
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

/// Loads local bundled photo when present (1.0.0+10+ APK), and seamlessly
/// falls back to cached GitHub raw URL on OTA-patched 1.0.0+8 / 1.0.0+9 APKs.
class _AdaptiveCampusPhoto extends StatelessWidget {
  static const String _rawBaseUrl =
      'https://raw.githubusercontent.com/Ravi8855/mdrs_school/main/';

  final String assetPath;
  final BoxFit fit;

  const _AdaptiveCampusPhoto({
    required this.assetPath,
    required this.fit,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      fit: fit,
      alignment: Alignment.center,
      errorBuilder: (context, error, stackTrace) {
        return CachedNetworkImage(
          imageUrl: '$_rawBaseUrl$assetPath',
          fit: fit,
          placeholder: (context, url) => Container(
            color: AppColors.blushPink,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.primary,
              ),
            ),
          ),
          errorWidget: (context, url, err) => Container(
            color: AppColors.blushPink,
            alignment: Alignment.center,
            child: const Icon(
              Icons.photo_rounded,
              color: AppColors.primary,
              size: 40,
            ),
          ),
        );
      },
    );
  }
}
