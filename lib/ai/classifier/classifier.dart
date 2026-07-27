import 'dart:typed_data';
import 'prediction.dart';

abstract class Classifier {
  Future<void> initialize();
  Future<Prediction> predict(Uint8List imageBytes);
  Future<void> dispose();
}
