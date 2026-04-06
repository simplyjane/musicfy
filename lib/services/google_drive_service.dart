import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'google_auth_service.dart';

class GoogleDriveService {
  static const String _driveApiBase = 'https://www.googleapis.com/drive/v3';
  static const String _uploadApiBase =
      'https://www.googleapis.com/upload/drive/v3';
  static const String _appFolderName = 'Musicfy';

  final GoogleAuthService _auth = GoogleAuthService.instance;

  String? _appFolderId;

  Future<Map<String, String>> _headers() async {
    final headers = await _auth.getAuthHeaders();
    if (headers == null) throw Exception('Not signed in');
    return headers;
  }

  /// Get or create the root "Musicfy" folder in Drive
  Future<String> getAppFolderId() async {
    if (_appFolderId != null) return _appFolderId!;

    final headers = await _headers();

    // Search for existing folder
    final query =
        "name='$_appFolderName' and mimeType='application/vnd.google-apps.folder' and trashed=false";
    final searchUrl =
        '$_driveApiBase/files?q=${Uri.encodeComponent(query)}&fields=files(id,name)';
    final searchResp =
        await http.get(Uri.parse(searchUrl), headers: headers);

    if (searchResp.statusCode == 200) {
      final data = json.decode(searchResp.body);
      final files = data['files'] as List;
      if (files.isNotEmpty) {
        _appFolderId = files[0]['id'];
        return _appFolderId!;
      }
    }

    // Create the folder
    final createResp = await http.post(
      Uri.parse('$_driveApiBase/files'),
      headers: {
        ...headers,
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'name': _appFolderName,
        'mimeType': 'application/vnd.google-apps.folder',
      }),
    );

    if (createResp.statusCode == 200) {
      final data = json.decode(createResp.body);
      _appFolderId = data['id'];
      return _appFolderId!;
    }

    throw Exception('Failed to create app folder: ${createResp.statusCode}');
  }

  /// Create a subfolder inside the app folder
  Future<String> createFolder(String name, {String? parentId}) async {
    final headers = await _headers();
    final parent = parentId ?? await getAppFolderId();

    final resp = await http.post(
      Uri.parse('$_driveApiBase/files'),
      headers: {
        ...headers,
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'name': name,
        'mimeType': 'application/vnd.google-apps.folder',
        'parents': [parent],
      }),
    );

    if (resp.statusCode == 200) {
      return json.decode(resp.body)['id'];
    }
    throw Exception('Failed to create folder: ${resp.statusCode}');
  }

  /// Upload a file (image or JSON) to Drive
  Future<String> uploadFile({
    required String name,
    required Uint8List data,
    required String mimeType,
    required String parentId,
    String? existingFileId,
  }) async {
    final headers = await _headers();

    if (existingFileId != null) {
      // Update existing file
      final resp = await http.patch(
        Uri.parse(
            '$_uploadApiBase/files/$existingFileId?uploadType=media'),
        headers: {
          ...headers,
          'Content-Type': mimeType,
        },
        body: data,
      );
      if (resp.statusCode == 200) {
        return json.decode(resp.body)['id'];
      }
      throw Exception('Failed to update file: ${resp.statusCode}');
    }

    // Create new file with multipart upload
    final boundary = '===musicfy_boundary===';
    final metadata = json.encode({
      'name': name,
      'parents': [parentId],
    });

    final body = utf8.encode(
          '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n'
          '$metadata\r\n'
          '--$boundary\r\n'
          'Content-Type: $mimeType\r\n'
          'Content-Transfer-Encoding: base64\r\n\r\n',
        ) +
        utf8.encode(base64Encode(data)) +
        utf8.encode('\r\n--$boundary--');

    final resp = await http.post(
      Uri.parse(
          '$_uploadApiBase/files?uploadType=multipart'),
      headers: {
        ...headers,
        'Content-Type': 'multipart/related; boundary=$boundary',
      },
      body: body,
    );

    if (resp.statusCode == 200) {
      return json.decode(resp.body)['id'];
    }
    throw Exception('Failed to upload file: ${resp.statusCode}');
  }

  /// Download a file's content
  Future<Uint8List> downloadFile(String fileId) async {
    final headers = await _headers();
    final resp = await http.get(
      Uri.parse('$_driveApiBase/files/$fileId?alt=media'),
      headers: headers,
    );
    if (resp.statusCode == 200) {
      return resp.bodyBytes;
    }
    throw Exception('Failed to download file: ${resp.statusCode}');
  }

  /// List files in a folder
  Future<List<DriveFileInfo>> listFiles(String folderId) async {
    final headers = await _headers();
    final query = "'$folderId' in parents and trashed=false";
    final resp = await http.get(
      Uri.parse(
          '$_driveApiBase/files?q=${Uri.encodeComponent(query)}&fields=files(id,name,mimeType,modifiedTime)'),
      headers: headers,
    );

    if (resp.statusCode == 200) {
      final data = json.decode(resp.body);
      final files = (data['files'] as List)
          .map((f) => DriveFileInfo.fromJson(f))
          .toList();
      return files;
    }
    throw Exception('Failed to list files: ${resp.statusCode}');
  }

  /// Delete a file or folder
  Future<void> deleteFile(String fileId) async {
    final headers = await _headers();
    await http.delete(
      Uri.parse('$_driveApiBase/files/$fileId'),
      headers: headers,
    );
  }

  /// List all sheet folders in the app folder
  Future<List<DriveFileInfo>> listSheetFolders() async {
    final appFolderId = await getAppFolderId();
    return listFiles(appFolderId);
  }
}

class DriveFileInfo {
  final String id;
  final String name;
  final String mimeType;
  final DateTime? modifiedTime;

  DriveFileInfo({
    required this.id,
    required this.name,
    required this.mimeType,
    this.modifiedTime,
  });

  factory DriveFileInfo.fromJson(Map<String, dynamic> json) {
    return DriveFileInfo(
      id: json['id'],
      name: json['name'],
      mimeType: json['mimeType'] ?? '',
      modifiedTime: json['modifiedTime'] != null
          ? DateTime.tryParse(json['modifiedTime'])
          : null,
    );
  }

  bool get isFolder => mimeType == 'application/vnd.google-apps.folder';
}
