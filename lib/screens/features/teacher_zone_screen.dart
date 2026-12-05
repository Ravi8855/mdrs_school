import 'package:flutter/material.dart';
import '../../widgets/campus_photo_showcase.dart';

class TeacherZoneScreen extends StatelessWidget {
  const TeacherZoneScreen({super.key});

  static const List<CampusPhotoMoment> _moments = [
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_republic_assembly.jpg',
      tag: 'REPUBLIC DAY',
      title: 'Morning Flag Hoisting & Campus Assembly',
      caption:
          'Teachers and students gathered beside the tricolor flag, garlanded portraits, and our hand-drawn India map rangoli.',
      aspectRatio: 4 / 3,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_school_banner.jpg',
      tag: 'MDRS DORIGUDDA',
      title: 'Beneath the MDRS Dorigudda Signboard',
      caption:
          'Standing proud under the Morarji Desai Residential School (S.C.) board with the Indian flag waving high above the courtyard.',
      aspectRatio: 3 / 4,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_rajyotsava_trip.jpg',
      tag: 'KANNADA RAJYOTSAVA',
      title: 'Masters On Campus Tour in Yellow-Red Scarves',
      caption:
          'A candid highway trip selfie of our faculty wearing the iconic Kannada Rajyotsava shawls together.',
      aspectRatio: 4 / 3,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_tricolor_tribute.jpg',
      tag: 'NATIONAL TRIBUTE',
      title: 'Honoring Mahatma Gandhi & Dr. B.R. Ambedkar',
      caption:
          'Faculty members standing beside floral portraits at the main entrance during morning Republic Day celebrations.',
      aspectRatio: 4 / 3,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_india_map_rangoli.jpg',
      tag: 'CAMPUS PRIDE',
      title: 'Teachers Together With India Map Rangoli',
      caption:
          'Lady and sir mentors framed together behind the tricolor map of India crafted on the school ground.',
      aspectRatio: 16 / 9,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_classroom_jayanti.jpg',
      tag: 'GANDHI JAYANTI',
      title: 'Indoor Jayanti Ceremony With Students',
      caption:
          'Teachers seated alongside students beneath the official school banner honoring Mahatma Gandhi & Lal Bahadur Shastri.',
      aspectRatio: 4 / 3,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_faculty_portraits.jpg',
      tag: 'FACULTY UNITY',
      title: 'Courtyard Portrait Before Morning Speeches',
      caption:
          'Six MDRS masters sharing a formal moment together right beside the garlanded portraits in the courtyard.',
      aspectRatio: 4 / 3,
    ),
    CampusPhotoMoment(
      asset: 'assets/images/teacher_zone_flag_pedestal.jpg',
      tag: 'PATRIOTIC MORNING',
      title: 'Around the Tiered Flagpost & Floral Rangoli',
      caption:
          'A warm wide frame of teachers standing beside the flagpole pedestal surrounded by colorful courtyard rangoli.',
      aspectRatio: 4 / 3,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const CampusPhotoShowcaseScreen(
      title: 'Teacher Zone',
      moments: _moments,
    );
  }
}
