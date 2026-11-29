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
    List<IconicMoment> localMoments = await loadLocalMoments();
    try {
      final res = await http
          .get(Uri.parse(cloudApiUrl))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final innerData = data['data'] as Map<String, dynamic>?;
        if (innerData != null && innerData['momentsJson'] != null) {
          final raw = innerData['momentsJson'];
          List<dynamic> momentsRaw = [];
          if (raw is String) {
            try {
              final decoded = jsonDecode(raw);
              if (decoded is List) {
                momentsRaw = decoded;
              } else if (decoded is Map<String, dynamic>) {
                momentsRaw = [decoded];
              }
            } catch (_) {}
          } else if (raw is List) {
            momentsRaw = raw;
          }

          final cloudMoments = momentsRaw
              .whereType<Map<String, dynamic>>()
              .map((e) => IconicMoment.fromMap(e))
              .toList();

          final merged = _mergeMoments(localMoments, cloudMoments);
          await saveLocalMoments(merged);

          // If local has moments that cloud does not have yet, or cloud has duplicates, push merged back to cloud!
          final cloudIds = cloudMoments.map((m) => m.id).toSet();
          final hasUnsyncedLocal = localMoments.any((m) => !cloudIds.contains(m.id));
          final cloudNeedsCleanup = cloudMoments.length != merged.length;
          if (hasUnsyncedLocal || cloudNeedsCleanup) {
            _uploadToCloud(merged);
          }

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
    final currentLocal = await loadLocalMoments();
    final updated = [
      newMoment,
      ...currentLocal.where((m) => m.id != newMoment.id)
    ];
    await saveLocalMoments(updated);

    try {
      final cloudRes = await http
          .get(Uri.parse(cloudApiUrl))
          .timeout(const Duration(seconds: 12));
      List<IconicMoment> cloudMoments = [];
      if (cloudRes.statusCode == 200) {
        final data = jsonDecode(cloudRes.body) as Map<String, dynamic>;
        final innerData = data['data'] as Map<String, dynamic>?;
        if (innerData != null && innerData['momentsJson'] != null) {
          final raw = innerData['momentsJson'];
          List<dynamic> momentsRaw = [];
          if (raw is String) {
            try {
              final decoded = jsonDecode(raw);
              if (decoded is List) {
                momentsRaw = decoded;
              } else if (decoded is Map<String, dynamic>) {
                momentsRaw = [decoded];
              }
            } catch (_) {}
          } else if (raw is List) {
            momentsRaw = raw;
          }

          cloudMoments = momentsRaw
              .whereType<Map<String, dynamic>>()
              .map((e) => IconicMoment.fromMap(e))
              .toList();
        }
      }
      final merged = _mergeMoments(updated, cloudMoments);
      await _uploadToCloud(merged);
      await saveLocalMoments(merged);
      return merged;
    } catch (e) {
      debugPrint('[MDRS] Error uploading new moment to cloud: $e');
    }
    return updated;
  }

  /// React to a moment with an emoji
  static Future<void> reactToMoment(String momentId, String emoji) async {
    final current = await loadLocalMoments();
    for (final m in current) {
      if (m.id == momentId) {
        m.reactions[emoji] = (m.reactions[emoji] ?? 0) + 1;
        break;
      }
    }
    await saveLocalMoments(current);

    try {
      final cloudRes = await http
          .get(Uri.parse(cloudApiUrl))
          .timeout(const Duration(seconds: 12));
      List<IconicMoment> cloudMoments = [];
      if (cloudRes.statusCode == 200) {
        final data = jsonDecode(cloudRes.body) as Map<String, dynamic>;
        final innerData = data['data'] as Map<String, dynamic>?;
        if (innerData != null && innerData['momentsJson'] != null) {
          final raw = innerData['momentsJson'];
          List<dynamic> momentsRaw = [];
          if (raw is String) {
            try {
              final decoded = jsonDecode(raw);
              if (decoded is List) {
                momentsRaw = decoded;
              } else if (decoded is Map<String, dynamic>) {
                momentsRaw = [decoded];
              }
            } catch (_) {}
          } else if (raw is List) {
            momentsRaw = raw;
          }

          cloudMoments = momentsRaw
              .whereType<Map<String, dynamic>>()
              .map((e) => IconicMoment.fromMap(e))
              .toList();
        }
      }
      final merged = _mergeMoments(current, cloudMoments);
      await _uploadToCloud(merged);
    } catch (e) {
      debugPrint('[MDRS] Error syncing reaction to cloud: $e');
    }
  }

  static Future<bool> _uploadToCloud(List<IconicMoment> moments) async {
    try {
      final payload = {
        'name': 'MDRS_ICONIC_MOMENTS_STUDENT_FEED_V1',
        'data': {
          'momentsJson': jsonEncode(moments.map((m) => m.toMap()).toList()),
          'updatedAt': DateTime.now().toIso8601String(),
        }
      };
      final res = await http
          .put(
            Uri.parse(cloudApiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[MDRS] Error uploading to cloud: $e');
      return false;
    }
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

    final list = map.values.toList();
    list.sort((a, b) => b.id.compareTo(a.id));

    // Deduplicate moments by same student and note/story
    final List<IconicMoment> deduplicated = [];
    final Set<String> seenNotes = {};
    for (final m in list) {
      if (m.id == 'moment_1795874507318') continue;
      final cleanStory = m.story.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final key = '${m.studentName.trim().toLowerCase()}_$cleanStory';
      if (!seenNotes.contains(key)) {
        seenNotes.add(key);
        deduplicated.add(m);
      }
    }
    return deduplicated;
  }

  static Future<List<IconicMoment>> loadLocalMoments() async {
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

  static Future<void> saveLocalMoments(List<IconicMoment> moments) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          localStorageKey, jsonEncode(moments.map((m) => m.toMap()).toList()));
    } catch (_) {}
  }
}
