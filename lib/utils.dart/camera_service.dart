import 'package:camera/camera.dart';

class CameraService {
  final List<CameraDescription> cameras;
  late CameraController controller;
  bool isInitialized = false;

  CameraService(this.cameras);

  Future<void> initialize() async {
    controller = CameraController(cameras[0], ResolutionPreset.medium, enableAudio: false);
    await controller.initialize();
    isInitialized = true;
  }

  void startImageStream(Function(CameraImage) onFrame) {
    controller.startImageStream(onFrame);
  }

  void dispose() {
    controller.dispose();
  }
}
