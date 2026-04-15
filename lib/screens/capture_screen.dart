import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/music_sheet.dart';
import '../models/sheet_image.dart';
import '../services/image_storage_service.dart';
import '../utils/image_compression.dart';

class CaptureScreen extends StatefulWidget {
  final MusicSheet? existingSheet;

  const CaptureScreen({super.key, this.existingSheet});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final _imageStorage = ImageStorageService();
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();
  bool _isProcessing = false;

  Future<void> _scanDocument() async {
    try {
      final images = await CunningDocumentScanner.getPictures(
        noOfPages: 0, // unlimited
        isGalleryImportAllowed: true,
      );
      if (images != null && images.isNotEmpty) {
        await _processImages(
          images.map((path) => File(path)).toList(),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scanner error: $e')),
        );
      }
    }
  }

  Future<void> _takePhoto() async {
    final picker = ImagePicker();
    final photo = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
    );
    if (photo != null) {
      await _processImages([File(photo.path)]);
    }
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final photos = await picker.pickMultiImage(imageQuality: 90);
    if (photos.isNotEmpty) {
      await _processImages(photos.map((x) => File(x.path)).toList());
    }
  }

  Future<void> _processImages(List<File> files) async {
    setState(() => _isProcessing = true);

    try {
      final sheet = widget.existingSheet ??
          MusicSheet(
            id: _uuid.v4(),
            title: 'Untitled Sheet',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

      if (widget.existingSheet == null) {
        await _db.insertSheet(sheet);
      }

      int sortOrder = sheet.images.length;

      for (final file in files) {
        final bytes = await file.readAsBytes();
        final compressed = await ImageCompression.compressImage(bytes);
        final fileName = '${_uuid.v4()}.jpg';
        await _imageStorage.saveImage(compressed, fileName);

        final image = SheetImage(
          id: _uuid.v4(),
          sheetId: sheet.id,
          localFileName: fileName,
          sortOrder: sortOrder++,
        );
        await _db.insertImage(image);
        sheet.images.add(image);
      }

      if (mounted) {
        Navigator.of(context).pop(sheet);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error processing images: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingSheet != null
            ? 'Add More Pages'
            : 'New Music Sheet'),
      ),
      body: _isProcessing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Processing images...'),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  Text(
                    'How would you like to capture\nyour music sheet?',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  _CaptureOption(
                    icon: Icons.document_scanner,
                    title: 'Scan Document',
                    subtitle:
                        'Auto-detect edges and correct perspective',
                    onTap: _scanDocument,
                  ),
                  const SizedBox(height: 16),
                  _CaptureOption(
                    icon: Icons.camera_alt,
                    title: 'Take Photo',
                    subtitle: 'Capture with your camera',
                    onTap: _takePhoto,
                  ),
                  const SizedBox(height: 16),
                  _CaptureOption(
                    icon: Icons.photo_library,
                    title: 'Photo Library',
                    subtitle: 'Import from your photos',
                    onTap: _pickFromGallery,
                  ),
                ],
              ),
            ),
    );
  }
}

class _CaptureOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CaptureOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Icon(icon, size: 36, color: Theme.of(context).primaryColor),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
