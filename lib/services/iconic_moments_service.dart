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

  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Cache-Control': 'no-cache, no-store, must-revalidate',
    'Pragma': 'no-cache',
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
  };

  static Uri _getEndpoint() {
    return Uri.parse('$cloudApiUrl?t=${DateTime.now().millisecondsSinceEpoch}');
  }

  /// Fetch moments from Cloud with local fallback & merge
  static Future<List<IconicMoment>> getMoments() async {
    List<IconicMoment> localMoments = await loadLocalMoments();
    try {
      final res = await http
          .get(_getEndpoint(), headers: _headers)
          .timeout(const Duration(seconds: 10));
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
    final updated = _mergeMoments([newMoment, ...currentLocal], []);
    await saveLocalMoments(updated);

    try {
      final cloudRes = await http
          .get(_getEndpoint(), headers: _headers)
          .timeout(const Duration(seconds: 10));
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
      // Retry uploading directly in background
      _uploadToCloud(updated);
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
          .get(_getEndpoint(), headers: _headers)
          .timeout(const Duration(seconds: 10));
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
    for (int attempt = 1; attempt <= 3; attempt++) {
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
              headers: _headers,
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          return true;
        }
      } catch (e) {
        debugPrint('[MDRS] Attempt $attempt failed uploading to cloud: $e');
        if (attempt < 3) {
          await Future.delayed(Duration(milliseconds: 400 * attempt));
        }
      }
    }
    return false;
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

    // Deduplicate moments by same student, title signature, or story content
    final List<IconicMoment> deduplicated = [];
    final Set<String> seenKeys = {};

    for (final m in list) {
      if (m.id == 'moment_1795874507318') continue;

      final normName = m.studentName.trim().toLowerCase();
      final cleanTitle = m.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final cleanStory = m.story.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

      // Key 1: exact student + title (e.g. "ravi_akkaforallagedoesntmatter")
      final titleKey = '${normName}_$cleanTitle';

      // Key 2: exact student + story signature
      final storyKey = '${normName}_$cleanStory';

      // Key 3: specific Akka note duplicate detection
      final isAkkaNote = normName.contains('ravi') &&
          (cleanTitle.contains('akka') || cleanStory.contains('akka'));
      final akkaKey = isAkkaNote ? 'ravi_akka_note_singleton' : null;

      if (seenKeys.contains(titleKey) ||
          seenKeys.contains(storyKey) ||
          (akkaKey != null && seenKeys.contains(akkaKey))) {
        // Merge reactions into the existing one
        final index = deduplicated.indexWhere((existing) =>
            (akkaKey != null &&
                existing.studentName.trim().toLowerCase().contains('ravi') &&
                (existing.title.toLowerCase().contains('akka') ||
                    existing.story.toLowerCase().contains('akka'))) ||
            '${existing.studentName.trim().toLowerCase()}_${existing.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}' ==
                titleKey ||
            '${existing.studentName.trim().toLowerCase()}_${existing.story.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}' ==
                storyKey);

        if (index != -1) {
          final target = deduplicated[index];
          final Map<String, int> mergedReactions = {};
          for (final emoji in IconicMoment.reactionEmojis) {
            final tCount = target.reactions[emoji] ?? 0;
            final mCount = m.reactions[emoji] ?? 0;
            mergedReactions[emoji] = tCount > mCount ? tCount : mCount;
          }
          // Preserve the best formatted card
          deduplicated[index] = IconicMoment(
            id: target.id,
            studentName: target.studentName,
            batch: target.batch,
            title: target.title.length >= m.title.length ? target.title : m.title,
            story: target.story.length >= m.story.length ? target.story : m.story,
            category: target.category,
            badgeEmoji: target.badgeEmoji,
            reactions: mergedReactions,
          );
        }
        continue;
      }

      seenKeys.add(titleKey);
      seenKeys.add(storyKey);
      if (akkaKey != null) seenKeys.add(akkaKey);
      deduplicated.add(m);
    }
    return deduplicated;
  }

  static Future<List<IconicMoment>> loadLocalMoments() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(localStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List;
        final list = decoded
            .map((e) => IconicMoment.fromMap(e as Map<String, dynamic>))
            .toList();
        final deduplicated = _mergeMoments(list, []);
        if (deduplicated.length != list.length) {
          await saveLocalMoments(deduplicated);
        }
        return deduplicated;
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
