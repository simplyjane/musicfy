import 'dart:convert';
import 'dart:typed_data';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/music_sheet.dart';
import '../models/tag.dart';
import '../models/sheet_image.dart';
import 'google_auth_service.dart';
import 'google_drive_service.dart';
import 'image_storage_service.dart';

enum SyncState { idle, syncing, error }

class SyncEngine extends ChangeNotifier {
  static final SyncEngine instance = SyncEngine._();

  SyncEngine._();

  final _db = DatabaseHelper.instance;
  final _drive = GoogleDriveService();
  final _auth = GoogleAuthService.instance;
  final _imageStorage = ImageStorageService();
  final _uuid = const Uuid();

  SyncState _state = SyncState.idle;
  SyncState get state => _state;

  DateTime? _lastSyncTime;
  DateTime? get lastSyncTime => _lastSyncTime;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _pendingCount = 0;
  int get pendingCount => _pendingCount;

  Future<bool> _hasConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  Future<void> syncAll() async {
    if (!_auth.isSignedIn) return;
    if (_state == SyncState.syncing) return;
    if (!await _hasConnectivity()) return;

    _state = SyncState.syncing;
    _errorMessage = null;
    notifyListeners();

    try {
      await _uploadDirtySheets();
      _lastSyncTime = DateTime.now();
      _state = SyncState.idle;
      await _updatePendingCount();
    } catch (e) {
      _state = SyncState.error;
      _errorMessage = e.toString();
      debugPrint('Sync error: $e');
    }

    notifyListeners();
  }

  Future<void> _uploadDirtySheets() async {
    final sheets = await _db.getSheetsNeedingSync();
    for (final sheet in sheets) {
      await _uploadSheet(sheet);
    }
  }

  Future<void> _uploadSheet(MusicSheet sheet) async {
    String folderId;

    if (sheet.driveFileId != null) {
      folderId = sheet.driveFileId!;
    } else {
      // Create a new folder for this sheet
      folderId = await _drive.createFolder(sheet.id);
    }

    // Upload metadata JSON
    final metadataJson = json.encode(sheet.toJson());
    await _drive.uploadFile(
      name: 'sheet.json',
      data: Uint8List.fromList(utf8.encode(metadataJson)),
      mimeType: 'application/json',
      parentId: folderId,
    );

    // Upload images that haven't been synced
    for (final image in sheet.images) {
      if (image.driveFileId != null) continue;

      final imageBytes = await _imageStorage.loadImage(image.localFileName);
      if (imageBytes == null) continue;

      final driveId = await _drive.uploadFile(
        name: image.localFileName,
        data: imageBytes,
        mimeType: 'image/jpeg',
        parentId: folderId,
      );
      await _db.markImageSynced(image.id, driveId);
    }

    await _db.markSheetSynced(sheet.id, folderId);
  }

  /// Download all sheets from Drive (for new device restore)
  Future<void> downloadAllFromDrive() async {
    if (!_auth.isSignedIn) return;
    if (!await _hasConnectivity()) return;

    _state = SyncState.syncing;
    notifyListeners();

    try {
      final folders = await _drive.listSheetFolders();

      for (final folder in folders) {
        if (!folder.isFolder) continue;

        // Check if we already have this sheet locally
        final existingSheet = await _db.getSheet(folder.name);
        if (existingSheet != null) continue;

        // Download sheet.json
        final files = await _drive.listFiles(folder.id);
        final metadataFile = files.where((f) => f.name == 'sheet.json').firstOrNull;
        if (metadataFile == null) continue;

        final metadataBytes = await _drive.downloadFile(metadataFile.id);
        final metadataJson =
            json.decode(utf8.decode(metadataBytes)) as Map<String, dynamic>;

        // Create sheet from metadata
        final sheet = MusicSheet(
          id: metadataJson['id'] ?? folder.name,
          title: metadataJson['title'] ?? 'Untitled',
          videoUrl: metadataJson['videoUrl'],
          createdAt: DateTime.tryParse(metadataJson['createdAt'] ?? '') ??
              DateTime.now(),
          updatedAt: DateTime.tryParse(metadataJson['updatedAt'] ?? '') ??
              DateTime.now(),
          driveFileId: folder.id,
          needsSync: false,
        );
        await _db.insertSheet(sheet);

        // Restore tags
        if (metadataJson['tags'] != null) {
          for (final tagJson in metadataJson['tags']) {
            final tag = Tag.fromJson(tagJson);
            // Check if tag already exists
            final allTags = await _db.getAllTags();
            final existing = allTags.where((t) => t.name == tag.name).firstOrNull;
            final tagId = existing?.id ?? tag.id;
            if (existing == null) {
              await _db.insertTag(tag);
            }
            await _db.addTagToSheet(sheet.id, tagId);
          }
        }

        // Download images
        final imageFiles = files.where((f) =>
            f.name.endsWith('.jpg') || f.name.endsWith('.jpeg') || f.name.endsWith('.png'));
        int sortOrder = 0;
        for (final imgFile in imageFiles) {
          final imgBytes = await _drive.downloadFile(imgFile.id);
          final localName = imgFile.name;
          await _imageStorage.saveImage(imgBytes, localName);

          final image = SheetImage(
            id: _uuid.v4(),
            sheetId: sheet.id,
            localFileName: localName,
            sortOrder: sortOrder++,
            driveFileId: imgFile.id,
          );
          await _db.insertImage(image);
        }
      }

      _lastSyncTime = DateTime.now();
      _state = SyncState.idle;
    } catch (e) {
      _state = SyncState.error;
      _errorMessage = e.toString();
      debugPrint('Download from Drive error: $e');
    }

    notifyListeners();
  }

  Future<void> _updatePendingCount() async {
    final sheets = await _db.getSheetsNeedingSync();
    _pendingCount = sheets.length;
  }

  Future<int> getPendingCount() async {
    final sheets = await _db.getSheetsNeedingSync();
    _pendingCount = sheets.length;
    return _pendingCount;
  }
}
