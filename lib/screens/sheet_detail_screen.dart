import 'dart:io';
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/music_sheet.dart';
import '../services/image_storage_service.dart';
import '../services/pdf_export_service.dart';
import '../widgets/tag_chip.dart';
import '../widgets/tag_editor.dart';
import '../widgets/video_link_section.dart';
import 'capture_screen.dart';
import 'image_viewer_screen.dart';

class SheetDetailScreen extends StatefulWidget {
  final String sheetId;

  const SheetDetailScreen({super.key, required this.sheetId});

  @override
  State<SheetDetailScreen> createState() => _SheetDetailScreenState();
}

class _SheetDetailScreenState extends State<SheetDetailScreen> {
  final _db = DatabaseHelper.instance;
  final _imageStorage = ImageStorageService();
  final _pdfExport = PdfExportService();
  final _titleController = TextEditingController();
  final _titleFocusNode = FocusNode();

  MusicSheet? _sheet;
  int _currentPage = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSheet();
    _titleFocusNode.addListener(_onTitleFocusChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadSheet() async {
    final sheet = await _db.getSheet(widget.sheetId);
    if (mounted && sheet != null) {
      setState(() {
        _sheet = sheet;
        _titleController.text = sheet.title;
        _isLoading = false;
      });
    }
  }

  void _onTitleFocusChanged() {
    if (!_titleFocusNode.hasFocus && _sheet != null) {
      final newTitle = _titleController.text.trim();
      if (newTitle.isNotEmpty && newTitle != _sheet!.title) {
        _sheet!.title = newTitle;
        _db.updateSheet(_sheet!);
      }
    }
  }

  Future<void> _addMorePages() async {
    final result = await Navigator.of(context).push<MusicSheet>(
      MaterialPageRoute(
        builder: (_) => CaptureScreen(existingSheet: _sheet),
      ),
    );
    if (result != null) _loadSheet();
  }

  Future<void> _editTags() async {
    if (_sheet == null) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => TagEditor(
        sheetId: _sheet!.id,
        currentTags: _sheet!.tags,
        onTagsChanged: () => _loadSheet(),
      ),
    );
  }

  Future<void> _exportPdf() async {
    if (_sheet == null) return;
    await _pdfExport.exportAndShare(_sheet!);
  }

  Future<void> _deleteSheet() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Sheet'),
        content: const Text(
            'Are you sure you want to delete this music sheet? This cannot be undone.'),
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

    if (confirmed == true && _sheet != null) {
      // Delete images from disk
      final fileNames = _sheet!.images.map((i) => i.localFileName).toList();
      await _imageStorage.deleteAllImagesForSheet(fileNames);
      await _db.deleteSheet(_sheet!.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _deleteImage(int index) async {
    if (_sheet == null) return;
    final image = _sheet!.images[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Page'),
        content: Text('Delete page ${index + 1}?'),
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
      await _imageStorage.deleteImage(image.localFileName);
      await _db.deleteImage(image.id);
      _loadSheet();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final sheet = _sheet!;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export PDF',
            onPressed: sheet.images.isNotEmpty ? _exportPdf : null,
          ),
          IconButton(
            icon: const Icon(Icons.add_a_photo),
            tooltip: 'Add Pages',
            onPressed: _addMorePages,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') _deleteSheet();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete Sheet',
                    style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _titleController,
                focusNode: _titleFocusNode,
                style: Theme.of(context).textTheme.headlineSmall,
                decoration: const InputDecoration(
                  hintText: 'Sheet title',
                  border: InputBorder.none,
                ),
              ),
            ),

            // Image pager
            if (sheet.images.isNotEmpty) ...[
              SizedBox(
                height: 400,
                child: PageView.builder(
                  itemCount: sheet.images.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ImageViewerScreen(
                            images: sheet.images,
                            initialIndex: index,
                          ),
                        ));
                      },
                      onLongPress: () => _deleteImage(index),
                      child: _PageImage(
                        fileName: sheet.images[index].localFileName,
                      ),
                    );
                  },
                ),
              ),
              // Page indicator
              if (sheet.images.length > 1)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Page ${_currentPage + 1} of ${sheet.images.length}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ),
                ),
            ] else
              Container(
                height: 200,
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 8),
                      Text('No images yet',
                          style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                ),
              ),

            const Divider(),

            // Tags
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Text('Tags',
                      style: Theme.of(context).textTheme.titleSmall),
                  const Spacer(),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Edit'),
                    onPressed: _editTags,
                  ),
                ],
              ),
            ),
            if (sheet.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: sheet.tags
                      .map((tag) => TagChipWidget(tag: tag))
                      .toList(),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('No tags',
                    style: TextStyle(color: Colors.grey[500])),
              ),

            const Divider(),

            // Video link
            VideoLinkSection(
              videoUrl: sheet.videoUrl,
              onVideoUrlChanged: (url) {
                sheet.videoUrl = url;
                _db.updateSheet(sheet);
                setState(() {});
              },
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _PageImage extends StatefulWidget {
  final String fileName;

  const _PageImage({required this.fileName});

  @override
  State<_PageImage> createState() => _PageImageState();
}

class _PageImageState extends State<_PageImage> {
  final _imageStorage = ImageStorageService();
  File? _file;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final file = await _imageStorage.getImageFile(widget.fileName);
    if (mounted) setState(() => _file = file);
  }

  @override
  Widget build(BuildContext context) {
    if (_file == null) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(_file!, fit: BoxFit.contain),
      ),
    );
  }
}
