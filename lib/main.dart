import 'package:flutter/material.dart';

void main() => runApp(const QuickNoteApp());

class QuickNoteApp extends StatelessWidget {
  const QuickNoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Quick Note',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6C453),
          brightness: Brightness.light,
        ),
      ),
      home: const NotesHomeScreen(),
    );
  }
}

enum NoteFilter { notes, bookmark, reminder }

class NoteItem {
  String id;
  String title;
  String body;
  String dateLabel;
  String timeLabel;
  String? reminderLabel;
  Color cardColor;
  bool isBookmarked;

  NoteItem({
    required this.id,
    required this.title,
    required this.body,
    required this.dateLabel,
    required this.timeLabel,
    required this.cardColor,
    this.reminderLabel,
    this.isBookmarked = false,
  });
}

class NotesHomeScreen extends StatefulWidget {
  const NotesHomeScreen({super.key});

  @override
  State<NotesHomeScreen> createState() => _NotesHomeScreenState();
}

class _NotesHomeScreenState extends State<NotesHomeScreen> {
  NoteFilter _filter = NoteFilter.notes;
  bool _isSearching = false;
  String _searchQuery = '';
  bool _newestFirst = true;

  final List<Color> _pastelColors = const [
    Color(0xFFEAF3FF), // Soft Blue
    Color(0xFFFFE7F2), // Soft Pink
    Color(0xFFEAF7EE), // Soft Green
    Color(0xFFFFF7DC), // Soft Yellow
    Color(0xFFE4F4FF), // Sky Blue
  ];

  final List<NoteItem> _notes = [
    NoteItem(
      id: '1',
      title: 'Marketing',
      body: 'Campaign copy and ad slots review.',
      dateLabel: '28/04/2026',
      timeLabel: '12:30 PM',
      reminderLabel: 'Tue, 2:00',
      cardColor: Color(0xFFEAF3FF),
      isBookmarked: true,
    ),
    NoteItem(
      id: '2',
      title: 'Personal',
      body: 'Call dentist and renew ID.',
      dateLabel: '22/04/2026',
      timeLabel: '11:15 AM',
      cardColor: Color(0xFFFFE7F2),
    ),
    NoteItem(
      id: '3',
      title: 'Shopping',
      body: 'Coffee beans, oats, notebook.',
      dateLabel: '21/04/2026',
      timeLabel: '09:50 AM',
      cardColor: Color(0xFFEAF7EE),
    ),
    NoteItem(
      id: '4',
      title: 'University Notes',
      body: 'Operating systems chapter 4 summary.',
      dateLabel: '18/04/2026',
      timeLabel: '10:45 AM',
      reminderLabel: 'Fri, 9:00',
      cardColor: Color(0xFFFFF7DC),
    ),
  ];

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
          note.body.toLowerCase().contains(q);
    }).toList();

    if (!_newestFirst) {
      return list.reversed.toList();
    }
    return list;
  }

  Future<void> _openEditor({NoteItem? existing}) async {
    final result = await Navigator.push<NoteItem>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          existing: existing,
          pastelColors: _pastelColors,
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

  @override
  Widget build(BuildContext context) {
    final notes = _visibleNotes;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Drawer পরে যোগ করতে পারবেন')),
            );
          },
        ),
        title: _isSearching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes...',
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
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) _searchQuery = '';
                _isSearching = !_isSearching;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Archive খালি')),
              );
            },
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
                  icon: const Icon(Icons.sort, color: Colors.black54),
                  onPressed: () => setState(() => _newestFirst = !_newestFirst),
                ),
              ],
            ),
          ),
          Expanded(
            child: notes.isEmpty
                ? const Center(
                    child: Text(
                      'এখানে কোনো নোট নেই',
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
                    itemCount: notes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      return _NoteCard(
                        note: note,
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
          foregroundColor: Colors.white,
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
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? Colors.black26 : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? Colors.black87 : Colors.black54,
          ),
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final NoteItem note;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;
  final VoidCallback onDelete;

  const _NoteCard({
    required this.note,
    required this.onTap,
    required this.onToggleBookmark,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: note.cardColor,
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
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          note.dateLabel,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Colors.black45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    note.timeLabel,
                    style: const TextStyle(fontSize: 11.5, color: Colors.black45),
                  ),
                  SizedBox(
                    width: 30,
                    height: 28,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.more_vert, size: 18, color: Colors.black45),
                      onSelected: (value) {
                        if (value == 'bookmark') onToggleBookmark();
                        if (value == 'delete') onDelete();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'bookmark',
                          child: Text(note.isBookmarked ? 'Unbookmark' : 'Bookmark'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (note.reminderLabel != null) ...[
                    const Icon(Icons.alarm, size: 14, color: Colors.black54),
                    const SizedBox(width: 4),
                    Text(
                      note.reminderLabel!,
                      style: const TextStyle(fontSize: 11.5, color: Colors.black54),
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
                          : Colors.black38,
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

  const NoteEditorScreen({
    super.key,
    this.existing,
    required this.pastelColors,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late final TextEditingController _reminderController;
  late Color _selectedColor;
  late bool _bookmarked;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _bodyController = TextEditingController(text: e?.body ?? '');
    _reminderController = TextEditingController(text: e?.reminderLabel ?? '');
    _selectedColor = e?.cardColor ?? widget.pastelColors.first;
    _bookmarked = e?.isBookmarked ?? false;
  }

  void _save() {
    final now = TimeOfDay.now();
    final hour12 = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    final timeStr =
        '${hour12.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} $period';

    final reminderText = _reminderController.text.trim();
    Navigator.pop(
      context,
      NoteItem(
        id: widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        dateLabel: widget.existing?.dateLabel ?? '19/12/2026',
        timeLabel: timeStr,
        reminderLabel: reminderText.isEmpty ? null : reminderText,
        cardColor: _selectedColor,
        isBookmarked: _bookmarked,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _selectedColor,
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
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'Title',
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
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.pastelColors.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final c = widget.pastelColors[i];
                  final active = c == _selectedColor;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = c),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? Colors.black87 : Colors.black26,
                          width: active ? 2 : 1,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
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
