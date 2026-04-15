import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/tag.dart';

class TagManagementScreen extends StatefulWidget {
  const TagManagementScreen({super.key});

  @override
  State<TagManagementScreen> createState() => _TagManagementScreenState();
}

class _TagManagementScreenState extends State<TagManagementScreen> {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();
  List<Tag> _tags = [];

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
    _loadTags();
  }

  Future<void> _loadTags() async {
    final tags = await _db.getAllTags();
    if (mounted) setState(() => _tags = tags);
  }

  Future<void> _addTag() async {
    final result = await _showTagDialog();
    if (result != null) {
      final colorIndex = _tags.length % _presetColors.length;
      final tag = Tag(
        id: _uuid.v4(),
        name: result,
        colorHex: _presetColors[colorIndex],
      );
      await _db.insertTag(tag);
      _loadTags();
    }
  }

  Future<void> _renameTag(Tag tag) async {
    final result = await _showTagDialog(initialName: tag.name);
    if (result != null) {
      tag.name = result;
      await _db.updateTag(tag);
      _loadTags();
    }
  }

  Future<void> _changeColor(Tag tag) async {
    final color = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick Color'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _presetColors.map((hex) {
            final c = Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));
            return GestureDetector(
              onTap: () => Navigator.pop(context, hex),
              child: CircleAvatar(
                backgroundColor: c,
                radius: 20,
                child: hex == tag.colorHex
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : null,
              ),
            );
          }).toList(),
        ),
      ),
    );
    if (color != null) {
      tag.colorHex = color;
      await _db.updateTag(tag);
      _loadTags();
    }
  }

  Future<void> _deleteTag(Tag tag) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Tag'),
        content: Text(
            'Delete tag "${tag.name}"? It will be removed from all sheets.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _db.deleteTag(tag.id);
      _loadTags();
    }
  }

  Future<String?> _showTagDialog({String? initialName}) async {
    final controller = TextEditingController(text: initialName ?? '');
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(initialName != null ? 'Rename Tag' : 'New Tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Tag name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.pop(context, value.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) Navigator.pop(context, name);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Tags'),
      ),
      body: _tags.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.label_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('No tags yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey[600])),
                  const SizedBox(height: 8),
                  Text('Tap + to create your first tag',
                      style: TextStyle(color: Colors.grey[500])),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _tags.length,
              itemBuilder: (context, index) {
                final tag = _tags[index];
                return Dismissible(
                  key: Key(tag.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  confirmDismiss: (_) async {
                    await _deleteTag(tag);
                    return false; // We handle deletion ourselves
                  },
                  child: ListTile(
                    leading: GestureDetector(
                      onTap: () => _changeColor(tag),
                      child: CircleAvatar(
                        backgroundColor: tag.color,
                        radius: 16,
                      ),
                    ),
                    title: Text(tag.name),
                    onTap: () => _renameTag(tag),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteTag(tag),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTag,
        child: const Icon(Icons.add),
      ),
    );
  }
}
