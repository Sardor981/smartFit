import 'package:flutter/material.dart';

class PosePainter extends CustomPainter {
  final List keypoints;
  final Size screenSize;

  PosePainter(this.keypoints, this.screenSize);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 4.0
      ..color = Colors.red;

    for (var point in keypoints) {
      final x = point[1] * screenSize.width;
      final y = point[0] * screenSize.height;
      canvas.drawCircle(Offset(x, y), 6.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
