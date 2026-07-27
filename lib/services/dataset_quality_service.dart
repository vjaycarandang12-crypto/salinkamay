import 'package:camera/camera.dart';

class QualityResult {
  final double lighting;    // 0.0 to 1.0 (Calculated)
  final double sharpness;   // Placeholder (1.0 for now)
  final double distance;    // UI Guide (Fixed 1.0)
  final double centering;   // UI Guide (Fixed 1.0)
  final double background;  // Recommendation (Fixed 1.0)
  
  final String sharpnessStatus;
  final String backgroundRecommendation;
  
  QualityResult({
    required this.lighting,
    this.sharpness = 1.0,
    this.distance = 1.0,
    this.centering = 1.0,
    this.background = 1.0,
    this.sharpnessStatus = "Ready",
    this.backgroundRecommendation = "Use a plain, high-contrast background",
  });

  /// Overall quality score. 
  /// In Stage 1, this is heavily influenced by lighting.
  double get totalScore {
    // If lighting is very poor, force a fail
    if (lighting < 0.4) return lighting;
    return (lighting + sharpness + distance + centering + background) / 5.0;
  }

  bool get isAcceptable => totalScore >= 0.7;
}

class DatasetQualityService {
  /// Estimates lighting quality based on image brightness.
  double estimateLighting(CameraImage image) {
    // Plane 0 is Y (Luminance)
    final yBuffer = image.planes[0].bytes;
    
    // Optimized sampling
    int totalLuminance = 0;
    int step = 200; 
    int count = 0;
    
    for (int i = 0; i < yBuffer.length; i += step) {
      totalLuminance += yBuffer[i] & 0xFF;
      count++;
    }
    
    double avg = totalLuminance / count;
    
    // Ideal range: 100 - 180
    if (avg < 50) return avg / 100.0; // Fail
    if (avg > 230) return (255 - avg) / 50.0; // Fail
    
    return 1.0; 
  }

  /// Estimates background complexity by checking variance in the outer edges.
  double estimateBackground(CameraImage image) {
    final yBuffer = image.planes[0].bytes;
    final int width = image.width;
    final int height = image.height;
    
    int edgeDiff = 0;
    int samples = 0;
    
    // Sample edges (top and sides) where background is expected
    for (int h = 0; h < height; h += 40) {
      for (int w = 0; w < width; w += 40) {
        // Only sample the outer 15% of the image
        if (h < height * 0.15 || h > height * 0.85 || w < width * 0.15 || w > width * 0.85) {
          int index = h * width + w;
          if (index + 2 < yBuffer.length) {
            edgeDiff += (yBuffer[index] - yBuffer[index + 2]).abs();
            samples++;
          }
        }
      }
    }
    
    if (samples == 0) return 1.0;
    double avgEdgeDiff = edgeDiff / samples;
    
    // High edge difference suggests a busy/cluttered background
    if (avgEdgeDiff > 25) return 0.4; // Busy
    if (avgEdgeDiff > 40) return 0.2; // Very Busy
    return 1.0; // Plain
  }

  /// Estimates sharpness using a simple laplacian-like variance check.
  double estimateSharpness(CameraImage image) {
    final yBuffer = image.planes[0].bytes;
    final int width = image.width;
    final int height = image.height;
    
    int totalDiff = 0;
    int samples = 0;
    
    // Sample center area where the hand is expected
    int startH = (height * 0.3).toInt();
    int endH = (height * 0.7).toInt();
    int startW = (width * 0.3).toInt();
    int endW = (width * 0.7).toInt();

    for (int h = startH; h < endH; h += 20) {
      for (int w = startW; w < endW; w += 20) {
        int index = h * width + w;
        if (index + 1 < yBuffer.length) {
          totalDiff += (yBuffer[index] - yBuffer[index + 1]).abs();
          samples++;
        }
      }
    }
    
    if (samples == 0) return 1.0;
    double avgDiff = totalDiff / samples;
    
    // Low difference in the center usually means blur or out of focus
    if (avgDiff < 5) return 0.3; 
    if (avgDiff < 10) return 0.6;
    return 1.0;
  }

  QualityResult analyzeQuality(CameraImage image) {
    final lighting = estimateLighting(image);
    final background = estimateBackground(image);
    final sharpness = estimateSharpness(image);
    
    String sharpnessStatus = "Ready";
    if (sharpness < 0.5) sharpnessStatus = "Blurred";
    else if (sharpness < 0.8) sharpnessStatus = "Focusing...";

    String bgRec = "Use a plain, high-contrast background";
    if (background < 0.5) bgRec = "⚠️ Background too busy";
    else if (background < 0.8) bgRec = "Background is okay";

    return QualityResult(
      lighting: lighting,
      background: background,
      sharpness: sharpness,
      sharpnessStatus: sharpnessStatus,
      backgroundRecommendation: bgRec,
    );
  }

  String getReason(QualityResult result) {
    if (result.lighting < 0.5) return "⚠️ Lighting is too poor. Use better light.";
    if (result.totalScore < 0.7) return "⚠️ Quality issues detected. Check indicators.";
    return "";
  }
}
