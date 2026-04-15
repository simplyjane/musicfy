import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class ImageStorageService {
  static const String _imageDir = 'SheetImages';

  Future<Directory> get _imagesDirectory async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, _imageDir));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> saveImage(Uint8List imageBytes, String fileName) async {
    final dir = await _imagesDirectory;
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(imageBytes);
    return fileName;
  }

  Future<File?> getImageFile(String fileName) async {
    final dir = await _imagesDirectory;
    final file = File(p.join(dir.path, fileName));
    if (await file.exists()) return file;
    return null;
  }

  Future<Uint8List?> loadImage(String fileName) async {
    final file = await getImageFile(fileName);
    if (file == null) return null;
    return await file.readAsBytes();
  }

  Future<void> deleteImage(String fileName) async {
    final dir = await _imagesDirectory;
    final file = File(p.join(dir.path, fileName));
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> deleteAllImagesForSheet(List<String> fileNames) async {
    for (final name in fileNames) {
      await deleteImage(name);
    }
  }

  Future<String> getFullPath(String fileName) async {
    final dir = await _imagesDirectory;
    return p.join(dir.path, fileName);
  }
}
