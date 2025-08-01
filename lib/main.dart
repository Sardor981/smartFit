import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

late List<CameraDescription> _cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _cameras = await availableCameras();
  runApp(const MaterialApp(home: PoseApp()));
}

class PoseApp extends StatefulWidget {
  const PoseApp({super.key});
  @override
  State<PoseApp> createState() => _PoseAppState();
}

class _PoseAppState extends State<PoseApp> {
  CameraController? _controller;
  Interpreter? _interpreter;
  bool _isBusy = false;
  List<List<double>>? _keypoints;
  SendPort? _isolateSendPort;
  CameraDescription? _selectedCamera;
  bool _showCameraSelector = true;

  int squatCount = 0;

  // Yaxshilangan squat detection uchun
  bool isInDownPosition = false;
  bool isInUpPosition = true;
  int stableFrameCount = 0;
  double lastAngle = 180.0;

  // User guidance
  String statusMessage = "Kameraning oldiga to'g'ri turing";
  bool isPoseGood = false;
  int goodPoseFrames = 0;

  // Soddalashtirilgan threshold qiymatlar
  static const double DOWN_THRESHOLD = 120.0; // Yuqoriga ko'tarish
  static const double UP_THRESHOLD = 160.0; // Pastroq qilish
  static const int STABLE_FRAMES_REQUIRED = 2; // Juda kam
  static const double ANGLE_CHANGE_THRESHOLD = 20.0; // Kattaroq tolerance

  @override
  void initState() {
    super.initState();
    initIsolate();
    loadModel();
    // Kamerani avtomatik ishga tushirmaymiz, foydalanuvchi tanlashini kutamiz
  }

