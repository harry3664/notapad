import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const AppSearcherApp());

class AppSearcherApp extends StatelessWidget {
  const AppSearcherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'App Searcher',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFF6C453),
      ),
      home: const AppSearcherHome(),
    );
  }
}

class InstalledAppInfo {
  final String name;
  final String packageName;
  final Uint8List? iconBytes;

  InstalledAppInfo({
    required this.name,
    required this.packageName,
    this.iconBytes,
  });

  factory InstalledAppInfo.fromMap(Map<dynamic, dynamic> map) {
    final b64 = map['iconBase64'] as String?;
    return InstalledAppInfo(
      name: (map['name'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? '',
      iconBytes: (b64 != null && b64.isNotEmpty) ? base64Decode(b64) : null,
    );
  }
}

class OpenHistoryEntry {
  final String name;
  final String packageName;
  final DateTime openedAt;
  int openCount;

  OpenHistoryEntry({
    required this.name,
    required this.packageName,
    required this.openedAt,
    this.openCount = 1,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'packageName': packageName,
        'openedAt': openedAt.toIso8601String(),
        'openCount': openCount,
      };

  factory OpenHistoryEntry.fromJson(Map<String, dynamic> json) =>
      OpenHistoryEntry(
        name: json['name'] as String? ?? '',
        packageName: json['packageName'] as String? ?? '',
        openedAt: DateTime.tryParse(json['openedAt'] as String? ?? '') ??
            DateTime.now(),
        openCount: (json['openCount'] as int?) ?? 1,
      );
}

class AppSearcherHome extends StatefulWidget {
  const AppSearcherHome({super.key});

  @override
  State<AppSearcherHome> createState() => _AppSearcherHomeState();
}

class _AppSearcherHomeState extends State<AppSearcherHome> {
  static const _channel = MethodChannel('app_searcher/channel');
  static const _historyKey = 'app_open_history_v1';

  int _tabIndex = 0;
  bool _loading = true;
  String _query = '';
  List<InstalledAppInfo> _apps = [];
  List<OpenHistoryEntry> _history = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _loadHistory();
    await _loadInstalledApps();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      setState(() {
        _history = decoded
            .whereType()
            .map((e) => OpenHistoryEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      });
    }
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(_history.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _loadInstalledApps() async {
    setState(() => _loading = true);
    try {
      final res = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      final list = (res ?? [])
          .whereType()
          .map(InstalledAppInfo.fromMap)
          .toList();
      setState(() => _apps = list);
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('অ্যাপ লিস্ট আনতে সমস্যা: ${e.message}')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _launchAndRecord(String name, String packageName) async {
    final ok = await _channel.invokeMethod<bool>(
          'launchApp',
          {'packageName': packageName},
        ) ??
        false;

    if (!ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অ্যাপ ওপেন করা যায়নি')),
      );
      return;
    }

    setState(() {
      final idx = _history.indexWhere((h) => h.packageName == packageName);
      if (idx >= 0) {
        final existing = _history.removeAt(idx);
        existing.openedAt = DateTime.now();
        existing.openCount += 1;
        _history.insert(0, existing);
      } else {
        _history.insert(
          0,
          OpenHistoryEntry(
            name: name,
            packageName: packageName,
            openedAt: DateTime.now(),
          ),
        );
      }
    });
    await _saveHistory();
  }

  List<InstalledAppInfo> get _filteredApps {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _apps;
    return _apps
        .where((a) =>
            a.name.toLowerCase().contains(q) ||
            a.packageName.toLowerCase().contains(q))
        .toList();
  }

  String _formatTime(DateTime dt) {
    final d =
        '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour >= 12 ? 'PM' : 'AM';
    return '$d • $h:$m $ap';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabIndex == 0 ? 'App Search' : 'Open History'),
        actions: [
          if (_tabIndex == 0)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadInstalledApps,
            )
          else if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                setState(() => _history.clear());
                await _saveHistory();
              },
            ),
        ],
      ),
      body: _tabIndex == 0 ? _buildSearchTab() : _buildHistoryTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }

  Widget _buildSearchTab() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final items = _filteredApps;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search installed apps...',
              prefixIcon: const Icon(Icons.search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('কোনো অ্যাপ পাওয়া যায়নি'))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final app = items[i];
                    return ListTile(
                      leading: app.iconBytes != null
                          ? Image.memory(app.iconBytes!, width: 40, height: 40)
                          : const Icon(Icons.android, size: 40),
                      title: Text(app.name),
                      subtitle: Text(
                        app.packageName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _launchAndRecord(app.name, app.packageName),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab() {
    if (_history.isEmpty) {
      return const Center(child: Text('এখনো কোনো অ্যাপ ওপেন করা হয়নি'));
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _history.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final h = _history[i];
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.history)),
          title: Text(h.name),
          subtitle: Text('${_formatTime(h.openedAt)} • Opened ${h.openCount}x'),
          trailing: const Icon(Icons.open_in_new),
          onTap: () => _launchAndRecord(h.name, h.packageName),
        );
      },
    );
  }
}
