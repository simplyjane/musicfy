import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/music_sheet.dart';
import '../models/tag.dart';
import '../models/sheet_image.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('musicfy.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE music_sheets (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        video_url TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        drive_file_id TEXT,
        needs_sync INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_hex TEXT NOT NULL DEFAULT '#4A90D9'
      )
    ''');

    await db.execute('''
      CREATE TABLE sheet_tags (
        sheet_id TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        PRIMARY KEY (sheet_id, tag_id),
        FOREIGN KEY (sheet_id) REFERENCES music_sheets(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE sheet_images (
        id TEXT PRIMARY KEY,
        sheet_id TEXT NOT NULL,
        local_file_name TEXT NOT NULL,
        sort_order INTEGER NOT NULL,
        drive_file_id TEXT,
        FOREIGN KEY (sheet_id) REFERENCES music_sheets(id) ON DELETE CASCADE
      )
    ''');
  }

  // --- MusicSheet CRUD ---

  Future<void> insertSheet(MusicSheet sheet) async {
    final db = await database;
    await db.insert('music_sheets', sheet.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateSheet(MusicSheet sheet) async {
    final db = await database;
    sheet.updatedAt = DateTime.now();
    sheet.needsSync = true;
    await db.update('music_sheets', sheet.toMap(),
        where: 'id = ?', whereArgs: [sheet.id]);
  }

  Future<void> deleteSheet(String id) async {
    final db = await database;
    await db.delete('sheet_tags', where: 'sheet_id = ?', whereArgs: [id]);
    await db.delete('sheet_images', where: 'sheet_id = ?', whereArgs: [id]);
    await db.delete('music_sheets', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<MusicSheet>> getAllSheets() async {
    final db = await database;
    final maps = await db.query('music_sheets', orderBy: 'updated_at DESC');
    final sheets = maps.map((m) => MusicSheet.fromMap(m)).toList();
    for (final sheet in sheets) {
      sheet.tags = await getTagsForSheet(sheet.id);
      sheet.images = await getImagesForSheet(sheet.id);
    }
    return sheets;
  }

  Future<MusicSheet?> getSheet(String id) async {
    final db = await database;
    final maps =
        await db.query('music_sheets', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    final sheet = MusicSheet.fromMap(maps.first);
    sheet.tags = await getTagsForSheet(sheet.id);
    sheet.images = await getImagesForSheet(sheet.id);
    return sheet;
  }

  Future<List<MusicSheet>> searchSheets(String query) async {
    final db = await database;
    final maps = await db.query('music_sheets',
        where: 'title LIKE ?',
        whereArgs: ['%$query%'],
        orderBy: 'updated_at DESC');
    final sheets = maps.map((m) => MusicSheet.fromMap(m)).toList();
    for (final sheet in sheets) {
      sheet.tags = await getTagsForSheet(sheet.id);
      sheet.images = await getImagesForSheet(sheet.id);
    }
    return sheets;
  }

  Future<List<MusicSheet>> getSheetsByTag(String tagId) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT ms.* FROM music_sheets ms
      INNER JOIN sheet_tags st ON ms.id = st.sheet_id
      WHERE st.tag_id = ?
      ORDER BY ms.updated_at DESC
    ''', [tagId]);
    final sheets = maps.map((m) => MusicSheet.fromMap(m)).toList();
    for (final sheet in sheets) {
      sheet.tags = await getTagsForSheet(sheet.id);
      sheet.images = await getImagesForSheet(sheet.id);
    }
    return sheets;
  }

  Future<List<MusicSheet>> getSheetsNeedingSync() async {
    final db = await database;
    final maps = await db.query('music_sheets',
        where: 'needs_sync = ?', whereArgs: [1]);
    final sheets = maps.map((m) => MusicSheet.fromMap(m)).toList();
    for (final sheet in sheets) {
      sheet.tags = await getTagsForSheet(sheet.id);
      sheet.images = await getImagesForSheet(sheet.id);
    }
    return sheets;
  }

  Future<void> markSheetSynced(String id, String driveFileId) async {
    final db = await database;
    await db.update(
        'music_sheets', {'needs_sync': 0, 'drive_file_id': driveFileId},
        where: 'id = ?', whereArgs: [id]);
  }

  // --- Tag CRUD ---

  Future<void> insertTag(Tag tag) async {
    final db = await database;
    await db.insert('tags', tag.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateTag(Tag tag) async {
    final db = await database;
    await db
        .update('tags', tag.toMap(), where: 'id = ?', whereArgs: [tag.id]);
  }

  Future<void> deleteTag(String id) async {
    final db = await database;
    await db.delete('sheet_tags', where: 'tag_id = ?', whereArgs: [id]);
    await db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Tag>> getAllTags() async {
    final db = await database;
    final maps = await db.query('tags', orderBy: 'name ASC');
    return maps.map((m) => Tag.fromMap(m)).toList();
  }

  Future<List<Tag>> getTagsForSheet(String sheetId) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT t.* FROM tags t
      INNER JOIN sheet_tags st ON t.id = st.tag_id
      WHERE st.sheet_id = ?
      ORDER BY t.name ASC
    ''', [sheetId]);
    return maps.map((m) => Tag.fromMap(m)).toList();
  }

  Future<void> addTagToSheet(String sheetId, String tagId) async {
    final db = await database;
    await db.insert('sheet_tags', {'sheet_id': sheetId, 'tag_id': tagId},
        conflictAlgorithm: ConflictAlgorithm.ignore);
    await _markSheetDirty(sheetId);
  }

  Future<void> removeTagFromSheet(String sheetId, String tagId) async {
    final db = await database;
    await db.delete('sheet_tags',
        where: 'sheet_id = ? AND tag_id = ?', whereArgs: [sheetId, tagId]);
    await _markSheetDirty(sheetId);
  }

  Future<void> setTagsForSheet(String sheetId, List<String> tagIds) async {
    final db = await database;
    await db.delete('sheet_tags', where: 'sheet_id = ?', whereArgs: [sheetId]);
    for (final tagId in tagIds) {
      await db.insert('sheet_tags', {'sheet_id': sheetId, 'tag_id': tagId});
    }
    await _markSheetDirty(sheetId);
  }

  // --- SheetImage CRUD ---

  Future<void> insertImage(SheetImage image) async {
    final db = await database;
    await db.insert('sheet_images', image.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    await _markSheetDirty(image.sheetId);
  }

  Future<void> deleteImage(String id) async {
    final db = await database;
    final maps = await db.query('sheet_images', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) {
      final sheetId = maps.first['sheet_id'] as String;
      await db.delete('sheet_images', where: 'id = ?', whereArgs: [id]);
      await _markSheetDirty(sheetId);
    }
  }

  Future<List<SheetImage>> getImagesForSheet(String sheetId) async {
    final db = await database;
    final maps = await db.query('sheet_images',
        where: 'sheet_id = ?',
        whereArgs: [sheetId],
        orderBy: 'sort_order ASC');
    return maps.map((m) => SheetImage.fromMap(m)).toList();
  }

  Future<void> updateImageOrder(String imageId, int newOrder) async {
    final db = await database;
    await db.update('sheet_images', {'sort_order': newOrder},
        where: 'id = ?', whereArgs: [imageId]);
  }

  Future<void> markImageSynced(String id, String driveFileId) async {
    final db = await database;
    await db.update('sheet_images', {'drive_file_id': driveFileId},
        where: 'id = ?', whereArgs: [id]);
  }

  // --- Helpers ---

  Future<void> _markSheetDirty(String sheetId) async {
    final db = await database;
    await db.update(
      'music_sheets',
      {'needs_sync': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [sheetId],
    );
  }
}
