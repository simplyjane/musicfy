class SheetImage {
  final String id;
  final String sheetId;
  final String localFileName;
  int sortOrder;
  String? driveFileId;

  SheetImage({
    required this.id,
    required this.sheetId,
    required this.localFileName,
    required this.sortOrder,
    this.driveFileId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sheet_id': sheetId,
      'local_file_name': localFileName,
      'sort_order': sortOrder,
      'drive_file_id': driveFileId,
    };
  }

  factory SheetImage.fromMap(Map<String, dynamic> map) {
    return SheetImage(
      id: map['id'] as String,
      sheetId: map['sheet_id'] as String,
      localFileName: map['local_file_name'] as String,
      sortOrder: map['sort_order'] as int,
      driveFileId: map['drive_file_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sheetId': sheetId,
      'localFileName': localFileName,
      'sortOrder': sortOrder,
    };
  }

  factory SheetImage.fromJson(Map<String, dynamic> json) {
    return SheetImage(
      id: json['id'] as String,
      sheetId: json['sheetId'] as String,
      localFileName: json['localFileName'] as String,
      sortOrder: json['sortOrder'] as int,
    );
  }
}
