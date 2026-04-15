import 'tag.dart';
import 'sheet_image.dart';

class MusicSheet {
  final String id;
  String title;
  String? videoUrl;
  final DateTime createdAt;
  DateTime updatedAt;
  String? driveFileId;
  bool needsSync;
  List<Tag> tags;
  List<SheetImage> images;

  MusicSheet({
    required this.id,
    required this.title,
    this.videoUrl,
    required this.createdAt,
    required this.updatedAt,
    this.driveFileId,
    this.needsSync = true,
    List<Tag>? tags,
    List<SheetImage>? images,
  })  : tags = tags ?? [],
        images = images ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'video_url': videoUrl,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'drive_file_id': driveFileId,
      'needs_sync': needsSync ? 1 : 0,
    };
  }

  factory MusicSheet.fromMap(Map<String, dynamic> map) {
    return MusicSheet(
      id: map['id'] as String,
      title: map['title'] as String,
      videoUrl: map['video_url'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      driveFileId: map['drive_file_id'] as String?,
      needsSync: (map['needs_sync'] as int) == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'videoUrl': videoUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'tags': tags.map((t) => t.toJson()).toList(),
      'images': images.map((i) => i.toJson()).toList(),
    };
  }
}
