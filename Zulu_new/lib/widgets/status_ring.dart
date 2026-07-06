import 'dart:math';
import 'package:flutter/material.dart';
import '../app_constants.dart';

class StatusRingPainter extends CustomPainter {
  final int statusCount;
  final List<bool> viewedStatuses;
  final Color activeColor;
  final Color inactiveColor;

  StatusRingPainter({
    required this.statusCount,
    required this.viewedStatuses,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (statusCount == 0) return;

    final paint = Paint()
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double radius = size.width / 2;
    final center = Offset(radius, radius);

    if (statusCount == 1) {
      paint.color = viewedStatuses[0] ? inactiveColor : activeColor;
      canvas.drawCircle(center, radius - 1.5, paint);
      return;
    }

    final double spacingAngle = 8.0; // Space between segments in degrees
    final double totalSpacing = spacingAngle * statusCount;
    final double segmentAngle = (360.0 - totalSpacing) / statusCount;

    final double startAngleRad = -pi / 2; // Start from top (12 o'clock)

    for (int i = 0; i < statusCount; i++) {
      paint.color = viewedStatuses[i] ? inactiveColor : activeColor;
      
      final double segmentStartAngle = startAngleRad + i * (segmentAngle + spacingAngle) * pi / 180;
      final double sweepAngle = segmentAngle * pi / 180;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 1.5),
        segmentStartAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class StatusRing extends StatelessWidget {
  final Widget child;
  final int statusCount;
  final List<bool> viewedStatuses;

  const StatusRing({
    super.key,
    required this.child,
    required this.statusCount,
    required this.viewedStatuses,
  });

  @override
  Widget build(BuildContext context) {
    if (statusCount == 0) return child;

    return CustomPaint(
      painter: StatusRingPainter(
        statusCount: statusCount,
        viewedStatuses: viewedStatuses,
        activeColor: zuluappSECONDARYolor,
        inactiveColor: zuluappGrey.withOpacity(0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4.0), // spacing for the outer status indicator ring
        child: child,
      ),
    );
  }
}
