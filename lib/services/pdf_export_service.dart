import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/music_sheet.dart';
import 'image_storage_service.dart';

class PdfExportService {
  final ImageStorageService _imageStorage = ImageStorageService();

  Future<File?> exportToPdf(MusicSheet sheet) async {
    if (sheet.images.isEmpty) return null;

    final pdf = pw.Document();

    for (final image in sheet.images) {
      final imageBytes = await _imageStorage.loadImage(image.localFileName);
      if (imageBytes == null) continue;

      final pdfImage = pw.MemoryImage(imageBytes);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(0),
          build: (context) {
            return pw.Center(
              child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
            );
          },
        ),
      );
    }

    final tempDir = await getTemporaryDirectory();
    final sanitizedTitle =
        sheet.title.replaceAll(RegExp(r'[^\w\s-]'), '').trim();
    final fileName =
        sanitizedTitle.isEmpty ? 'music_sheet' : sanitizedTitle;
    final file = File('${tempDir.path}/$fileName.pdf');
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  Future<void> exportAndShare(MusicSheet sheet) async {
    final file = await exportToPdf(sheet);
    if (file == null) return;

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: sheet.title,
    );
  }
}
