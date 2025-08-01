// import 'package:flutter/material.dart';
// import 'package:camera/camera.dart';

// import 'package:tflite_v2/tflite_v2.dart';

// class DetectionScreen extends StatefulWidget {
//   final List<CameraDescription> cameras;
//   final String title;
//   final String modelType;

//   DetectionScreen({
//     required this.cameras,
//     required this.title,
//     required this.modelType,
//   });

//   @override
//   _DetectionScreenState createState() => _DetectionScreenState();
// }

// class _DetectionScreenState extends State<DetectionScreen> {
//   CameraController? controller;
//   bool isModelLoaded = false;
//   List<dynamic>? recognitions;
//   bool isDetecting = false;

//   @override
//   void initState() {
//     super.initState();
//     loadModel();
//     initializeCamera();
//   }

//   loadModel() async {
//     try {
//       String? res;

//       switch (widget.modelType) {
//         case 'general':
//           res = await Tflite.loadModel(
//             model: "assets/multi_person_mobilenet_v1_075_float.tflite",
//             numThreads: 1,
//             isAsset: true,
//             useGpuDelegate: false,
//           );
//           break;
//         case 'classifier':
//           res = await Tflite.loadModel(
//             model: "assets/multi_person_mobilenet_v1_075_float.tflite",
//             numThreads: 1,
//             isAsset: true,
//             useGpuDelegate: false,
//           );
//           break;
//         default:
//           res = await Tflite.loadModel(
//             model: "assets/multi_person_mobilenet_v1_075_float.tflite",
//             numThreads: 1,
//             isAsset: true,
//             useGpuDelegate: false,
//           );
//       }

//       if (res != null) {
//         setState(() {
//           isModelLoaded = true;
//         });
//         print("Model loaded successfully: $res");
//       } else {
//         print("Failed to load model");
//       }
//     } catch (e) {
//       print("Error loading model: $e");
//     }
//   }

//   initializeCamera() async {
//     if (widget.cameras.isNotEmpty) {
//       controller = CameraController(
//         widget.cameras[0],
//         ResolutionPreset.medium,
//         enableAudio: false,
//       );

//       try {
//         await controller!.initialize();
//         if (mounted) {
//           setState(() {});
//           startImageStream();
//         }
//       } catch (e) {
//         print("Camera initialization error: $e");
//       }
//     }
//   }

//   startImageStream() {
//     if (controller != null && isModelLoaded) {
//       controller!.startImageStream((CameraImage image) {
//         if (!isDetecting) {
//           isDetecting = true;
//           runModelOnFrame(image);
//         }
//       });
//     }
//   }

//   runModelOnFrame(CameraImage image) async {
//     try {
//       var recognitions;

//       switch (widget.modelType) {
//         case 'general':
//           recognitions = await Tflite.detectObjectOnFrame(
//             bytesList:
//                 image.planes.map((plane) {
//                   return plane.bytes;
//                 }).toList(),
//             model: "SSDMobileNet",
//             imageHeight: image.height,
//             imageWidth: image.width,
//             imageMean: 127.5,
//             imageStd: 127.5,
//             numResultsPerClass: 1,
//             threshold: 0.4,
//           );
//           break;
//         case 'classifier':
//           recognitions = await Tflite.runModelOnFrame(
//             bytesList:
//                 image.planes.map((plane) {
//                   return plane.bytes;
//                 }).toList(),
//             imageHeight: image.height,
//             imageWidth: image.width,
//             imageMean: 127.5,
//             imageStd: 127.5,
//             numResults: 5,
//             threshold: 0.1,
//           );
//           break;
//         default:
//           recognitions = await Tflite.detectObjectOnFrame(
//             bytesList:
//                 image.planes.map((plane) {
//                   return plane.bytes;
//                 }).toList(),
//             model: "SSDMobileNet",
//             imageHeight: image.height,
//             imageWidth: image.width,
//             imageMean: 127.5,
//             imageStd: 127.5,
//             numResultsPerClass: 1,
//             threshold: 0.4,
//           );
//       }

//       if (mounted && recognitions != null) {
//         setState(() {
//           this.recognitions = recognitions;
//         });
//       }
//     } catch (e) {
//       print("Model inference error: $e");
//     } finally {
//       isDetecting = false;
//     }
//   }

//   @override
//   void dispose() {
//     controller?.dispose();
//     Tflite.close();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (controller == null || !controller!.value.isInitialized) {
//       return Scaffold(
//         appBar: AppBar(
//           title: Text(widget.title),
//           backgroundColor: Color(0xFF2196F3),
//           foregroundColor: Colors.white,
//         ),
//         body: Center(
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               CircularProgressIndicator(),
//               SizedBox(height: 20),
//               Text(
//                 isModelLoaded ? 'Initializing Camera...' : 'Loading Model...',
//                 style: TextStyle(fontSize: 16),
//               ),
//             ],
//           ),
//         ),
//       );
//     }

//     return Scaffold(
//       appBar: AppBar(
//         title: Text(widget.title),
//         backgroundColor: Color(0xFF2196F3),
//         foregroundColor: Colors.white,
//       ),
//       body: Stack(
//         children: [
//           // Camera Preview
//           Positioned.fill(
//             child: AspectRatio(
//               aspectRatio: controller!.value.aspectRatio,
//               child: CameraPreview(controller!),
//             ),
//           ),

//           // Detection Results Overlay
//           if (recognitions != null && recognitions!.isNotEmpty)
//             ...recognitions!.map((recognition) {
//               return Positioned(
//                 left:
//                     recognition["rect"]["x"] *
//                     MediaQuery.of(context).size.width,
//                 top:
//                     recognition["rect"]["y"] *
//                     MediaQuery.of(context).size.height,
//                 width:
//                     recognition["rect"]["w"] *
//                     MediaQuery.of(context).size.width,
//                 height:
//                     recognition["rect"]["h"] *
//                     MediaQuery.of(context).size.height,
//                 child: Container(
//                   decoration: BoxDecoration(
//                     border: Border.all(color: Colors.red, width: 2),
//                   ),
//                   child: Container(
//                     color: Colors.red.withOpacity(0.1),
//                     child: Text(
//                       "${recognition["detectedClass"]} ${(recognition["confidenceInClass"] * 100).toStringAsFixed(0)}%",
//                       style: TextStyle(
//                         color: Colors.white,
//                         backgroundColor: Colors.red,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ),
//                 ),
//               );
//             }).toList(),

//           // Status Info
//           Positioned(
//             bottom: 20,
//             left: 20,
//             right: 20,
//             child: Container(
//               padding: EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: Colors.black.withOpacity(0.7),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Text(
//                     'Model: ${widget.title}',
//                     style: TextStyle(color: Colors.white, fontSize: 14),
//                   ),
//                   Text(
//                     'Status: ${isModelLoaded ? "Ready" : "Loading..."}',
//                     style: TextStyle(color: Colors.white, fontSize: 14),
//                   ),
//                   if (recognitions != null)
//                     Text(
//                       'Detections: ${recognitions!.length}',
//                       style: TextStyle(color: Colors.white, fontSize: 14),
//                     ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
