import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const QuickNoteApp());

class QuickNoteApp extends StatefulWidget {
  const QuickNoteApp({super.key});

  @override
  State<QuickNoteApp> createState() => _QuickNoteAppState();
}

class _QuickNoteAppState extends State<QuickNoteApp> {
  bool _isDarkMode = false;

  void _toggleDarkMode(bool value) {
    setState(() => _isDarkMode = value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Quick Note',
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6C453),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6C453),
          brightness: Brightness.dark,
        ),
      ),
      home: NotesHomeScreen(
        isDarkMode: _isDarkMode,
        onToggleDarkMode: _toggleDarkMode,
      ),
    );
  }
}

enum NoteFilter { notes, bookmark, reminder }

class CategoryRule {
  String id;
  String categoryName;
  String keyword;
  Color color;

  CategoryRule({
    required this.id,
    required this.categoryName,
    required this.keyword,
    required this.color,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryName': categoryName,
        'keyword': keyword,
        'color': color.toARGB32(),
      };

  factory CategoryRule.fromJson(Map<String, dynamic> json) => CategoryRule(
        id: json['id'] as String? ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        categoryName: json['categoryName'] as String? ?? 'General',
        keyword: json['keyword'] as String? ?? '',
        color: Color((json['color'] as int?) ?? 0xFFEAF3FF),
      );
}

class NoteItem {
  String id;
  String title;
  String body;
  String category;
  String dateLabel;
  String timeLabel;
  String? reminderLabel;
  Color cardColor;
  bool isBookmarked;

  NoteItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.dateLabel,
    required this.timeLabel,
    required this.cardColor,
    this.reminderLabel,
    this.isBookmarked = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'category': category,
        'dateLabel': dateLabel,
        'timeLabel': timeLabel,
        'reminderLabel': reminderLabel,
        'cardColor': cardColor.toARGB32(),
        'isBookmarked': isBookmarked,
      };

  factory NoteItem.fromJson(Map<String, dynamic> json) => NoteItem(
        id: json['id'] as String? ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        category: json['category'] as String? ?? 'General',
        dateLabel: json['dateLabel'] as String? ?? '19/12/2026',
        timeLabel: json['timeLabel'] as String? ?? '12:00 PM',
        reminderLabel: json['reminderLabel'] as String?,
        cardColor: Color((json['cardColor'] as int?) ?? 0xFFEAF3FF),
        isBookmarked: json['isBookmarked'] as bool? ?? false,
      );
}

class NotesHomeScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onToggleDarkMode;

  const NotesHomeScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleDarkMode,
  });

  @override
  State<NotesHomeScreen> createState() => _NotesHomeScreenState();
}

class _NotesHomeScreenState extends State<NotesHomeScreen> {
  NoteFilter _filter = NoteFilter.notes;
  bool _isSearching = false;
  String _searchQuery = '';
  bool _newestFirst = true;

  final List<Color> _pastelColors = const [
    Color(0xFFEAF3FF),
    Color(0xFFFFE7F2),
    Color(0xFFEAF7EE),
    Color(0xFFFFF7DC),
    Color(0xFFE4F4FF),
  ];

  final List<CategoryRule> _rules = [
    CategoryRule(
      id: 'r1',
      categoryName: 'Work',
      keyword: 'office',
      color: Color(0xFFEAF3FF),
    ),
    CategoryRule(
      id: 'r2',
      categoryName: 'Shopping',
      keyword: 'bazar',
      color: Color(0xFFEAF7EE),
    ),
    CategoryRule(
      id: 'r3',
      categoryName: 'Study',
      keyword: 'exam',
      color: Color(0xFFFFF7DC),
    ),
  ];

  final List<NoteItem> _notes = [
    NoteItem(
      id: '1',
      title: 'Office Marketing Plan',
      body: 'Campaign copy and ad slots review.',
      category: 'Work',
      dateLabel: '19/12/2026',
      timeLabel: '12:30 PM',
      reminderLabel: 'Tue, 2:00',
      cardColor: Color(0xFFEAF3FF),
      isBookmarked: true,
    ),
    NoteItem(
      id: '2',
      title: 'Bazar List',
      body: 'Coffee beans, oats, notebook.',
      category: 'Shopping',
      dateLabel: '19/12/2026',
      timeLabel: '09:50 AM',
      cardColor: Color(0xFFEAF7EE),
    ),
  ];

  CategoryRule? _matchRule(String title, String body) {
    final lowerTitle = title.toLowerCase();
    final lowerBody = body.toLowerCase();

    for (final rule in _rules) {
      final kw = rule.keyword.trim().toLowerCase();
      if (kw.isNotEmpty && lowerTitle.contains(kw)) return rule;
    }
    for (final rule in _rules) {
      final kw = rule.keyword.trim().toLowerCase();
      if (kw.isNotEmpty && lowerBody.contains(kw)) return rule;
    }
    return null;
  }

