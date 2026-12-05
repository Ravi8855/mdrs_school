import 'package:flutter/material.dart';
import '../../widgets/campus_photo_showcase.dart';

class CelebrationsScreen extends StatelessWidget {
  const CelebrationsScreen({super.key});

  static const List<CampusPhotoMoment> _celebrations = [
    CampusPhotoMoment(
      asset: 'assets/images/celebration_ambedkar_placards.jpg',
      tag: 'CONSTITUTION DAY',
      title: 'Samvidhana Dinacharane & Student Tribute',
      caption:
          'Teachers and proud MDRS students holding handmade Kannada placards beside Dr. B.R. Ambedkar portrait on Constitution Day.',
      aspectRatio: 4 / 3,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/celebration_constitution_pledge.jpg',
      tag: 'PLEDGE CEREMONY',
      title: 'United Constitution Pledge from Above',
      caption:
          'Students and faculty raising their right arms in unison during the Samvidhana pledge in the morning sun.',
      aspectRatio: 16 / 9,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/celebration_morning_formation.jpg',
      tag: 'MORNING ASSEMBLY',
      title: 'Full School Disciplined Celebration Lines',
      caption:
          'Boys and girls standing in crisp uniform rows across the entire MDRS courtyard to mark Constitution Day together.',
      aspectRatio: 16 / 9,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/celebration_grand_rangoli_ground.jpg',
      tag: 'FLAG HOISTING',
      title: 'Campus Celebration Around India Map Rangoli',
      caption:
          'Hundreds of MDRSians gathered in a huge semicircle beside the tricolor India-map rangoli and flag pedestal.',
      aspectRatio: 2.0,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/celebration_flag_assembly_girls.jpg',
      tag: 'NATIONAL PRIDE',
      title: 'Festive Morning Program at the Flagpost',
      caption:
          'Students lined up in white uniforms with masters leading the morning celebration ceremony under warm sunshine.',
      aspectRatio: 2.0,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/celebration_teachers_day_gift.jpg',
      tag: "TEACHER'S DAY",
      title: 'Decorated Classroom & Festive Gift Presentation',
      caption:
          'Paper garlands, science charts, colorful outfits & heartfelt smiles as students present a keepsake gift to Sir.',
      aspectRatio: 4 / 3,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/celebration_lab_selfie.jpg',
      tag: 'CANDID JOY',
      title: 'Festive Computer-Lab Selfie With Friends & Sir',
      caption:
          'Unfiltered laughter and happy faces captured around the desk — the small moments that made MDRS feel like home.',
      aspectRatio: 1.0,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const CampusPhotoShowcaseScreen(
      title: 'Celebrations',
      moments: _celebrations,
      festiveAccent: true,
    );
  }
}
