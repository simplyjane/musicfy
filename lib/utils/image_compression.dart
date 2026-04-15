import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';

class ImageCompression {
  static const int maxDimension = 2048;
  static const int jpegQuality = 85;

  static Future<Uint8List> compressImage(Uint8List imageBytes) async {
    final codec = await ui.instantiateImageCodec(imageBytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;

    final width = image.width;
    final height = image.height;

    if (width <= maxDimension && height <= maxDimension) {
      // Already small enough, just re-encode as JPEG
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) return imageBytes;
      return byteData.buffer.asUint8List();
    }

    // Calculate new dimensions maintaining aspect ratio
    double scale;
    if (width > height) {
      scale = maxDimension / width;
    } else {
      scale = maxDimension / height;
    }

    final newWidth = (width * scale).round();
    final newHeight = (height * scale).round();

    // Use a PictureRecorder to resize
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Rect.fromLTWH(0, 0, newWidth.toDouble(), newHeight.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final picture = recorder.endRecording();
    final resizedImage = await picture.toImage(newWidth, newHeight);
    image.dispose();

    final byteData =
        await resizedImage.toByteData(format: ui.ImageByteFormat.png);
    resizedImage.dispose();

    if (byteData == null) return imageBytes;
    return byteData.buffer.asUint8List();
  }
}
