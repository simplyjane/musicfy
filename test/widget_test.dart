import 'package:flutter_test/flutter_test.dart';
import 'package:musicfy/models/music_sheet.dart';
import 'package:musicfy/models/tag.dart';
import 'package:musicfy/models/sheet_image.dart';

void main() {
  group('MusicSheet', () {
    test('creates with defaults', () {
      final sheet = MusicSheet(
        id: 'test-id',
        title: 'Test Sheet',
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );

      expect(sheet.title, 'Test Sheet');
      expect(sheet.needsSync, true);
      expect(sheet.tags, isEmpty);
      expect(sheet.images, isEmpty);
      expect(sheet.videoUrl, isNull);
    });

    test('serializes to map', () {
      final sheet = MusicSheet(
        id: 'test-id',
        title: 'Test Sheet',
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );
      final map = sheet.toMap();

      expect(map['id'], 'test-id');
      expect(map['title'], 'Test Sheet');
      expect(map['needs_sync'], 1);
    });

    test('deserializes from map', () {
      final map = {
        'id': 'test-id',
        'title': 'Test Sheet',
        'video_url': null,
        'created_at': '2024-01-01T00:00:00.000',
        'updated_at': '2024-01-01T00:00:00.000',
        'drive_file_id': null,
        'needs_sync': 0,
      };
      final sheet = MusicSheet.fromMap(map);

      expect(sheet.id, 'test-id');
      expect(sheet.title, 'Test Sheet');
      expect(sheet.needsSync, false);
    });
  });

  group('Tag', () {
    test('creates with default color', () {
      final tag = Tag(id: 'tag-1', name: 'Classical');
      expect(tag.name, 'Classical');
      expect(tag.colorHex, '#4A90D9');
    });

    test('serializes to/from map', () {
      final tag = Tag(id: 'tag-1', name: 'Jazz', colorHex: '#E74C3C');
      final map = tag.toMap();
      final restored = Tag.fromMap(map);

      expect(restored.id, 'tag-1');
      expect(restored.name, 'Jazz');
      expect(restored.colorHex, '#E74C3C');
    });
  });

  group('SheetImage', () {
    test('serializes to/from map', () {
      final image = SheetImage(
        id: 'img-1',
        sheetId: 'sheet-1',
        localFileName: 'test.jpg',
        sortOrder: 0,
      );
      final map = image.toMap();
      final restored = SheetImage.fromMap(map);

      expect(restored.id, 'img-1');
      expect(restored.sheetId, 'sheet-1');
      expect(restored.localFileName, 'test.jpg');
      expect(restored.sortOrder, 0);
    });
  });
}
