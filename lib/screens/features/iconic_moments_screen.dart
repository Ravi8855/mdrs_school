import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_colors.dart';
import '../../services/iconic_moments_service.dart';
import '../../services/supabase_service.dart';

class IconicMomentsScreen extends StatefulWidget {
  const IconicMomentsScreen({super.key});

  @override
  State<IconicMomentsScreen> createState() => _IconicMomentsScreenState();
}

class _IconicMomentsScreenState extends State<IconicMomentsScreen>
    with WidgetsBindingObserver {
  static const String _userReactionsKey = 'mdrs_user_reacted_emojis_v4';

  List<IconicMoment> _moments = [];
  Set<String> _userReactedKeys = {};
  String _selectedFilter = 'All';
  bool _isLoading = true;
  bool _isSyncing = false;
  String? _errorMessage;

  final List<String> _filters = [
    'All',
    '2013',
    '2014',
    '2015',
    '2016',
    '2017',
    'Sports',
    'Hostel',
    'Pranks',
  ];

  RealtimeChannel? _realtimeChannel;
  Timer? _fallbackSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initDataAndRealtime();
  }

  void _initDataAndRealtime() {
    _loadData();

    // 1. Enable Supabase Realtime for instant multi-device feed updates
    _realtimeChannel = IconicMomentsService.subscribeToMoments(
      onUpdate: () {
        if (mounted) {
          _syncFeed(isSilent: true);
        }
      },
    );

    // 2. Fallback polling timer (every 10 seconds) in case of socket reconnection
    _fallbackSyncTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) {
        _syncFeed(isSilent: true);
      }
    });
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _fallbackSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncFeed(isSilent: true);
    }
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedReactions = prefs.getStringList(_userReactionsKey) ?? [];
      if (mounted) {
        setState(() {
          _userReactedKeys = savedReactions.toSet();
        });
      }
    } catch (_) {}

    // Immediately display cached local moments for zero perceived latency
    final local = await IconicMomentsService.loadLocalMoments();
    if (mounted && local.isNotEmpty) {
      setState(() {
        _moments = local;
        _isLoading = false;
      });
    }

    // Fetch live school-wide moments from Supabase
    await _syncFeed(isSilent: local.isNotEmpty);
  }

  Future<void> _syncFeed({bool isSilent = false}) async {
    if (!isSilent && mounted) {
      setState(() {
        _isSyncing = true;
        _errorMessage = null;
      });
    }

    try {
      final moments = await IconicMomentsService.getMoments();
      if (mounted) {
        setState(() {
          _moments = moments;
          _isLoading = false;
          _isSyncing = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isSyncing = false;
          if (_moments.isEmpty) {
            _errorMessage = 'Unable to load iconic moments. Please check your connection.';
          }
        });
      }
    }
  }

  Future<void> _saveUserReactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_userReactionsKey, _userReactedKeys.toList());
    } catch (_) {}
  }

  void _onReact(IconicMoment moment, String emoji) {
    final key = '${moment.id}_$emoji';

    if (_userReactedKeys.contains(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You have already reacted with $emoji to this moment!'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      moment.reactions[emoji] = (moment.reactions[emoji] ?? 0) + 1;
      _userReactedKeys.add(key);
    });

    HapticFeedback.lightImpact();
    _saveUserReactions();
    IconicMomentsService.reactToMoment(moment.id, emoji);
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  void _showShareMomentDialog() {
    final nameCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final storyCtrl = TextEditingController();
    final imageCtrl = TextEditingController();

    String selectedBatch = '2015';
    String selectedCategory = 'Hostel';
    String selectedEmoji = '🏆';
    bool isSubmitting = false;

    final emojis = ['🏆', '😂', '🔥', '🎭', '⚡', '✍️', '🌧️', '🌟'];
    final categories = ['Hostel', 'Sports', 'Pranks', 'Classroom', 'Cultural', 'Farewell'];
    final batches = ['2013', '2014', '2015', '2016', '2017', 'Alumni'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(modalCtx).viewInsets.bottom + 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8B1E3F).withAlpha(20),
                            shape: BoxShape.circle,
                          ),
                          child: const Text('✨', style: TextStyle(fontSize: 22)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Share Your Iconic Moment',
                                style: GoogleFonts.cinzel(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                              Text(
                                'Stored in Supabase and visible to all students in your school!',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.grey),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const Divider(height: 24),

                    // Student Name
                    Text(
                      'Your Name *',
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        hintText: 'e.g. Ramesh Patil',
                        hintStyle: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black38),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Batch Selector
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Batch *',
                                style: GoogleFonts.poppins(
                                    fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedBatch,
                                    isExpanded: true,
                                    items: batches
                                        .map((b) => DropdownMenuItem(
                                              value: b,
                                              child: Text('$b Batch', style: GoogleFonts.poppins(fontSize: 12.5)),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) setModalState(() => selectedBatch = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Category *',
                                style: GoogleFonts.poppins(
                                    fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedCategory,
                                    isExpanded: true,
                                    items: categories
                                        .map((c) => DropdownMenuItem(
                                              value: c,
                                              child: Text(c, style: GoogleFonts.poppins(fontSize: 12.5)),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) setModalState(() => selectedCategory = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Badge Emoji Selection
                    Text(
                      'Choose Badge Emoji',
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: emojis.map((e) {
                        final isPicked = selectedEmoji == e;
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedEmoji = e),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isPicked ? const Color(0xFF8B1E3F).withAlpha(30) : const Color(0xFFF8FAFC),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isPicked ? const Color(0xFF8B1E3F) : Colors.grey.shade300,
                                width: isPicked ? 2 : 1,
                              ),
                            ),
                            child: Text(e, style: const TextStyle(fontSize: 18)),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),

                    // Title
                    Text(
                      'Moment Title *',
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        hintText: 'e.g. Winning 1st Place at District Sports',
                        hintStyle: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black38),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Story
                    Text(
                      'Your Story *',
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: storyCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Share what happened, who was there, and why it is unforgettable...',
                        hintStyle: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black38),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Optional Image URL
                    Text(
                      'Attached Image URL (Optional)',
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black87),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: imageCtrl,
                      decoration: InputDecoration(
                        hintText: 'https://... or photo link',
                        hintStyle: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black38),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final name = nameCtrl.text.trim();
                                final title = titleCtrl.text.trim();
                                final story = storyCtrl.text.trim();
                                final imgUrl = imageCtrl.text.trim();

                                if (name.isEmpty || title.isEmpty || story.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Please fill all required fields!'),
                                      backgroundColor: Color(0xFFE11D48),
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => isSubmitting = true);

                                final newMoment = IconicMoment(
                                  id: 'moment_${DateTime.now().millisecondsSinceEpoch}',
                                  schoolId: SupabaseService.currentSchoolId,
                                  userId: SupabaseService.currentUserId,
                                  studentName: name,
                                  batch: selectedBatch,
                                  title: title,
                                  story: story,
                                  category: selectedCategory,
                                  badgeEmoji: selectedEmoji,
                                  imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
                                  createdAt: DateTime.now(),
                                );

                                setState(() {
                                  _moments.insert(0, newMoment);
                                });

                                Navigator.pop(modalCtx);
                                HapticFeedback.mediumImpact();

                                try {
                                  final created = await IconicMomentsService.addMoment(newMoment);
                                  if (mounted) {
                                    setState(() {
                                      final idx = _moments.indexWhere((m) => m.id == newMoment.id);
                                      if (idx != -1) {
                                        _moments[idx] = created;
                                      }
                                    });
                                  }
                                } catch (_) {}

                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Text('🎉 ', style: TextStyle(fontSize: 18)),
                                          Expanded(
                                            child: Text(
                                              'Your Iconic Moment is live in your school feed!',
                                              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: const Color(0xFF059669),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B1E3F),
                          foregroundColor: Colors.white,
                          elevation: 3,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          isSubmitting ? 'Sharing...' : 'Publish Iconic Moment',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showEditMomentDialog(IconicMoment moment) {
    final titleCtrl = TextEditingController(text: moment.title);
    final storyCtrl = TextEditingController(text: moment.story);
    final imageCtrl = TextEditingController(text: moment.imageUrl ?? '');
    String selectedBatch = moment.batch;
    String selectedCategory = moment.category;
    String selectedEmoji = moment.badgeEmoji;
    bool isSaving = false;

    final categories = ['Hostel', 'Sports', 'Pranks', 'Classroom', 'Cultural', 'Farewell'];
    final batches = ['2013', '2014', '2015', '2016', '2017', 'Alumni'];

    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dlgCtx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Icon(Icons.edit_note_rounded, color: Color(0xFF8B1E3F)),
                  const SizedBox(width: 8),
                  Text(
                    'Edit Iconic Moment',
                    style: GoogleFonts.cinzel(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Title', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('Story', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: storyCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.all(12),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Batch', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: batches.contains(selectedBatch) ? selectedBatch : batches[2],
                                items: batches
                                    .map((b) => DropdownMenuItem(value: b, child: Text(b, style: GoogleFonts.poppins(fontSize: 12))))
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) setDlgState(() => selectedBatch = val);
                                },
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Category', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: categories.contains(selectedCategory) ? selectedCategory : categories.first,
                                items: categories
                                    .map((c) => DropdownMenuItem(value: c, child: Text(c, style: GoogleFonts.poppins(fontSize: 12))))
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) setDlgState(() => selectedCategory = val);
                                },
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Image URL', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: imageCtrl,
                      decoration: InputDecoration(
                        hintText: 'https://... (optional)',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dlgCtx),
                  child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600)),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final newTitle = titleCtrl.text.trim();
                          final newStory = storyCtrl.text.trim();
                          final newImg = imageCtrl.text.trim();

                          if (newTitle.isEmpty || newStory.isEmpty) return;

                          setDlgState(() => isSaving = true);
                          await IconicMomentsService.updateMoment(
                            moment.id,
                            title: newTitle,
                            story: newStory,
                            category: selectedCategory,
                            batch: selectedBatch,
                            badgeEmoji: selectedEmoji,
                            imageUrl: newImg.isNotEmpty ? newImg : null,
                          );

                          if (mounted) {
                            setState(() {
                              final idx = _moments.indexWhere((m) => m.id == moment.id);
                              if (idx != -1) {
                                _moments[idx] = _moments[idx].copyWith(
                                  title: newTitle,
                                  story: newStory,
                                  category: selectedCategory,
                                  batch: selectedBatch,
                                  badgeEmoji: selectedEmoji,
                                  imageUrl: newImg.isNotEmpty ? newImg : null,
                                );
                              }
                            });
                          }

                          Navigator.pop(dlgCtx);
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Iconic moment updated successfully!')),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B1E3F),
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('Save', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteMoment(IconicMoment moment) {
    showDialog(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Moment?',
          style: GoogleFonts.cinzel(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Text(
          'Are you sure you want to delete this iconic moment? This action cannot be undone.',
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dlgCtx);
              setState(() {
                _moments.removeWhere((m) => m.id == moment.id);
              });
              await IconicMomentsService.deleteMoment(moment.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Moment deleted successfully.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
            child: Text('Delete', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  List<IconicMoment> get _filteredMoments {
    if (_selectedFilter == 'All') return _moments;
    if (['2013', '2014', '2015', '2016', '2017'].contains(_selectedFilter)) {
      return _moments.where((m) => m.batch.contains(_selectedFilter)).toList();
    }
    return _moments
        .where((m) => m.category.toLowerCase() == _selectedFilter.toLowerCase())
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final displayed = _filteredMoments;
    final currentUserId = SupabaseService.currentUserId;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDeep,
        title: Text(
          'Iconic Moments',
          style: GoogleFonts.cinzel(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Sync moments feed',
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFFCD34D),
                    ),
                  )
                : const Icon(Icons.sync_rounded, color: Colors.white),
            onPressed: () => _syncFeed(isSilent: false),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showShareMomentDialog,
        backgroundColor: const Color(0xFFF59E0B),
        foregroundColor: Colors.black,
        elevation: 4,
        icon: const Text('✨', style: TextStyle(fontSize: 18)),
        label: Text(
          'Share Your Moment',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _syncFeed(isSilent: false),
        color: const Color(0xFF8B1E3F),
        backgroundColor: Colors.white,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            // Top Hero Card with Share Option
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4A0E1F), Color(0xFF8B1E3F), Color(0xFFB02A50)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4A0E1F).withAlpha(90),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(30),
                            shape: BoxShape.circle,
                          ),
                          child: const Text('🏆', style: TextStyle(fontSize: 24)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MDRS Iconic Moments',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Share your memorable school moments for all students to see!',
                                style: GoogleFonts.poppins(
                                  color: Colors.white.withAlpha(210),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Option Button: Share Your Iconic Moment
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _showShareMomentDialog,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B),
                          foregroundColor: Colors.black,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        icon: const Text('✨', style: TextStyle(fontSize: 16)),
                        label: Text(
                          'Share Your Iconic Moment',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Filter Chips
            if (_moments.isNotEmpty)
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: _filters.map((filter) {
                      final isSelected = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            filter == 'All'
                                ? '🌟 All Moments'
                                : (['2013', '2014', '2015', '2016', '2017'].contains(filter)
                                    ? '$filter Batch'
                                    : filter),
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.white : AppColors.primaryDeep,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: const Color(0xFF8B1E3F),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected ? const Color(0xFF8B1E3F) : Colors.grey.shade300,
                            ),
                          ),
                          onSelected: (val) {
                            setState(() => _selectedFilter = filter);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 10)),

            // Loading Shimmer/Spinner
            if (_isLoading && _moments.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF8B1E3F)),
                ),
              )
            // Error State
            else if (_errorMessage != null && _moments.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(fontSize: 13, color: Colors.black87),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => _syncFeed(isSilent: false),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B1E3F),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            // Empty State
            else if (displayed.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFF59E0B).withAlpha(100), width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(15),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Text('✨', style: TextStyle(fontSize: 48)),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'No Iconic Moments Yet',
                          style: GoogleFonts.cinzel(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDeep,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Be the first student to add an unforgettable school moment! Tap the button above to share.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _showShareMomentDialog,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B1E3F),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          icon: const Text('✍️', style: TextStyle(fontSize: 16)),
                          label: Text(
                            'Add First Iconic Moment',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            // Moments Feed
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = displayed[index];
                      return _buildMomentCard(item, currentUserId);
                    },
                    childCount: displayed.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMomentCard(IconicMoment moment, String? currentUserId) {
    final bool canManage = moment.canEdit(currentUserId);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1E4E8), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Student Header
            Row(
              children: [
                // Avatar badge or photo
                if (moment.studentAvatarUrl != null && moment.studentAvatarUrl!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.network(
                      moment.studentAvatarUrl!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => _buildDefaultAvatar(moment.badgeEmoji),
                    ),
                  )
                else
                  _buildDefaultAvatar(moment.badgeEmoji),

                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              moment.studentName,
                              style: GoogleFonts.poppins(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Text(
                            _formatTimestamp(moment.createdAt),
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B1E3F).withAlpha(18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${moment.batch} Batch',
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF8B1E3F),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7).withAlpha(18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              moment.category,
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0284C7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Edit/Delete menu for author
                if (canManage)
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded, size: 20, color: Colors.grey.shade600),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showEditMomentDialog(moment);
                      } else if (val == 'delete') {
                        _confirmDeleteMoment(moment);
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18, color: Colors.blueGrey),
                            const SizedBox(width: 8),
                            Text('Edit Moment', style: GoogleFonts.poppins(fontSize: 12.5)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                            const SizedBox(width: 8),
                            Text('Delete', style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.redAccent)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              moment.title,
              style: GoogleFonts.cinzel(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDeep,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 6),

            // Story
            Text(
              moment.story,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFF334155),
                height: 1.5,
              ),
            ),

            // Attached Image (if available)
            if (moment.imageUrl != null && moment.imageUrl!.isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  moment.imageUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 100,
                    width: double.infinity,
                    color: Colors.grey.shade100,
                    child: Center(
                      child: Icon(Icons.broken_image_rounded, color: Colors.grey.shade400, size: 36),
                    ),
                  ),
                ),
              ),
            ],

            const Divider(height: 20),

            // 5 Emoji Reactions Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: IconicMoment.reactionEmojis.map((emoji) {
                final key = '${moment.id}_$emoji';
                final isReacted = _userReactedKeys.contains(key);
                final count = moment.reactions[emoji] ?? 0;

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _onReact(moment, emoji),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isReacted ? const Color(0xFF8B1E3F).withAlpha(20) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isReacted ? const Color(0xFF8B1E3F) : Colors.grey.shade200,
                        width: isReacted ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(emoji, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 4),
                        Text(
                          '$count',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isReacted ? const Color(0xFF8B1E3F) : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(String badgeEmoji) {
    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF8B1E3F), Color(0xFFC026D3)],
        ),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        badgeEmoji,
        style: const TextStyle(fontSize: 20),
      ),
    );
  }
}