  @override
  void dispose() {
    _controller?.dispose();
    _interpreter?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Squat Counter'),
        backgroundColor: Colors.blue,
        actions: [
          if (!_showCameraSelector && _cameras.length > 1)
            IconButton(
              icon: const Icon(Icons.flip_camera_ios),
              onPressed: _showCameraSelectorDialog,
            ),
        ],
      ),
      body: _showCameraSelector ? _buildCameraSelector() : _buildMainApp(),
    );
  }

  Widget _buildCameraSelector() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.blue.shade100, Colors.blue.shade50],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.camera_alt, size: 80, color: Colors.blue),
            const SizedBox(height: 20),
            const Text(
              'Kamerani tanlang',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 40),
            ..._cameras
                .map(
                  (camera) => Container(
                    margin: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 40,
                    ),
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _selectCamera(camera),
                      icon: Icon(
                        camera.lensDirection == CameraLensDirection.front
                            ? Icons.camera_front
                            : Icons.camera_rear,
                      ),
                      label: Text(
                        camera.lensDirection == CameraLensDirection.front
                            ? 'Old kamera (Selfie)'
                            : 'Orqa kamera',
                        style: const TextStyle(fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildMainApp() {
    return Stack(
      children: [
        if (_controller != null && _controller!.value.isInitialized)
          CameraPreview(_controller!),

        // Squat count va guidance ko'rsatish
        Positioned(
          top: 20,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Squats: $squatCount',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      isPoseGood ? Icons.check_circle : Icons.warning,
                      color: isPoseGood ? Colors.green : Colors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        statusMessage,
                        style: TextStyle(
                          fontSize: 16,
                          color: isPoseGood ? Colors.green : Colors.orange,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isInDownPosition
                      ? '⬇️ PASTDA'
                      : (isInUpPosition ? '⬆️ YUQORIDA' : '🔄 O\'TISH'),
                  style: const TextStyle(fontSize: 16, color: Colors.yellow),
                ),
              ],
            ),
          ),
        ),

        // Reset button
        Positioned(
          bottom: 50,
          right: 20,
          child: FloatingActionButton(
            onPressed: () {
              setState(() {
                squatCount = 0;
                isInDownPosition = false;
                isInUpPosition = true;
                stableFrameCount = 0;
                lastAngle = 180.0;
                statusMessage = "Kameraning oldiga to'g'ri turing";
                isPoseGood = false;
                goodPoseFrames = 0;
              });
              debugPrint('🔄 Reset squat counter');
            },
            child: const Icon(Icons.refresh),
            backgroundColor: Colors.red,
          ),
        ),
      ],
    );
  }

  // =================================================================
  // CAMERA SELECTION METHODS
  // =================================================================

  void _selectCamera(CameraDescription camera) async {
    _selectedCamera = camera;
    await initCamera();
    setState(() {
      _showCameraSelector = false;
    });
  }

  void _showCameraSelectorDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Kamerani tanlang'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children:
                _cameras
                    .map(
                      (camera) => ListTile(
                        leading: Icon(
                          camera.lensDirection == CameraLensDirection.front
                              ? Icons.camera_front
                              : Icons.camera_rear,
                        ),
                        title: Text(
                          camera.lensDirection == CameraLensDirection.front
                              ? 'Old kamera (Selfie)'
                              : 'Orqa kamera',
                        ),
                        onTap: () {
                          Navigator.of(context).pop();
                          _switchCamera(camera);
                        },
                      ),
                    )
                    .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Bekor qilish'),
            ),
          ],
        );
      },
    );
  }

  void _switchCamera(CameraDescription camera) async {
    _selectedCamera = camera;

    // Eski kamerani to'xtatish
    await _controller?.dispose();
    _controller = null;

    // Yangi kamerani ishga tushirish
    await initCamera();

    // State ni reset qilish
    setState(() {
      squatCount = 0;
      isInDownPosition = false;
      isInUpPosition = true;
      stableFrameCount = 0;
      lastAngle = 180.0;
      statusMessage = "Kameraning oldiga to'g'ri turing";
      isPoseGood = false;
      goodPoseFrames = 0;
    });
  }

  // =================================================================
  // INITIALIZATION METHODS
  // =================================================================

  Future<void> initIsolate() async {
    final receivePort = ReceivePort();
    await Isolate.spawn(inferenceIsolate, receivePort.sendPort);
    _isolateSendPort = await receivePort.first;
  }

  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset('assets/4 (2).tflite');
    debugPrint('✅ Model loaded');
  }

  Future<void> initCamera() async {
    if (_selectedCamera == null) {
      debugPrint('❌ No camera selected');
      return;
    }

    _controller = CameraController(
      _selectedCamera!,
      ResolutionPreset.low,
      enableAudio: false,
    );

    await _controller!.initialize();
    debugPrint('✅ Camera initialized: ${_selectedCamera!.lensDirection}');

    await _controller!.startImageStream((image) async {
      if (_isBusy || _interpreter == null || _isolateSendPort == null) return;
      _isBusy = true;

      try {
        final imgRgb = convertYUV420ToImage(image);
        final resized = img.copyResize(imgRgb, width: 192, height: 192);
        final inputBytes = Uint8List.fromList(
          resized.getBytes(format: img.Format.rgb),
        );

        final response = ReceivePort();
        _isolateSendPort!.send({
          'model': _interpreter!,
          'input': inputBytes,
          'sendPort': response.sendPort,
        });

        final output = await response.first as List<List<double>>;

        // Faqat asosiy debug ma'lumotlar (performance uchun)
        final angle = avgLegAngle(output);
        updateUserGuidance(output, angle);
        processSquatDetection(angle);

        setState(() => _keypoints = output);
      } catch (e) {
        debugPrint('❌ Error during inference: $e');
      } finally {
        _isBusy = false;
      }
    });

    setState(() {});
  }

  // =================================================================
  // IMAGE PROCESSING METHODS
  // =================================================================

  img.Image convertYUV420ToImage(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final uvRowStride = image.planes[1].bytesPerRow;
    final uvPixelStride = image.planes[1].bytesPerPixel!;
    final imageRgb = img.Image(width, height);

    for (int h = 0; h < height; h++) {
      for (int w = 0; w < width; w++) {
        final uvIndex = uvPixelStride * (w ~/ 2) + uvRowStride * (h ~/ 2);
        final yp = image.planes[0].bytes[h * width + w];
        final up = image.planes[1].bytes[uvIndex];
        final vp = image.planes[2].bytes[uvIndex];

        final y = max(0, yp - 16);
        final u = up - 128;
        final v = vp - 128;

        final r = (1.164 * y + 1.596 * v).clamp(0, 255).toInt();
        final g = (1.164 * y - 0.813 * v - 0.391 * u).clamp(0, 255).toInt();
        final b = (1.164 * y + 2.018 * u).clamp(0, 255).toInt();

        imageRgb.setPixelRgba(w, h, r, g, b);
      }
    }
    return imageRgb;
  }

  // =================================================================
  // USER GUIDANCE METHODS
  // =================================================================

  void updateUserGuidance(List<List<double>> keypoints, double angle) {
    final leftHip = keypoints[11];
    final leftKnee = keypoints[13];
    final leftAnkle = keypoints[15];
    final rightHip = keypoints[12];
    final rightKnee = keypoints[14];
    final rightAnkle = keypoints[16];
    final leftShoulder = keypoints[5];
    final rightShoulder = keypoints[6];

    // Pose quality tekshirish
    bool bodyVisible =
        (leftShoulder[2] > 0.3 || rightShoulder[2] > 0.3) &&
        (leftHip[2] > 0.2 || rightHip[2] > 0.2) &&
        (leftKnee[2] > 0.3 || rightKnee[2] > 0.3);

    bool feetVisible = leftAnkle[2] > 0.2 || rightAnkle[2] > 0.2;

    if (!bodyVisible) {
      statusMessage = "To'liq tanani ko'rsating";
      isPoseGood = false;
      goodPoseFrames = 0;
    } else if (!feetVisible) {
      statusMessage = "Oyoqlaringizni ham ko'rsating";
      isPoseGood = false;
      goodPoseFrames = 0;
    } else if (angle >= 179.0) {
      statusMessage = "Yon tarafga buriling - profil holatida turing";
      isPoseGood = false;
      goodPoseFrames = 0;
    } else {
      isPoseGood = true;
      goodPoseFrames++;

      if (goodPoseFrames > 10) {
        statusMessage = "Zo'r! Endi squat qiling";
      } else {
        statusMessage = "Yachshi! Pozitsiyani saqlang";
      }
    }
  }

  // =================================================================
  // SQUAT DETECTION METHODS
  // =================================================================

  void processSquatDetection(double currentAngle) {
    // Agar angle default qiymat (180°) bo'lsa, detection qilmaymiz
    if (currentAngle >= 179.0) {
      debugPrint(
        '⚠️  Skipping detection - no valid pose detected (angle: ${currentAngle.toStringAsFixed(1)}°)',
      );
      return;
    }

    final angleDifference = (currentAngle - lastAngle).abs();

    // Debug ma'lumotlar
    debugPrint('🎯 Current Angle: ${currentAngle.toStringAsFixed(1)}°');
    debugPrint('📊 Angle Difference: ${angleDifference.toStringAsFixed(1)}°');
    debugPrint(
      '📍 Current State: isInDownPosition=$isInDownPosition, isInUpPosition=$isInUpPosition',
    );
    debugPrint('⏱️  Stable Frames: $stableFrameCount');

    // Agar angle juda ko'p o'zgarmagan bo'lsa, stable frame count ni oshiramiz
    if (angleDifference < ANGLE_CHANGE_THRESHOLD) {
      stableFrameCount++;
    } else {
      stableFrameCount = 0; // Reset qilamiz agar angle keskin o'zgarsa
    }

    // Yuqori holatdan pastga tushayotganini tekshirish
    if (isInUpPosition &&
        currentAngle < DOWN_THRESHOLD &&
        stableFrameCount >= STABLE_FRAMES_REQUIRED) {
      isInDownPosition = true;
      isInUpPosition = false;
      stableFrameCount = 0;
      debugPrint(
        '⬇️  DOWN position detected! (angle: ${currentAngle.toStringAsFixed(1)}°)',
      );
    }
    // Pastki holatdan yuqoriga ko'tarilayotganini tekshirish
    else if (isInDownPosition &&
        currentAngle > UP_THRESHOLD &&
        stableFrameCount >= STABLE_FRAMES_REQUIRED) {
      squatCount++;
      isInDownPosition = false;
      isInUpPosition = true;
      stableFrameCount = 0;
      debugPrint(
        '⬆️  UP position detected! (angle: ${currentAngle.toStringAsFixed(1)}°)',
      );
      debugPrint('🎉 SQUAT COMPLETED! Total: $squatCount');
    }

    lastAngle = currentAngle;
  }

  // =================================================================
  // ANGLE CALCULATION METHODS
  // =================================================================

  double avgLegAngle(List<List<double>> keypoints) {
    final leftHip = keypoints[11];
    final leftKnee = keypoints[13];
    final leftAnkle = keypoints[15];
    final rightHip = keypoints[12];
    final rightKnee = keypoints[14];
    final rightAnkle = keypoints[16];

    double? leftAngle;
    double? rightAngle;

    debugPrint('🧮 ANGLE CALCULATION:');

    // Chap oyoq (confidence threshold: 0.25)
    if (leftHip[2] > 0.25 && leftKnee[2] > 0.25 && leftAnkle[2] > 0.25) {
      leftAngle = calculateAngle(leftHip, leftKnee, leftAnkle);
      debugPrint('  ✅ Left: ${leftAngle!.toStringAsFixed(1)}°');
    }

    // O'ng oyoq (confidence threshold: 0.25)
    if (rightHip[2] > 0.25 && rightKnee[2] > 0.25 && rightAnkle[2] > 0.25) {
      rightAngle = calculateAngle(rightHip, rightKnee, rightAnkle);
      debugPrint('  ✅ Right: ${rightAngle!.toStringAsFixed(1)}°');
    }

    // Eng yaxshi angle ni tanlash
    if (leftAngle != null && rightAngle != null) {
      // Ikkalasi ham mavjud - eng kichigini olamiz (ko'proq bukilgan)
      final selectedAngle = leftAngle < rightAngle ? leftAngle : rightAngle;
      debugPrint(
        '  📊 Selected: ${selectedAngle.toStringAsFixed(1)}° (more bent leg)',
      );
      return selectedAngle;
    } else if (leftAngle != null) {
      debugPrint('  📊 Using left: ${leftAngle.toStringAsFixed(1)}°');
      return leftAngle;
    } else if (rightAngle != null) {
      debugPrint('  📊 Using right: ${rightAngle.toStringAsFixed(1)}°');
      return rightAngle;
    } else {
      debugPrint('  ❌ No valid legs - default 180°');
      return 180.0;
    }
  }

  double calculateAngle(List<double> a, List<double> b, List<double> c) {
    final ab = Offset(b[1] - a[1], b[0] - a[0]);
    final cb = Offset(b[1] - c[1], b[0] - c[0]);

    final dot = ab.dx * cb.dx + ab.dy * cb.dy;
    final magAb = sqrt(ab.dx * ab.dx + ab.dy * ab.dy);
    final magCb = sqrt(cb.dx * cb.dx + cb.dy * cb.dy);

    if (magAb == 0 || magCb == 0) return 180.0; // Invalid angle

    final cosineAngle = dot / (magAb * magCb);
    return acos(cosineAngle.clamp(-1.0, 1.0)) * (180 / pi);
  }

  // =================================================================
  // UTILITY METHODS
  // =================================================================

  String _getPointName(int index) {
    const pointNames = {
      0: 'Nose',
      1: 'L_Eye',
      2: 'R_Eye',
      3: 'L_Ear',
      4: 'R_Ear',
      5: 'L_Shoulder',
      6: 'R_Shoulder',
      7: 'L_Elbow',
      8: 'R_Elbow',
      9: 'L_Wrist',
      10: 'R_Wrist',
      11: 'L_Hip',
      12: 'R_Hip',
      13: 'L_Knee',
      14: 'R_Knee',
      15: 'L_Ankle',
      16: 'R_Ankle',
    };
    return pointNames[index] ?? 'Unknown';
  }
}

// =================================================================
// ISOLATE FUNCTIONS
// =================================================================

void inferenceIsolate(SendPort initialReplyTo) {
  final port = ReceivePort();
  initialReplyTo.send(port.sendPort);

  port.listen((message) {
    final interpreter = message['model'] as Interpreter;
    final input = message['input'] as Uint8List;
    final sendPort = message['sendPort'] as SendPort;

    final output = List.generate(
      1,
      (_) => List.generate(
        1,
        (_) => List.generate(17, (_) => List.filled(3, 0.0)),
      ),
    );

    interpreter.run(input, output);

    final keypoints =
        output[0][0].map((e) => e.map((v) => v.toDouble()).toList()).toList();
    sendPort.send(keypoints);
  });
}
