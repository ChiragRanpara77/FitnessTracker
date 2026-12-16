import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Draws the glowing white skeleton line that fits over the detected body,
/// matching the "body outline" look the app aims for.
class PosePainter extends CustomPainter {
  final Pose pose;
  final Size imageSize;
  final bool isFrontCamera;

  PosePainter({required this.pose, required this.imageSize, required this.isFrontCamera});

  static const List<List<PoseLandmarkType>> _connections = [
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  Offset _translate(PoseLandmark lm, Size canvasSize) {
    double dx = lm.x / imageSize.width * canvasSize.width;
    final dy = lm.y / imageSize.height * canvasSize.height;
    if (isFrontCamera) {
      dx = canvasSize.width - dx;
    }
    return Offset(dx, dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final line = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final dot = Paint()..color = Colors.white;

    for (final pair in _connections) {
      final a = pose.landmarks[pair[0]];
      final b = pose.landmarks[pair[1]];
      if (a == null || b == null) continue;
      if (a.likelihood < 0.4 || b.likelihood < 0.4) continue;
      final p1 = _translate(a, size);
      final p2 = _translate(b, size);
      canvas.drawLine(p1, p2, glow);
      canvas.drawLine(p1, p2, line);
    }

    for (final lm in pose.landmarks.values) {
      if (lm.likelihood < 0.4) continue;
      canvas.drawCircle(_translate(lm, size), 4, dot);
    }
  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) => true;
}