  String _exportBackupJson() {
    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'darkMode': widget.isDarkMode,
      'rules': _rules.map((r) => r.toJson()).toList(),
      'notes': _notes.map((n) => n.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  void _importBackupJson(String rawJson, {required bool replaceExisting}) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup format');
    }

    final rawRules = (decoded['rules'] as List?) ?? const [];
    final importedRules = <CategoryRule>[];
    for (final item in rawRules) {
      if (item is Map<String, dynamic>) {
        importedRules.add(CategoryRule.fromJson(item));
      } else if (item is Map) {
        importedRules.add(CategoryRule.fromJson(Map<String, dynamic>.from(item)));
      }
    }

    final rawNotes = (decoded['notes'] as List?) ?? const [];
    final importedNotes = <NoteItem>[];
    for (final item in rawNotes) {
      if (item is Map<String, dynamic>) {
        importedNotes.add(NoteItem.fromJson(item));
      } else if (item is Map) {
        importedNotes.add(NoteItem.fromJson(Map<String, dynamic>.from(item)));
      }
    }

    final darkMode = decoded['darkMode'] as bool?;

    setState(() {
      if (replaceExisting) {
        _rules
          ..clear()
          ..addAll(importedRules);
        _notes
          ..clear()
          ..addAll(importedNotes);
      } else {
        for (final r in importedRules) {
          if (!_rules.any((existing) => existing.id == r.id)) {
            _rules.add(r);
          }
        }
        for (final n in importedNotes) {
          if (!_notes.any((existing) => existing.id == n.id)) {
            _notes.insert(0, n);
          }
        }
      }
    });

    if (darkMode != null) {
      widget.onToggleDarkMode(darkMode);
    }
  }

