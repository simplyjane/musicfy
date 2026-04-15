import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/music_sheet.dart';
import '../services/image_storage_service.dart';
import '../widgets/tag_chip.dart';

class LibraryCard extends StatelessWidget {
  final MusicSheet sheet;
  final VoidCallback onTap;

  const LibraryCard({
    super.key,
    required this.sheet,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            AspectRatio(
              aspectRatio: 4 / 3,
              child: sheet.images.isNotEmpty
                  ? _ThumbnailImage(
                      fileName: sheet.images.first.localFileName)
                  : Container(
                      color: Colors.grey[200],
                      child: const Icon(Icons.music_note,
                          size: 48, color: Colors.grey),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sheet.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat.yMMMd().format(sheet.updatedAt),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                  if (sheet.images.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${sheet.images.length} page${sheet.images.length == 1 ? '' : 's'}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 11,
                      ),
                    ),
                  ],
                  if (sheet.tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: sheet.tags
                          .take(3)
                          .map((tag) => TagChipWidget(tag: tag))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThumbnailImage extends StatefulWidget {
  final String fileName;

  const _ThumbnailImage({required this.fileName});

  @override
  State<_ThumbnailImage> createState() => _ThumbnailImageState();
}

class _ThumbnailImageState extends State<_ThumbnailImage> {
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
      return Container(
        color: Colors.grey[200],
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return Image.file(_file!, fit: BoxFit.cover);
  }
}
