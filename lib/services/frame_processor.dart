import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

class FrameProcessor {
  /// Processes a [CameraImage] by converting it to RGB, rotating it, and resizing it to 224x224.
  /// Returns the processed image as a [Uint8List] containing raw RGB bytes.
  Future<Uint8List> processFrame(CameraImage image) async {
    // 1. Convert YUV420 to RGB
    // This is done manually to avoid external dependencies for now.
    Uint8List rgbBytes = _convertYUV420ToRGB(image);

    // 2. Rotate and Resize
    // Since we want exactly 224x224, we will handle rotation and resizing in one pass 
    // for better performance without extra libraries.
    // For simplicity in this milestone, we'll implement a basic bilinear interpolation resize
    // and handle 90-degree rotation (typical for Android portrait).
    Uint8List finalBytes = _rotateAndResize(rgbBytes, image.width, image.height, 224, 224);

    debugPrint('Processed frame: 224x224');

    return finalBytes;
  }

  /// Converts a [CameraImage] in YUV420 format to raw RGB bytes.
  Uint8List _convertYUV420ToRGB(CameraImage image) {
    final int width = image.width;
    final int height = image.height;
    final out = Uint8List(width * height * 3);

    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final yBuffer = yPlane.bytes;
    final uBuffer = uPlane.bytes;
    final vBuffer = vPlane.bytes;

    final int yRowStride = yPlane.bytesPerRow;
    final int uvRowStride = uPlane.bytesPerRow;
    final int uvPixelStride = uPlane.bytesPerPixel ?? 1;

    int outIndex = 0;

    for (int h = 0; h < height; h++) {
      for (int w = 0; w < width; w++) {
        final int yIndex = h * yRowStride + w;
        final int y = yBuffer[yIndex] & 0xFF;

        final int uvIndex = (h ~/ 2) * uvRowStride + (w ~/ 2) * uvPixelStride;
        final int u = (uBuffer[uvIndex] & 0xFF) - 128;
        final int v = (vBuffer[uvIndex] & 0xFF) - 128;

        // YUV to RGB conversion formula
        int r = (y + (1.370705 * v)).round();
        int g = (y - (0.337633 * u) - (0.698001 * v)).round();
        int b = (y + (1.732446 * u)).round();

        out[outIndex++] = r.clamp(0, 255);
        out[outIndex++] = g.clamp(0, 255);
        out[outIndex++] = b.clamp(0, 255);
      }
    }

    return out;
  }

  /// Rotates the RGB image 90 degrees clockwise (portrait correction) and resizes it to target dimensions.
  Uint8List _rotateAndResize(Uint8List src, int srcW, int srcH, int targetW, int targetH) {
    final out = Uint8List(targetW * targetH * 3);
    
    // We assume source is landscape (from camera sensor) and we want portrait 224x224.
    // Mapping target(tx, ty) back to source(sx, sy)
    for (int ty = 0; ty < targetH; ty++) {
      for (int tx = 0; tx < targetW; tx++) {
        // Nearest neighbor scaling for now to keep code simple and fast
        // In a real scenario, bilinear interpolation would be smoother.
        
        // Map target coord to 0..1 range
        double fx = tx / targetW;
        double fy = ty / targetH;

        // Rotate 90 degrees: (x, y) -> (y, 1-x) or similar depending on sensor orientation
        // For most Android devices in portrait:
        int sx = (fy * srcW).toInt().clamp(0, srcW - 1);
        int sy = ((1.0 - fx) * srcH).toInt().clamp(0, srcH - 1);

        int srcIndex = (sy * srcW + sx) * 3;
        int outIndex = (ty * targetW + tx) * 3;

        out[outIndex] = src[srcIndex];
        out[outIndex + 1] = src[srcIndex + 1];
        out[outIndex + 2] = src[srcIndex + 2];
      }
    }

    return out;
  }
}
