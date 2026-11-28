import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class IconicMoment {
  final String id;
  final String studentName;
  final String batch;
  final String title;
  final String story;
  final String category;
  final String badgeEmoji;
  final Map<String, int> reactions;

  static const List<String> reactionEmojis = ['👏', '❤️', '😂', '🔥', '🏆'];

  IconicMoment({
    required this.id,
    required this.studentName,
    required this.batch,
    required this.title,
    required this.story,
    required this.category,
    required this.badgeEmoji,
    Map<String, int>? reactions,
  }) : reactions = reactions ?? {for (var e in reactionEmojis) e: 0};

  Map<String, dynamic> toMap() => {
        'id': id,
        'studentName': studentName,
        'batch': batch,
        'title': title,
        'story': story,
        'category': category,
        'badgeEmoji': badgeEmoji,
        'reactions': reactions,
      };

  factory IconicMoment.fromMap(Map<String, dynamic> map) {
    final rawReactions = map['reactions'] as Map<String, dynamic>?;
    final Map<String, int> rx = {
      for (var e in reactionEmojis)
        e: (rawReactions != null && rawReactions[e] != null)
            ? (rawReactions[e] as num).toInt()
            : 0,
    };

    return IconicMoment(
      id: map['id'] ?? '',
      studentName: map['studentName'] ?? '',
      batch: map['batch'] ?? '2013',
      title: map['title'] ?? '',
      story: map['story'] ?? '',
      category: map['category'] ?? 'Campus',
      badgeEmoji: map['badgeEmoji'] ?? '✨',
      reactions: rx,
    );
  }
}

class IconicMomentsService {
  static const String cloudObjectId = 'ff808181a09d98f701a222a11c8e7451';
  static const String cloudApiUrl =
      'https://api.restful-api.dev/objects/$cloudObjectId';
  static const String localStorageKey = 'mdrs_iconic_moments_students_v3';

  /// Fetch moments from Cloud with local fallback & merge
  static Future<List<IconicMoment>> getMoments() async {
    List<IconicMoment> localMoments = await _loadLocalMoments();
    try {
      final res = await http
          .get(Uri.parse(cloudApiUrl))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final innerData = data['data'] as Map<String, dynamic>?;
        if (innerData != null && innerData['momentsJson'] != null) {
          final momentsRaw =
              jsonDecode(innerData['momentsJson'] as String) as List;
          final cloudMoments = momentsRaw
              .map((e) => IconicMoment.fromMap(e as Map<String, dynamic>))
              .toList();

          final merged = _mergeMoments(localMoments, cloudMoments);
          await _saveLocalMoments(merged);
          return merged;
        }
      }
    } catch (e) {
      debugPrint('[MDRS] Error fetching cloud iconic moments: $e');
    }
    return localMoments;
  }

  /// Add a new student moment to Cloud & Local
  static Future<List<IconicMoment>> addMoment(IconicMoment newMoment) async {
    final currentLocal = await _loadLocalMoments();
    final updated = [
      newMoment,
      ...currentLocal.where((m) => m.id != newMoment.id)
    ];
    await _saveLocalMoments(updated);

    try {
      final cloudRes = await http
          .get(Uri.parse(cloudApiUrl))
          .timeout(const Duration(seconds: 6));
      List<IconicMoment> cloudMoments = [];
      if (cloudRes.statusCode == 200) {
        final data = jsonDecode(cloudRes.body) as Map<String, dynamic>;
        final innerData = data['data'] as Map<String, dynamic>?;
        if (innerData != null && innerData['momentsJson'] != null) {
          final momentsRaw =
              jsonDecode(innerData['momentsJson'] as String) as List;
          cloudMoments = momentsRaw
              .map((e) => IconicMoment.fromMap(e as Map<String, dynamic>))
              .toList();
        }
      }
      final merged = _mergeMoments(updated, cloudMoments);
      await _uploadToCloud(merged);
      await _saveLocalMoments(merged);
      return merged;
    } catch (e) {
      debugPrint('[MDRS] Error uploading new moment to cloud: $e');
    }
    return updated;
  }

  /// React to a moment with an emoji
  static Future<void> reactToMoment(String momentId, String emoji) async {
    final current = await _loadLocalMoments();
    for (final m in current) {
      if (m.id == momentId) {
        m.reactions[emoji] = (m.reactions[emoji] ?? 0) + 1;
        break;
      }
    }
    await _saveLocalMoments(current);

    try {
      final cloudRes = await http
          .get(Uri.parse(cloudApiUrl))
          .timeout(const Duration(seconds: 6));
      List<IconicMoment> cloudMoments = [];
      if (cloudRes.statusCode == 200) {
        final data = jsonDecode(cloudRes.body) as Map<String, dynamic>;
        final innerData = data['data'] as Map<String, dynamic>?;
        if (innerData != null && innerData['momentsJson'] != null) {
          final momentsRaw =
              jsonDecode(innerData['momentsJson'] as String) as List;
          cloudMoments = momentsRaw
              .map((e) => IconicMoment.fromMap(e as Map<String, dynamic>))
              .toList();
        }
      }
      final merged = _mergeMoments(current, cloudMoments);
      await _uploadToCloud(merged);
    } catch (e) {
      debugPrint('[MDRS] Error syncing reaction to cloud: $e');
    }
  }

  static Future<void> _uploadToCloud(List<IconicMoment> moments) async {
    final payload = {
      'name': 'MDRS_ICONIC_MOMENTS_STUDENT_FEED_V1',
      'data': {
        'momentsJson': jsonEncode(moments.map((m) => m.toMap()).toList()),
        'updatedAt': DateTime.now().toIso8601String(),
      }
    };
    await http
        .put(
          Uri.parse(cloudApiUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 8));
  }

  static List<IconicMoment> _mergeMoments(
      List<IconicMoment> listA, List<IconicMoment> listB) {
    final Map<String, IconicMoment> map = {};

    for (final m in listB) {
      map[m.id] = m;
    }

    for (final m in listA) {
      if (map.containsKey(m.id)) {
        final existing = map[m.id]!;
        final Map<String, int> mergedReactions = {};
        for (final emoji in IconicMoment.reactionEmojis) {
          final countA = m.reactions[emoji] ?? 0;
          final countB = existing.reactions[emoji] ?? 0;
          mergedReactions[emoji] = countA > countB ? countA : countB;
        }
        map[m.id] = IconicMoment(
          id: m.id,
          studentName: m.studentName,
          batch: m.batch,
          title: m.title,
          story: m.story,
          category: m.category,
          badgeEmoji: m.badgeEmoji,
          reactions: mergedReactions,
        );
      } else {
        map[m.id] = m;
      }
    }

    return map.values.toList();
  }

  static Future<List<IconicMoment>> _loadLocalMoments() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(localStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List;
        return decoded
            .map((e) => IconicMoment.fromMap(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<void> _saveLocalMoments(List<IconicMoment> moments) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          localStorageKey, jsonEncode(moments.map((m) => m.toMap()).toList()));
    } catch (_) {}
  }
}
