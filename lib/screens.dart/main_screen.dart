// import 'package:flutter/material.dart';
// import 'package:camera/camera.dart';
// import 'package:smartfit/main.dart';
// import 'package:smartfit/screens.dart/detection_screen.dart';

// class MainScreen extends StatelessWidget {
//   final List<CameraDescription> cameras;
//   MainScreen(this.cameras);

//   static const String id = 'main_screen';

//   @override
//   Widget build(BuildContext context) {
//     Size screen = MediaQuery.of(context).size;
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           SizedBox(height: 50),
//           Container(
//             padding: EdgeInsets.only(left: 16.0, right: 16.0),
//             child: Text(
//               'SmartFit',
//               style: TextStyle(
//                 color: Color(0xFF2196F3),
//                 fontWeight: FontWeight.bold,
//                 fontSize: 28.0,
//               ),
//             ),
//           ),
//           Container(
//             padding: EdgeInsets.only(left: 16.0, right: 16.0),
//             child: Text(
//               'Real-Time Object Detection',
//               style: TextStyle(
//                 color: Colors.black,
//                 fontWeight: FontWeight.w400,
//                 fontSize: 18.0,
//               ),
//             ),
//           ),
//           SizedBox(height: 30),
//           Center(
//             child: Icon(
//               Icons.camera_enhance,
//               size: 120,
//               color: Color(0xFF2196F3),
//             ),
//           ),
//           SizedBox(height: 30),
//           Container(
//             padding: EdgeInsets.only(left: 16.0, right: 16.0),
//             child: Text(
//               'Detection Models',
//               style: TextStyle(
//                 color: Colors.black,
//                 fontWeight: FontWeight.w600,
//                 fontSize: 24.0,
//               ),
//             ),
//           ),
//           SizedBox(height: 20),
//           Container(
//             child: SizedBox(
//               height: 150,
//               child: ListView(
//                 padding: EdgeInsets.symmetric(vertical: 5.0, horizontal: 16.0),
//                 scrollDirection: Axis.horizontal,
//                 children: [
//                   _buildDetectionCard(
//                     context,
//                     'General Detection',
//                     Icons.visibility,
//                     Colors.blue,
//                     () => onSelectDetection(
//                       context: context,
//                       modelName: 'TFLite Detection',
//                       modelType: 'general',
//                     ),
//                   ),
//                   _buildDetectionCard(
//                     context,
//                     'Image Classification',
//                     Icons.category,
//                     Colors.green,
//                     () => onSelectDetection(
//                       context: context,
//                       modelName: 'Image Classifier',
//                       modelType: 'classifier',
//                     ),
//                   ),
//                   _buildDetectionCard(
//                     context,
//                     'Custom Model',
//                     Icons.psychology,
//                     Colors.orange,
//                     () => onSelectDetection(
//                       context: context,
//                       modelName: 'Custom TFLite',
//                       modelType: 'custom',
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           SizedBox(height: 30),
//           Container(
//             padding: EdgeInsets.symmetric(horizontal: 16.0),
//             width: double.infinity,
//             child: ElevatedButton.icon(
//               onPressed:
//                   () => onSelectDetection(
//                     context: context,
//                     modelName: 'Default Detection',
//                     modelType: 'general',
//                   ),
//               icon: Icon(Icons.play_arrow, size: 28),
//               label: Text(
//                 'Start Detection',
//                 style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
//               ),
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Color(0xFF2196F3),
//                 foregroundColor: Colors.white,
//                 padding: EdgeInsets.symmetric(vertical: 15),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildDetectionCard(
//     BuildContext context,
//     String title,
//     IconData icon,
//     Color color,
//     VoidCallback onPressed,
//   ) {
//     return Container(
//       width: 140,
//       height: 140,
//       margin: EdgeInsets.symmetric(horizontal: 5.0),
//       child: Card(
//         elevation: 4,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         child: InkWell(
//           onTap: onPressed,
//           borderRadius: BorderRadius.circular(12),
//           child: Container(
//             padding: EdgeInsets.all(12.0),
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Icon(icon, size: 48, color: color),
//                 SizedBox(height: 8),
//                 Text(
//                   title,
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w500,
//                     color: Colors.black87,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// void onSelectDetection({
//   required BuildContext context,
//   required String modelName,
//   required String modelType,
// }) async {
//   Navigator.push(
//     context,
//     MaterialPageRoute(
//       builder:
//           (context) => DetectionScreen(
//             cameras: cameras!,
//             title: modelName,
//             modelType: modelType,
//           ),
//     ),
//   );
// }
