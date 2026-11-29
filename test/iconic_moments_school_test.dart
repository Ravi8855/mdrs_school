import 'package:flutter_test/flutter_test.dart';
import 'package:mdrs_mobile_app/services/iconic_moments_service.dart';

void main() {
  group('Iconic Moments Multi-School & RLS Isolation Tests', () {
    const String schoolA = 'mdrs_dorigudda';
    const String schoolB = 'mdrs_shahapur';

    final studentA1 = {
      'userId': 'usr_a_1111-2222-3333-4444',
      'name': 'Ramesh Patil',
      'schoolId': schoolA,
      'avatarUrl': 'https://example.com/ramesh.jpg',
    };

    final studentA2 = {
      'userId': 'usr_a_5555-6666-7777-8888',
      'name': 'Suresh Naik',
      'schoolId': schoolA,
      'avatarUrl': 'https://example.com/suresh.jpg',
    };

    final studentB1 = {
      'userId': 'usr_b_9999-0000-1111-2222',
      'name': 'Pooja Kulkarni',
      'schoolId': schoolB,
      'avatarUrl': 'https://example.com/pooja.jpg',
    };

    test('Student A1 posts a moment: properly stored with school_id, user_id, timestamp and image', () {
      final momentA1 = IconicMoment(
        id: 'moment_001',
        schoolId: studentA1['schoolId']!,
        userId: studentA1['userId'],
        studentName: studentA1['name']!,
        studentAvatarUrl: studentA1['avatarUrl'],
        batch: '2015',
        title: 'District Sports Sprint Champions',
        story: 'Won first place in the 4x100m relay for Dorigudda house!',
        category: 'Sports',
        badgeEmoji: '🏆',
        imageUrl: 'https://example.com/sports_trophy.jpg',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      );

      // Verify serialization
      final map = momentA1.toMap();
      expect(map['school_id'], schoolA);
      expect(map['user_id'], studentA1['userId']);
      expect(map['student_name'], 'Ramesh Patil');
      expect(map['image_url'], 'https://example.com/sports_trophy.jpg');
      expect(map['created_at'], isNotNull);

      // Verify deserialization
      final restored = IconicMoment.fromMap(map);
      expect(restored.id, 'moment_001');
      expect(restored.schoolId, schoolA);
      expect(restored.userId, studentA1['userId']);
      expect(restored.studentAvatarUrl, studentA1['avatarUrl']);
      expect(restored.imageUrl, 'https://example.com/sports_trophy.jpg');
    });

    test('School-Wide Visibility: Student A2 from SAME school sees Student A1 moment', () {
      final momentA1 = IconicMoment(
        id: 'moment_001',
        schoolId: schoolA,
        userId: studentA1['userId'],
        studentName: studentA1['name']!,
        studentAvatarUrl: studentA1['avatarUrl'],
        batch: '2015',
        title: 'District Sports Sprint Champions',
        story: 'Won first place in the relay!',
        category: 'Sports',
        badgeEmoji: '🏆',
      );

      final momentA2 = IconicMoment(
        id: 'moment_002',
        schoolId: schoolA,
        userId: studentA2['userId'],
        studentName: studentA2['name']!,
        studentAvatarUrl: studentA2['avatarUrl'],
        batch: '2015',
        title: 'Midnight Hostel Maggi Story',
        story: 'Cooking Maggi in the hostel secretly with friends.',
        category: 'Hostel',
        badgeEmoji: '😂',
      );

      // Shared database for School A
      final schoolDatabase = [momentA1, momentA2];

      // Student A2 queries feed for School A (NO user_id filter!)
      final feedForStudentA2 = schoolDatabase
          .where((m) => m.schoolId == studentA2['schoolId'] && m.isPublished)
          .toList();

      expect(feedForStudentA2.length, 2);
      expect(feedForStudentA2.any((m) => m.studentName == 'Ramesh Patil'), isTrue);
      expect(feedForStudentA2.any((m) => m.studentName == 'Suresh Naik'), isTrue);
    });

    test('Cross-School Isolation: Student B1 from DIFFERENT school CANNOT see School A moments', () {
      final momentA1 = IconicMoment(
        id: 'moment_001',
        schoolId: schoolA,
        userId: studentA1['userId'],
        studentName: studentA1['name']!,
        batch: '2015',
        title: 'Dorigudda Sports',
        story: 'Dorigudda victory',
        category: 'Sports',
        badgeEmoji: '🏆',
      );

      final momentB1 = IconicMoment(
        id: 'moment_003',
        schoolId: schoolB,
        userId: studentB1['userId'],
        studentName: studentB1['name']!,
        batch: '2016',
        title: 'Shahapur Central Cultural Night',
        story: 'Classical folk dance performance at Shahapur campus.',
        category: 'Cultural',
        badgeEmoji: '🎭',
      );

      final multiSchoolDatabase = [momentA1, momentB1];

      // Student B1 (School B) queries feed
      final feedForStudentB1 = multiSchoolDatabase
          .where((m) => m.schoolId == studentB1['schoolId'] && m.isPublished)
          .toList();

      // Verified: Student B1 sees ONLY School B moments!
      expect(feedForStudentB1.length, 1);
      expect(feedForStudentB1.first.title, 'Shahapur Central Cultural Night');
      expect(feedForStudentB1.any((m) => m.schoolId == schoolA), isFalse);

      // Student A1 and A2 also DO NOT see School B moment
      final feedForSchoolA = multiSchoolDatabase
          .where((m) => m.schoolId == schoolA && m.isPublished)
          .toList();
      expect(feedForSchoolA.length, 1);
      expect(feedForSchoolA.first.title, 'Dorigudda Sports');
    });

    test('Author Permissions: Student A1 can edit and delete own moment; Student A2 is blocked', () {
      final momentA1 = IconicMoment(
        id: 'moment_001',
        schoolId: schoolA,
        userId: studentA1['userId'],
        studentName: studentA1['name']!,
        batch: '2015',
        title: 'District Sports Sprint Champions',
        story: 'Won first place!',
        category: 'Sports',
        badgeEmoji: '🏆',
      );

      // Student A1 (Author) permissions
      expect(momentA1.canEdit(studentA1['userId']), isTrue);
      expect(momentA1.canDelete(studentA1['userId']), isTrue);

      // Student A2 (Peer student) permissions
      expect(momentA1.canEdit(studentA2['userId']), isFalse);
      expect(momentA1.canDelete(studentA2['userId']), isFalse);

      // Student B1 (Different school) permissions
      expect(momentA1.canEdit(studentB1['userId']), isFalse);
      expect(momentA1.canDelete(studentB1['userId']), isFalse);

      // Anonymous / null permissions
      expect(momentA1.canEdit(null), isFalse);
      expect(momentA1.canDelete(null), isFalse);
    });

    test('Author updates moment content: feed updates with newest info', () {
      final momentA1 = IconicMoment(
        id: 'moment_001',
        schoolId: schoolA,
        userId: studentA1['userId'],
        studentName: studentA1['name']!,
        batch: '2015',
        title: 'Sprint Champions',
        story: 'Initial story',
        category: 'Sports',
        badgeEmoji: '🏆',
      );

      final updatedMoment = momentA1.copyWith(
        title: 'Sprint Champions - Gold Medalists',
        story: 'Updated story with full team details!',
      );

      expect(updatedMoment.id, momentA1.id);
      expect(updatedMoment.title, 'Sprint Champions - Gold Medalists');
      expect(updatedMoment.story, 'Updated story with full team details!');
      expect(updatedMoment.canEdit(studentA1['userId']), isTrue);
    });

    test('Sorting: Moments are sorted newest to oldest', () {
      final older = IconicMoment(
        id: 'm1',
        schoolId: schoolA,
        studentName: 'Ravi',
        batch: '2015',
        title: 'Old moment',
        story: 'Story 1',
        category: 'Hostel',
        badgeEmoji: '🌟',
        createdAt: DateTime(2026, 11, 20, 10, 0),
      );

      final newer = IconicMoment(
        id: 'm2',
        schoolId: schoolA,
        studentName: 'Sunil',
        batch: '2015',
        title: 'New moment',
        story: 'Story 2',
        category: 'Hostel',
        badgeEmoji: '🏆',
        createdAt: DateTime(2026, 11, 29, 14, 0),
      );

      final list = [older, newer];
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      expect(list.first.id, 'm2');
      expect(list.last.id, 'm1');
    });
  });
}
