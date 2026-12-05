import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class IconicMoment {
  final String id;
  final String schoolId;
  final String? userId;
  final String studentName;
  final String? studentAvatarUrl;
  final String batch;
  final String title;
  final String story;
  final String category;
  final String badgeEmoji;
  final String? imageUrl;
  final Map<String, int> reactions;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime? updatedAt;

  static const List<String> reactionEmojis = ['👏', '❤️', '😂', '🔥', '🏆'];

  IconicMoment({
    required this.id,
    this.schoolId = 'mdrs_dorigudda',
    this.userId,
    required this.studentName,
    this.studentAvatarUrl,
    required this.batch,
    required this.title,
    required this.story,
    required this.category,
    required this.badgeEmoji,
    this.imageUrl,
    Map<String, int>? reactions,
    this.isPublished = true,
    DateTime? createdAt,
    this.updatedAt,
  })  : reactions = reactions ?? {for (var e in reactionEmojis) e: 0},
        createdAt = createdAt ?? DateTime.now();

  bool canEdit(String? currentUserId) =>
      userId != null && currentUserId != null && userId == currentUserId;

  bool canDelete(String? currentUserId) =>
      userId != null && currentUserId != null && userId == currentUserId;

  IconicMoment copyWith({
    String? title,
    String? story,
    String? category,
    String? batch,
    String? badgeEmoji,
    String? imageUrl,
    String? studentAvatarUrl,
    Map<String, int>? reactions,
  }) {
    return IconicMoment(
      id: id,
      schoolId: schoolId,
      userId: userId,
      studentName: studentName,
      studentAvatarUrl: studentAvatarUrl ?? this.studentAvatarUrl,
      batch: batch ?? this.batch,
      title: title ?? this.title,
      story: story ?? this.story,
      category: category ?? this.category,
      badgeEmoji: badgeEmoji ?? this.badgeEmoji,
      imageUrl: imageUrl ?? this.imageUrl,
      reactions: reactions ?? this.reactions,
      isPublished: isPublished,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'schoolId': schoolId,
        'school_id': schoolId,
        'userId': userId,
        'user_id': userId,
        'studentName': studentName,
        'student_name': studentName,
        'studentAvatarUrl': studentAvatarUrl,
        'student_avatar_url': studentAvatarUrl,
        'batch': batch,
        'title': title,
        'story': story,
        'category': category,
        'badgeEmoji': badgeEmoji,
        'badge_emoji': badgeEmoji,
        'imageUrl': imageUrl,
        'image_url': imageUrl,
        'reactions': reactions,
        'isPublished': isPublished,
        'is_published': isPublished,
        'createdAt': createdAt.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  Map<String, dynamic> toSupabaseMap() => {
        'school_id': schoolId,
        if (userId != null && userId!.isNotEmpty) 'user_id': userId,
        'student_name': studentName,
        if (studentAvatarUrl != null) 'student_avatar_url': studentAvatarUrl,
        'batch': batch,
        'category': category,
        'badge_emoji': badgeEmoji,
        'title': title,
        'story': story,
        if (imageUrl != null) 'image_url': imageUrl,
        'reactions': reactions,
        'is_published': isPublished,
      };

  factory IconicMoment.fromMap(Map<String, dynamic> map) {
    dynamic rawReactions = map['reactions'];
    if (rawReactions is String) {
      try {
        rawReactions = jsonDecode(rawReactions);
      } catch (_) {
        rawReactions = null;
      }
    }

    final Map<String, dynamic>? reactionMap =
        rawReactions is Map<String, dynamic> ? rawReactions : null;

    final Map<String, int> rx = {
      for (var e in reactionEmojis)
        e: (reactionMap != null && reactionMap[e] != null)
            ? (reactionMap[e] as num).toInt()
            : 0,
    };

    DateTime parsedCreated = DateTime.now();
    final rawCreated = map['created_at'] ?? map['createdAt'];
    if (rawCreated != null) {
      parsedCreated =
          DateTime.tryParse(rawCreated.toString()) ?? DateTime.now();
    }

    DateTime? parsedUpdated;
    final rawUpdated = map['updated_at'] ?? map['updatedAt'];
    if (rawUpdated != null) {
      parsedUpdated = DateTime.tryParse(rawUpdated.toString());
    }

    return IconicMoment(
      id: (map['id'] ?? '').toString(),
      schoolId: (map['school_id'] ?? map['schoolId'] ?? 'mdrs_dorigudda').toString(),
      userId: map['user_id']?.toString() ?? map['userId']?.toString(),
      studentName: (map['student_name'] ?? map['studentName'] ?? 'Student').toString(),
      studentAvatarUrl: map['student_avatar_url']?.toString() ??
          map['studentAvatarUrl']?.toString(),
      batch: (map['batch'] ?? '2015').toString(),
      category: (map['category'] ?? 'Campus').toString(),
      badgeEmoji: (map['badge_emoji'] ?? map['badgeEmoji'] ?? '✨').toString(),
      title: (map['title'] ?? '').toString(),
      story: (map['story'] ?? '').toString(),
      imageUrl: map['image_url']?.toString() ?? map['imageUrl']?.toString(),
      reactions: rx,
      isPublished: map['is_published'] ?? map['isPublished'] ?? true,
      createdAt: parsedCreated,
      updatedAt: parsedUpdated,
    );
  }
}

class IconicMomentsService {
  static const String cloudObjectId = 'ff808181a09d98f701a222a11c8e7451';
  static const String cloudApiUrl =
      'https://api.restful-api.dev/objects/$cloudObjectId';
  static const String localStorageKey = 'mdrs_iconic_moments_students_v4';

  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Cache-Control': 'no-cache, no-store, must-revalidate',
    'Pragma': 'no-cache',
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
  };

  /// Fetch all published iconic moments belonging to the student's school.
  /// REMOVED: Incorrect current-user ID filters from the common feed.
  /// RLS policies in Supabase guarantee that students only see their own school's published moments.
  /// Seamless dual-source sync: Supabase is primary; legacy REST endpoint & local cache provide resilient fallback & backward-compatibility.
  static Future<List<IconicMoment>> getMoments({String? schoolId}) async {
    await SupabaseService.initialize();
    final targetSchool = schoolId ?? SupabaseService.currentSchoolId;
    List<IconicMoment> supabaseMoments = [];
    bool supabaseSuccess = false;

    // 1. Primary backend: Supabase
    if (SupabaseService.isConfigured) {
      try {
        final client = SupabaseService.client!;
        // NOTE: We do NOT filter by user_id here. All students in the school share this feed.
        final response = await client
            .from('iconic_moments')
            .select()
            .eq('school_id', targetSchool)
            .eq('is_published', true)
            .order('created_at', ascending: false);

        supabaseMoments = (response as List)
            .map((e) => IconicMoment.fromMap(e as Map<String, dynamic>))
            .toList();
        supabaseSuccess = true;
      } catch (e) {
        debugPrint('[MDRS] Supabase iconic moments fetch error: $e');
      }
    }

    // 2. Fallback cloud sync from api.restful-api.dev
    List<IconicMoment> cloudMoments = [];
    try {
      final res = await http
          .get(
            Uri.parse('$cloudApiUrl?t=${DateTime.now().millisecondsSinceEpoch}'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 8));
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

          cloudMoments = momentsRaw
              .whereType<Map<String, dynamic>>()
              .map((e) => IconicMoment.fromMap(e))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('[MDRS] Fallback cloud iconic moments fetch error: $e');
    }

    // 3. Merge Supabase moments with legacy cloud moments and local cache
    final localMoments = await loadLocalMoments();
    final mergedWithCloud = _mergeMoments(cloudMoments, localMoments);
    final combined = _mergeMoments(supabaseMoments, mergedWithCloud);

    await saveLocalMoments(combined);

    // 4. Auto-bridge: If cloud has moments not yet in Supabase, auto-insert into Supabase
    if (SupabaseService.isConfigured && supabaseSuccess) {
      _autoMigrateMissingToSupabase(combined, supabaseMoments, targetSchool);
    }

    // 5. Also keep fallback cloud updated so legacy devices have the latest feed
    if (cloudMoments.length < combined.length) {
      _uploadToCloudFallback(combined);
    }

    return combined;
  }

  static void _autoMigrateMissingToSupabase(
    List<IconicMoment> allMoments,
    List<IconicMoment> supabaseMoments,
    String schoolId,
  ) {
    if (!SupabaseService.isConfigured) return;
    final client = SupabaseService.client!;

    for (final moment in allMoments) {
      final normName = moment.studentName.trim().toLowerCase();
      final cleanTitle =
          moment.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final cleanStory =
          moment.story.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

      final alreadyInSupabase = supabaseMoments.any((sm) {
        if (sm.id == moment.id) return true;
        final sNormName = sm.studentName.trim().toLowerCase();
        final sTitle =
            sm.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        final sStory =
            sm.story.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        return sNormName == normName &&
            (sTitle == cleanTitle || sStory == cleanStory);
      });

      if (!alreadyInSupabase) {
        client.from('iconic_moments').insert({
          'school_id': schoolId,
          if (moment.userId != null && moment.userId!.isNotEmpty)
            'user_id': moment.userId,
          'student_name': moment.studentName,
          if (moment.studentAvatarUrl != null)
            'student_avatar_url': moment.studentAvatarUrl,
          'batch': moment.batch,
          'category': moment.category,
          'badge_emoji': moment.badgeEmoji,
          'title': moment.title,
          'story': moment.story,
          if (moment.imageUrl != null) 'image_url': moment.imageUrl,
          'reactions': moment.reactions,
          'is_published': true,
        }).then((_) {
          debugPrint(
              '[MDRS] Auto-migrated moment to Supabase: ${moment.studentName} - ${moment.title}');
        }).catchError((err) {
          debugPrint('[MDRS] Failed to auto-migrate moment to Supabase: $err');
        });
      }
    }
  }

  /// Add a new student moment to the shared database
  static Future<IconicMoment> addMoment(IconicMoment newMoment) async {
    await SupabaseService.initialize();
    IconicMoment created = newMoment;

    // 1. Supabase shared database
    if (SupabaseService.isConfigured) {
      try {
        final client = SupabaseService.client!;
        final insertPayload = newMoment.toSupabaseMap();
        final response = await client
            .from('iconic_moments')
            .insert(insertPayload)
            .select()
            .single();

        created = IconicMoment.fromMap(response);
      } catch (e) {
        debugPrint('[MDRS] Supabase iconic moment insert error: $e');
      }
    }

    // 2. Update local cache
    final local = await loadLocalMoments();
    final updated = _mergeMoments(
        [created, ...local.where((m) => m.id != created.id)], []);
    await saveLocalMoments(updated);

    // 3. Fallback cloud dual-write (so older app builds receive it too)
    _uploadToCloudFallback(updated);

    return created;
  }

  /// Update an existing moment (Only author can edit)
  static Future<bool> updateMoment(
    String momentId, {
    required String title,
    required String story,
    required String category,
    required String batch,
    String? badgeEmoji,
    String? imageUrl,
  }) async {
    if (SupabaseService.isConfigured) {
      try {
        final client = SupabaseService.client!;
        await client.from('iconic_moments').update({
          'title': title,
          'story': story,
          'category': category,
          'batch': batch,
          if (badgeEmoji != null) 'badge_emoji': badgeEmoji,
          if (imageUrl != null) 'image_url': imageUrl,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', momentId);

        // Update local cache
        final local = await loadLocalMoments();
        final index = local.indexWhere((m) => m.id == momentId);
        if (index != -1) {
          local[index] = local[index].copyWith(
            title: title,
            story: story,
            category: category,
            batch: batch,
            badgeEmoji: badgeEmoji,
            imageUrl: imageUrl,
          );
          await saveLocalMoments(local);
        }
        return true;
      } catch (e) {
        debugPrint('[MDRS] Supabase update moment error: $e');
        return false;
      }
    }

    // Local fallback update
    final local = await loadLocalMoments();
    final index = local.indexWhere((m) => m.id == momentId);
    if (index != -1) {
      local[index] = local[index].copyWith(
        title: title,
        story: story,
        category: category,
        batch: batch,
        badgeEmoji: badgeEmoji,
        imageUrl: imageUrl,
      );
      await saveLocalMoments(local);
      _uploadToCloudFallback(local);
      return true;
    }
    return false;
  }

  /// Delete an existing moment (Only author can delete)
  static Future<bool> deleteMoment(String momentId) async {
    if (SupabaseService.isConfigured) {
      try {
        final client = SupabaseService.client!;
        await client.from('iconic_moments').delete().eq('id', momentId);

        final local = await loadLocalMoments();
        await saveLocalMoments(local.where((m) => m.id != momentId).toList());
        return true;
      } catch (e) {
        debugPrint('[MDRS] Supabase delete moment error: $e');
        return false;
      }
    }

    final local = await loadLocalMoments();
    final updated = local.where((m) => m.id != momentId).toList();
    await saveLocalMoments(updated);
    _uploadToCloudFallback(updated);
    return true;
  }

  /// React to a moment with an emoji
  static Future<void> reactToMoment(String momentId, String emoji) async {
    // 1. Supabase database
    if (SupabaseService.isConfigured) {
      try {
        final client = SupabaseService.client!;
        // Try RPC first for concurrency safety
        try {
          await client.rpc('react_to_iconic_moment', params: {
            'p_moment_id': momentId,
            'p_emoji': emoji,
          });
        } catch (_) {
          // Fallback direct update
          final currentMoment = await client
              .from('iconic_moments')
              .select('reactions')
              .eq('id', momentId)
              .single();
          final reactions = Map<String, dynamic>.from(
              currentMoment['reactions'] as Map? ?? {});
          reactions[emoji] = ((reactions[emoji] as num?)?.toInt() ?? 0) + 1;
          await client
              .from('iconic_moments')
              .update({'reactions': reactions}).eq('id', momentId);
        }
      } catch (e) {
        debugPrint('[MDRS] Supabase reactToMoment error: $e');
      }
    }

    // 2. Local cache update
    final current = await loadLocalMoments();
    for (final m in current) {
      if (m.id == momentId) {
        m.reactions[emoji] = (m.reactions[emoji] ?? 0) + 1;
        break;
      }
    }
    await saveLocalMoments(current);

    // 3. Dual-sync to fallback cloud
    _uploadToCloudFallback(current);
  }

  /// Subscribe to Supabase Realtime changes for iconic_moments
  static RealtimeChannel? subscribeToMoments({required void Function() onUpdate}) {
    if (!SupabaseService.isConfigured) return null;

    try {
      final channel = SupabaseService.client!
          .channel('public:iconic_moments')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'iconic_moments',
            callback: (payload) {
              onUpdate();
            },
          )
          .subscribe();

      return channel;
    } catch (e) {
      debugPrint('[MDRS] Error subscribing to iconic moments realtime: $e');
      return null;
    }
  }

  static Future<bool> _uploadToCloudFallback(List<IconicMoment> moments) async {
    for (int attempt = 1; attempt <= 2; attempt++) {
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
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          return true;
        }
      } catch (e) {
        debugPrint('[MDRS] Fallback cloud upload attempt $attempt failed: $e');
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
          schoolId: m.schoolId,
          userId: m.userId ?? existing.userId,
          studentName: m.studentName,
          studentAvatarUrl: m.studentAvatarUrl ?? existing.studentAvatarUrl,
          batch: m.batch,
          title: m.title,
          story: m.story,
          category: m.category,
          badgeEmoji: m.badgeEmoji,
          imageUrl: m.imageUrl ?? existing.imageUrl,
          reactions: mergedReactions,
          createdAt: m.createdAt.isBefore(existing.createdAt)
              ? m.createdAt
              : existing.createdAt,
        );
      } else {
        map[m.id] = m;
      }
    }

    final list = map.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Deduplicate moments by same student, title signature, or story content
    final List<IconicMoment> deduplicated = [];
    final Set<String> seenKeys = {};

    for (final m in list) {
      if (m.id == 'moment_1795874507318') continue;

      final normName = m.studentName.trim().toLowerCase();
      final cleanTitle =
          m.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final cleanStory =
          m.story.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

      final titleKey = '${normName}_$cleanTitle';
      final storyKey = '${normName}_$cleanStory';

      final isAkkaNote = normName.contains('ravi') &&
          (cleanTitle.contains('akka') || cleanStory.contains('akka'));
      final akkaKey = isAkkaNote ? 'ravi_akka_note_singleton' : null;

      if (seenKeys.contains(titleKey) ||
          seenKeys.contains(storyKey) ||
          (akkaKey != null && seenKeys.contains(akkaKey))) {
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
          final bool isUuidTarget =
              target.id.contains('-') && target.id.length >= 32;
          final bool isUuidM = m.id.contains('-') && m.id.length >= 32;
          final preferredId =
              isUuidTarget ? target.id : (isUuidM ? m.id : target.id);

          deduplicated[index] = IconicMoment(
            id: preferredId,
            schoolId: target.schoolId,
            userId: target.userId ?? m.userId,
            studentName: target.studentName,
            studentAvatarUrl: target.studentAvatarUrl ?? m.studentAvatarUrl,
            batch: target.batch,
            title:
                target.title.length >= m.title.length ? target.title : m.title,
            story:
                target.story.length >= m.story.length ? target.story : m.story,
            category: target.category,
            badgeEmoji: target.badgeEmoji,
            imageUrl: target.imageUrl ?? m.imageUrl,
            reactions: mergedReactions,
            createdAt: target.createdAt,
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
