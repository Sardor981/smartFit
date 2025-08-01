// import 'package:camera/camera.dart';
// import 'package:flutter/material.dart';
// import 'package:tflite_v2/tflite_v2.dart';

// import '../main.dart';

// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen> {
//   CameraController? _cameraController;
//   CameraImage? _cameraImage;
//   bool _isDetecting = false;
//   String _result = "";

//   @override
//   void initState() {
//     super.initState();
//     loadModel();
//   }

//   @override
//   void dispose() {
//     _cameraController?.dispose();
//     Tflite.close();
//     super.dispose();
//   }

//   Future<void> loadModel() async {
//     try {
//       await Tflite.loadModel(model: "assets/4.tflite");
//     } catch (e) {
//       debugPrint("Model load error: $e");
//     }
//   }

//   Future<void> startCamera() async {
//     if (cameras == null || cameras!.isEmpty) {
//       debugPrint("No camera found");
//       return;
//     }

//     _cameraController = CameraController(
//       cameras![0],
//       ResolutionPreset.medium,
//       enableAudio: false,
//     );

//     await _cameraController!.initialize();
//     setState(() {}); // refresh UI

//     _cameraController!.startImageStream((CameraImage image) {
//       if (!_isDetecting) {
//         _isDetecting = true;
//         _cameraImage = image;
//         runModelOnFrame(image);
//       }
//     });
//   }

//   Future<void> runModelOnFrame(CameraImage image) async {
//     try {
//       final recognitions = await Tflite.runModelOnFrame(
//         bytesList: image.planes.map((plane) => plane.bytes).toList(),
//         imageHeight: image.height,
//         imageWidth: image.width,
//         imageMean: 127.5,
//         imageStd: 127.5,
//         rotation: 90,
//         numResults: 2,
//         threshold: 0.5,
//         asynch: true,
//       );

//       String resultText = "";
//       recognitions?.forEach((res) {
//         resultText +=
//             "${res['label']} ${(res['confidence'] * 100).toStringAsFixed(1)}%\n";
//       });

//       setState(() {
//         _result = resultText;
//       });
//     } catch (e) {
//       debugPrint("Model run error: $e");
//     } finally {
//       await Future.delayed(const Duration(milliseconds: 500));
//       _isDetecting = false;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('TFLite Real-Time Detection')),
//       body: Column(
//         children: [
//           const SizedBox(height: 10),
//           Center(
//             child: Container(
//               height: 320,
//               width: 330,
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.black, width: 2),
//               ),
//               child:
//                   _cameraController != null &&
//                           _cameraController!.value.isInitialized
//                       ? AspectRatio(
//                         aspectRatio: _cameraController!.value.aspectRatio,
//                         child: CameraPreview(_cameraController!),
//                       )
//                       : const Center(child: Text("Camera not started")),
//             ),
//           ),
//           const SizedBox(height: 20),
//           ElevatedButton.icon(
//             onPressed: startCamera,
//             icon: const Icon(Icons.camera),
//             label: const Text("Start Camera"),
//           ),
//           const SizedBox(height: 20),
//           Expanded(
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(16),
//               child: Text(_result, style: const TextStyle(fontSize: 16)),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