  Future<void> _openBackupRestoreSheet() async {
    final importCtrl = TextEditingController();
    bool replaceExisting = true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Backup & Restore',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'নোট ও কাস্টম রুল JSON হিসেবে কপি করে সেভ রাখুন, পরে পেস্ট করে রিস্টোর করুন।',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_all_outlined),
                  label: const Text('Copy Backup JSON to Clipboard'),
                  onPressed: () async {
                    final jsonStr = _exportBackupJson();
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Backup JSON কপি হয়েছে')),
                    );
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: importCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Paste Backup JSON to Restore',
                    hintText: '{"version":1,"notes":[...]}',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.content_paste, size: 18),
                      label: const Text('Paste from Clipboard'),
                      onPressed: () async {
                        final data =
                            await Clipboard.getData(Clipboard.kTextPlain);
                        if (data?.text != null) {
                          importCtrl.text = data!.text!;
                        }
                      },
                    ),
                    const Spacer(),
                    const Text('Replace all'),
                    Switch(
                      value: replaceExisting,
                      onChanged: (v) => setSheetState(() => replaceExisting = v),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FilledButton.icon(
                  icon: const Icon(Icons.restore),
                  label: const Text('Restore Backup'),
                  onPressed: () {
                    final raw = importCtrl.text.trim();
                    if (raw.isEmpty) return;
                    try {
                      _importBackupJson(raw, replaceExisting: replaceExisting);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Backup সফলভাবে রিস্টোর হয়েছে')),
                      );
                    } catch (_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('JSON ঠিক নেই, আবার চেক করুন')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<NoteItem> get _visibleNotes {
    final list = _notes.where((note) {
      final matchesFilter = switch (_filter) {
        NoteFilter.notes => true,
        NoteFilter.bookmark => note.isBookmarked,
        NoteFilter.reminder => note.reminderLabel != null,
      };
      if (!matchesFilter) return false;

      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return note.title.toLowerCase().contains(q) ||
          note.body.toLowerCase().contains(q) ||
          note.category.toLowerCase().contains(q);
    }).toList();

    return _newestFirst ? list : list.reversed.toList();
  }

  Future<void> _openEditor({NoteItem? existing}) async {
    final result = await Navigator.push<NoteItem>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          existing: existing,
          pastelColors: _pastelColors,
          matchRule: _matchRule,
        ),
      ),
    );
    if (result == null) return;

    setState(() {
      final idx = _notes.indexWhere((n) => n.id == result.id);
      if (idx >= 0) {
        _notes[idx] = result;
      } else {
        _notes.insert(0, result);
      }
    });
  }

  Future<void> _openRulesManager() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RulesManagerScreen(
          rules: _rules,
          pastelColors: _pastelColors,
          onChanged: () => setState(() {}),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notes = _visibleNotes;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              const ListTile(
                title: Text(
                  'Quick Note',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                subtitle: Text('Smart Rules • Backup • Theme'),
              ),
              const Divider(),
              SwitchListTile(
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                title: const Text('Dark Mode'),
                value: widget.isDarkMode,
                onChanged: widget.onToggleDarkMode,
              ),
              ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('Auto Category Rules'),
                onTap: () {
                  Navigator.pop(context);
                  _openRulesManager();
                },
              ),
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text('Backup & Restore'),
                onTap: () {
                  Navigator.pop(context);
                  _openBackupRestoreSheet();
                },
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        title: _isSearching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search title, body, category...',
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : const Text(
                'All Notes',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 19),
              ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) _searchQuery = '';
                _isSearching = !_isSearching;
              });
            },
          ),
          IconButton(
            tooltip: 'Dark Mode',
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => widget.onToggleDarkMode(!widget.isDarkMode),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (value) {
              if (value == 'rules') _openRulesManager();
              if (value == 'backup') _openBackupRestoreSheet();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rules', child: Text('Auto Category Rules')),
              PopupMenuItem(value: 'backup', child: Text('Backup & Restore')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 12, 12),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Notes',
                  selected: _filter == NoteFilter.notes,
                  onTap: () => setState(() => _filter = NoteFilter.notes),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Bookmark',
                  selected: _filter == NoteFilter.bookmark,
                  onTap: () => setState(() => _filter = NoteFilter.bookmark),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Reminder',
                  selected: _filter == NoteFilter.reminder,
                  onTap: () => setState(() => _filter = NoteFilter.reminder),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Sort',
                  icon: const Icon(Icons.sort),
                  onPressed: () => setState(() => _newestFirst = !_newestFirst),
                ),
              ],
            ),
          ),
          Expanded(
            child: notes.isEmpty
                ? const Center(child: Text('কোনো নোট নেই'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
                    itemCount: notes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      return _NoteCard(
                        note: note,
                        isDark: isDark,
                        onTap: () => _openEditor(existing: note),
                        onToggleBookmark: () {
                          setState(() => note.isBookmarked = !note.isBookmarked);
                        },
                        onDelete: () {
                          setState(() => _notes.removeWhere((n) => n.id == note.id));
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: SizedBox(
        width: 62,
        height: 62,
        child: FloatingActionButton(
          shape: const CircleBorder(),
          backgroundColor: const Color(0xFFF6C453),
          foregroundColor: Colors.black87,
          elevation: 4,
          onPressed: () => _openEditor(),
          child: const Icon(Icons.note_add_outlined, size: 28),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? Colors.white12 : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? (isDark ? Colors.white38 : Colors.black26)
                : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final NoteItem note;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;
  final VoidCallback onDelete;

  const _NoteCard({
    required this.note,
    required this.isDark,
    required this.onTap,
    required this.onToggleBookmark,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark
        ? Color.alphaBlend(
            note.cardColor.withValues(alpha: 0.22), const Color(0xFF1E1E1E))
        : note.cardColor;
    final textColor = isDark ? Colors.white : Colors.black87;
    final mutedColor = isDark ? Colors.white70 : Colors.black54;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title.isEmpty ? 'Untitled' : note.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${note.category} • ${note.dateLabel}',
                          style: TextStyle(fontSize: 11.5, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    note.timeLabel,
                    style: TextStyle(fontSize: 11.5, color: mutedColor),
                  ),
                  SizedBox(
                    width: 30,
                    height: 28,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.more_vert, size: 18, color: mutedColor),
                      onSelected: (value) {
                        if (value == 'bookmark') onToggleBookmark();
                        if (value == 'delete') onDelete();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'bookmark',
                          child: Text(
                              note.isBookmarked ? 'Unbookmark' : 'Bookmark'),
                        ),
                        const PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (note.reminderLabel != null) ...[
                    Icon(Icons.alarm, size: 14, color: mutedColor),
                    const SizedBox(width: 4),
                    Text(
                      note.reminderLabel!,
                      style: TextStyle(fontSize: 11.5, color: mutedColor),
                    ),
                  ],
                  const Spacer(),
                  InkWell(
                    onTap: onToggleBookmark,
                    child: Icon(
                      note.isBookmarked ? Icons.star : Icons.star_border,
                      size: 18,
                      color: note.isBookmarked
                          ? const Color(0xFFF6C453)
                          : mutedColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NoteEditorScreen extends StatefulWidget {
  final NoteItem? existing;
  final List<Color> pastelColors;
  final CategoryRule? Function(String title, String body) matchRule;

  const NoteEditorScreen({
    super.key,
    this.existing,
    required this.pastelColors,
    required this.matchRule,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late final TextEditingController _reminderController;
  late Color _selectedColor;
  late String _category;
  late bool _bookmarked;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _bodyController = TextEditingController(text: e?.body ?? '');
    _reminderController = TextEditingController(text: e?.reminderLabel ?? '');
    _selectedColor = e?.cardColor ?? widget.pastelColors.first;
    _category = e?.category ?? 'General';
    _bookmarked = e?.isBookmarked ?? false;

    _titleController.addListener(_autoDetectCategory);
    _bodyController.addListener(_autoDetectCategory);
  }

  void _autoDetectCategory() {
    final matched = widget.matchRule(_titleController.text, _bodyController.text);
    if (matched != null &&
        (_category != matched.categoryName || _selectedColor != matched.color)) {
      setState(() {
        _category = matched.categoryName;
        _selectedColor = matched.color;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  void _save() {
    final now = TimeOfDay.now();
    final hour12 = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    final timeStr =
        '${hour12.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} $period';

    final matched = widget.matchRule(_titleController.text, _bodyController.text);
    final finalCategory = matched?.categoryName ?? _category;
    final finalColor = matched?.color ?? _selectedColor;

    final reminderText = _reminderController.text.trim();
    Navigator.pop(
      context,
      NoteItem(
        id: widget.existing?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        category: finalCategory,
        dateLabel: widget.existing?.dateLabel ?? '19/12/2026',
        timeLabel: timeStr,
        reminderLabel: reminderText.isEmpty ? null : reminderText,
        cardColor: finalColor,
        isBookmarked: _bookmarked,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? Color.alphaBlend(
            _selectedColor.withValues(alpha: 0.18), const Color(0xFF161616))
        : _selectedColor;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(widget.existing == null ? 'New Note' : 'Edit Note'),
        actions: [
          IconButton(
            icon: Icon(_bookmarked ? Icons.star : Icons.star_border),
            onPressed: () => setState(() => _bookmarked = !_bookmarked),
          ),
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Chip(label: Text('Category: $_category')),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'Title (e.g. Bazar list)',
                border: InputBorder.none,
              ),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            TextField(
              controller: _reminderController,
              decoration: const InputDecoration(
                hintText: 'Reminder (optional, e.g. Tue, 2:00)',
                prefixIcon: Icon(Icons.alarm, size: 18),
                border: InputBorder.none,
              ),
            ),
            const Divider(),
            Expanded(
              child: TextField(
                controller: _bodyController,
                maxLines: null,
                expands: true,
                decoration: const InputDecoration(
                  hintText: 'Write your note...',
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RulesManagerScreen extends StatefulWidget {
  final List<CategoryRule> rules;
  final List<Color> pastelColors;
  final VoidCallback onChanged;

  const RulesManagerScreen({
    super.key,
    required this.rules,
    required this.pastelColors,
    required this.onChanged,
  });

  @override
  State<RulesManagerScreen> createState() => _RulesManagerScreenState();
}

class _RulesManagerScreenState extends State<RulesManagerScreen> {
  void _addRuleDialog() {
    final keywordCtrl = TextEditingController();
    final categoryCtrl = TextEditingController();
    Color pickedColor = widget.pastelColors.first;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('নতুন Auto Rule যোগ করুন'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: keywordCtrl,
                decoration:
                    const InputDecoration(labelText: 'কাস্টম শব্দ (যেমন: বাজার)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: categoryCtrl,
                decoration: const InputDecoration(
                    labelText: 'ক্যাটাগরির নাম (যেমন: Shopping)'),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: widget.pastelColors.map((c) {
                  final active = c == pickedColor;
                  return GestureDetector(
                    onTap: () => setDialogState(() => pickedColor = c),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? Colors.amber : Colors.black26,
                          width: active ? 2.5 : 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('বাতিল')),
            ElevatedButton(
              onPressed: () {
                final kw = keywordCtrl.text.trim();
                final cat = categoryCtrl.text.trim();
                if (kw.isNotEmpty && cat.isNotEmpty) {
                  setState(() {
                    widget.rules.add(
                      CategoryRule(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        categoryName: cat,
                        keyword: kw,
                        color: pickedColor,
                      ),
                    );
                  });
                  widget.onChanged();
                }
                Navigator.pop(context);
              },
              child: const Text('সেভ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Auto Category Rules')),
      body: widget.rules.isEmpty
          ? const Center(child: Text('কোনো রুল নেই। নিচের + বাটনে চাপ দিন।'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.rules.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final r = widget.rules[i];
                final tileColor = isDark
                    ? Color.alphaBlend(
                        r.color.withValues(alpha: 0.22), const Color(0xFF1E1E1E))
                    : r.color;
                return Card(
                  color: tileColor,
                  child: ListTile(
                    title: Text(
                      '"${r.keyword}" → ${r.categoryName}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        setState(() => widget.rules.removeAt(i));
                        widget.onChanged();
                      },
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addRuleDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
