import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// Hasil pemeriksaan wajah pada satu foto.
class FaceCheck {
  FaceCheck({
    required this.faceCount,
    required this.eyesOpen,
    required this.headLevel,
    required this.embedding,
    this.problem,
  });

  final int faceCount;
  final bool eyesOpen;
  final bool headLevel;
  final List<double>? embedding;
  final String? problem;

  bool get isValid =>
      problem == null && faceCount == 1 && eyesOpen && headLevel;
}

/// Deteksi wajah dengan ML Kit dan pembuatan embedding dengan MobileFaceNet.
///
/// Catatan: model anti-spoofing (Facenox) dari aplikasi Android tidak dapat
/// dijalankan dengan benar di iOS melalui paket TFLite yang tersedia, sehingga
/// pemeriksaan di sini bersifat dasar (satu wajah, mata terbuka, kepala tegak).
/// Ini bukan pengganti liveness penuh dan tidak boleh ditampilkan seolah-olah
/// setara dengan verifikasi Facenox.
class FaceService {
  Interpreter? _interpreter;
  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: false,
      enableLandmarks: false,
      enableClassification: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  static const int _inputSize = 112;
  static const int _embeddingSize = 192;

  Future<void> init() async {
    if (_interpreter != null) return;
    final options = InterpreterOptions()..threads = 2;
    _interpreter = await Interpreter.fromAsset(
      'assets/models/mobilefacenet.tflite',
      options: options,
    );
  }

  Future<FaceCheck> analyze(File photo) async {
    final inputImage = InputImage.fromFilePath(photo.path);
    final faces = await _detector.processImage(inputImage);

    if (faces.isEmpty) {
      return FaceCheck(
        faceCount: 0,
        eyesOpen: false,
        headLevel: false,
        embedding: null,
        problem: 'Wajah tidak terdeteksi. Hadapkan wajah lurus ke kamera dengan pencahayaan cukup.',
      );
    }
    if (faces.length > 1) {
      return FaceCheck(
        faceCount: faces.length,
        eyesOpen: false,
        headLevel: false,
        embedding: null,
        problem:
            'Terdeteksi ${faces.length} wajah. Pastikan hanya wajah Anda yang terlihat.',
      );
    }

    final face = faces.first;
    final leftOpen = face.leftEyeOpenProbability ?? 1.0;
    final rightOpen = face.rightEyeOpenProbability ?? 1.0;
    final eyesOpen = leftOpen > 0.5 && rightOpen > 0.5;

    final yaw = face.headEulerAngleY ?? 0;
    final roll = face.headEulerAngleZ ?? 0;
    final headLevel = yaw.abs() < 20 && roll.abs() < 20;

    final embedding = await _embeddingFor(photo, face);
    if (embedding == null) {
      return FaceCheck(
        faceCount: 1,
        eyesOpen: eyesOpen,
        headLevel: headLevel,
        embedding: null,
        problem: 'Gagal menghitung pola wajah. Posisikan wajah di tengah dan coba lagi.',
      );
    }

    return FaceCheck(
      faceCount: 1,
      eyesOpen: eyesOpen,
      headLevel: headLevel,
      embedding: embedding,
    );
  }

  Future<List<double>?> _embeddingFor(File photo, Face face) async {
    try {
      await init();
      final bytes = await photo.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      final box = face.boundingBox;
      final pad = (box.width * 0.1).round();
      var left = (box.left - pad).round().clamp(0, decoded.width - 1);
      var top = (box.top - pad).round().clamp(0, decoded.height - 1);
      var width = (box.width + pad * 2).round().clamp(1, decoded.width - left);
      var height = (box.height + pad * 2).round().clamp(
        1,
        decoded.height - top,
      );
      // Jaga aspek rasio mendekati persegi.
      final side = math.min(width, height);
      width = side;
      height = side;

      final cropped = img.copyCrop(
        decoded,
        x: left,
        y: top,
        width: width,
        height: height,
      );
      final resized = img.copyResize(
        cropped,
        width: _inputSize,
        height: _inputSize,
      );

      final input = List.generate(
        1,
        (_) => List.generate(
          _inputSize,
          (y) => List.generate(_inputSize, (x) {
            final p = resized.getPixel(x, y);
            // Normalisasi MobileFaceNet: (pixel - 127.5) / 128.
            return [
              (p.r.toDouble() - 127.5) / 128.0,
              (p.g.toDouble() - 127.5) / 128.0,
              (p.b.toDouble() - 127.5) / 128.0,
            ];
          }),
        ),
      );

      final output = List.generate(1, (_) => List.filled(_embeddingSize, 0.0));
      _interpreter!.run(input, output);
      return List<double>.from(output.first);
    } catch (e) {
      debugPrint('Face embedding error: $e');
      return null;
    }
  }

  /// Kemiripan kosinus, -1..1. Nilai > 0.6 biasanya dianggap wajah sama.
  double similarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 0;
    double dot = 0, na = 0, nb = 0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }
    if (na == 0 || nb == 0) return 0;
    return dot / (math.sqrt(na) * math.sqrt(nb));
  }

  Uint8List? cropBytes(img.Image image, Face face) {
    try {
      final box = face.boundingBox;
      final cropped = img.copyCrop(
        image,
        x: box.left.round().clamp(0, image.width - 1),
        y: box.top.round().clamp(0, image.height - 1),
        width: box.width.round().clamp(1, image.width),
        height: box.height.round().clamp(1, image.height),
      );
      return Uint8List.fromList(img.encodeJpg(cropped, quality: 85));
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    _detector.close();
    _interpreter?.close();
  }
}
