import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/tag.dart';
import 'tag_chip.dart';

class TagEditor extends StatefulWidget {
  final String sheetId;
  final List<Tag> currentTags;
  final VoidCallback onTagsChanged;

  const TagEditor({
    super.key,
    required this.sheetId,
    required this.currentTags,
    required this.onTagsChanged,
  });

  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  final _db = DatabaseHelper.instance;
  final _newTagController = TextEditingController();
  final _uuid = const Uuid();

  List<Tag> _allTags = [];
  Set<String> _selectedIds = {};

  static const List<String> _presetColors = [
    '#4A90D9',
    '#E74C3C',
    '#27AE60',
    '#F39C12',
    '#9B59B6',
    '#1ABC9C',
    '#E67E22',
    '#2C3E50',
  ];

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.currentTags.map((t) => t.id).toSet();
    _loadTags();
  }

  @override
  void dispose() {
    _newTagController.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    final tags = await _db.getAllTags();
    if (mounted) setState(() => _allTags = tags);
  }

  Future<void> _toggleTag(Tag tag) async {
    if (_selectedIds.contains(tag.id)) {
      _selectedIds.remove(tag.id);
      await _db.removeTagFromSheet(widget.sheetId, tag.id);
    } else {
      _selectedIds.add(tag.id);
      await _db.addTagToSheet(widget.sheetId, tag.id);
    }
    setState(() {});
    widget.onTagsChanged();
  }

  Future<void> _createTag() async {
    final name = _newTagController.text.trim();
    if (name.isEmpty) return;

    final colorIndex = _allTags.length % _presetColors.length;
    final tag = Tag(
      id: _uuid.v4(),
      name: name,
      colorHex: _presetColors[colorIndex],
    );

    await _db.insertTag(tag);
    await _db.addTagToSheet(widget.sheetId, tag.id);
    _selectedIds.add(tag.id);
    _newTagController.clear();
    await _loadTags();
    widget.onTagsChanged();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.8,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Edit Tags',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              // New tag input
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newTagController,
                      decoration: InputDecoration(
                        hintText: 'New tag name',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      onSubmitted: (_) => _createTag(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    icon: const Icon(Icons.add),
                    onPressed: _createTag,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Tag list
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _allTags.length,
                  itemBuilder: (context, index) {
                    final tag = _allTags[index];
                    final selected = _selectedIds.contains(tag.id);
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: tag.color,
                        radius: 12,
                      ),
                      title: Text(tag.name),
                      trailing: selected
                          ? const Icon(Icons.check_circle,
                              color: Colors.green)
                          : const Icon(Icons.circle_outlined,
                              color: Colors.grey),
                      onTap: () => _toggleTag(tag),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
