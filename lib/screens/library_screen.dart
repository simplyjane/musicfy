import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/music_sheet.dart';
import '../models/tag.dart';
import '../widgets/library_card.dart';
import '../widgets/tag_chip.dart';
import 'capture_screen.dart';
import 'sheet_detail_screen.dart';
import 'tag_management_screen.dart';
import 'settings_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();

  List<MusicSheet> _sheets = [];
  List<Tag> _allTags = [];
  Set<String> _selectedTagIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final tags = await _db.getAllTags();
    List<MusicSheet> sheets;

    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      sheets = await _db.searchSheets(query);
    } else if (_selectedTagIds.isNotEmpty) {
      // Filter by selected tags (intersection)
      final tagSheets = <String, MusicSheet>{};
      for (final tagId in _selectedTagIds) {
        final result = await _db.getSheetsByTag(tagId);
        for (final s in result) {
          tagSheets[s.id] = s;
        }
      }
      sheets = tagSheets.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } else {
      sheets = await _db.getAllSheets();
    }

    if (mounted) {
      setState(() {
        _allTags = tags;
        _sheets = sheets;
        _isLoading = false;
      });
    }
  }

  Future<void> _openCapture() async {
    final result = await Navigator.of(context).push<MusicSheet>(
      MaterialPageRoute(builder: (_) => const CaptureScreen()),
    );
    if (result != null) {
      // Navigate to detail screen for the new sheet
      if (mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SheetDetailScreen(sheetId: result.id),
          ),
        );
      }
      _loadData();
    }
  }

  Future<void> _openSheet(MusicSheet sheet) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SheetDetailScreen(sheetId: sheet.id),
      ),
    );
    _loadData();
  }

  void _toggleTag(String tagId) {
    setState(() {
      if (_selectedTagIds.contains(tagId)) {
        _selectedTagIds.remove(tagId);
      } else {
        _selectedTagIds.add(tagId);
      }
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Musicfy'),
        actions: [
          IconButton(
            icon: const Icon(Icons.label),
            tooltip: 'Manage Tags',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const TagManagementScreen()),
              );
              _loadData();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search music sheets...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadData();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (_) => _loadData(),
            ),
          ),

          // Tag filter chips
          if (_allTags.isNotEmpty)
            SizedBox(
              height: 50,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                scrollDirection: Axis.horizontal,
                itemCount: _allTags.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final tag = _allTags[index];
                  return TagChipWidget(
                    tag: tag,
                    selected: _selectedTagIds.contains(tag.id),
                    onTap: () => _toggleTag(tag.id),
                  );
                },
              ),
            ),

          // Sheet grid
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _sheets.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.music_note,
                                size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              _searchController.text.isNotEmpty ||
                                      _selectedTagIds.isNotEmpty
                                  ? 'No sheets found'
                                  : 'No music sheets yet',
                              style: TextStyle(
                                  fontSize: 18, color: Colors.grey[600]),
                            ),
                            const SizedBox(height: 8),
                            if (_searchController.text.isEmpty &&
                                _selectedTagIds.isEmpty)
                              Text(
                                'Tap + to scan or capture your first sheet',
                                style: TextStyle(color: Colors.grey[500]),
                              ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.65,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: _sheets.length,
                          itemBuilder: (context, index) {
                            final sheet = _sheets[index];
                            return LibraryCard(
                              sheet: sheet,
                              onTap: () => _openSheet(sheet),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCapture,
        child: const Icon(Icons.add),
      ),
    );
  }
}
