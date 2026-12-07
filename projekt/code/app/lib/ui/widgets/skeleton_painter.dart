import 'package:flutter/material.dart';

import '../../pose/pose_frame.dart';

/// Kostra tela cez obraz z kamery – cvičenec vidí, čo detektor rozpoznal.
class SkeletonPainter extends CustomPainter {
  SkeletonPainter({
    required this.frame,
    required this.imageSize,
    this.mirror = false,
  });

  final PoseFrame? frame;

  /// Rozmer snímky, v ktorom sú súradnice bodov.
  final Size? imageSize;

  /// Zrkadliť os x (náhľad prednej kamery).
  final bool mirror;

  static const _bones = [
    (Joint.shoulder, Joint.elbow),
    (Joint.elbow, Joint.wrist),
    (Joint.shoulder, Joint.hip),
    (Joint.hip, Joint.knee),
    (Joint.knee, Joint.ankle),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final frame = this.frame;
    final image = imageSize;
    if (frame == null || image == null) return;
    final best = frame.bestSide;

    Offset map(Landmark l) {
      final x = mirror ? image.width - l.x : l.x;
      return Offset(
        x * size.width / image.width,
        l.y * size.height / image.height,
      );
    }

    for (final side in frame.landmarks.entries) {
      // Lepšie viditeľná strana výrazne, druhá len slabo.
      final strong = side.key == best;
      final line = Paint()
        ..color = (strong ? Colors.lightGreenAccent : Colors.white).withValues(
          alpha: strong ? 0.9 : 0.35,
        )
        ..strokeWidth = strong ? 5 : 3
        ..strokeCap = StrokeCap.round;
      final joints = side.value;
      for (final (a, b) in _bones) {
        final pa = joints[a], pb = joints[b];
        if (pa == null || pb == null) continue;
        canvas.drawLine(map(pa), map(pb), line);
      }
      final dot = Paint()..color = line.color;
      for (final l in joints.values) {
        canvas.drawCircle(map(l), strong ? 7 : 4, dot);
      }
    }
  }

  @override
  bool shouldRepaint(SkeletonPainter old) =>
      old.frame != frame || old.imageSize != imageSize;
}
