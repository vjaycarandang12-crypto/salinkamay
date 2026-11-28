import 'package:flutter/material.dart';
import 'package:salinkamay/utils/language_provider.dart';

class FaceOverlay extends StatelessWidget {
  final bool showSkeleton;
  final List<Offset> facePoints;
  final String expression;
  final double fadeOpacity;
  final bool mirror;

  const FaceOverlay({
    super.key,
    required this.showSkeleton,
    required this.facePoints,
    required this.expression,
    this.fadeOpacity = 1.0,
    this.mirror = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!showSkeleton ||
        facePoints.isEmpty ||
        expression == "None" ||
        expression.isEmpty ||
        fadeOpacity <= 0.0) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: FaceOverlayPainter(
          showSkeleton: showSkeleton,
          facePoints: facePoints,
          // Label text only; shown in Tagalog when Tagalog mode is on
          expression: context.tr(expression, const {'Happy': 'Masaya', 'Neutral': 'Normal', 'Questioning': 'Nagtatanong', 'Negative': 'Negatibo'}[expression] ?? expression),
          fadeOpacity: fadeOpacity,
          mirror: mirror,
        ),
      ),
    );
  }
}

class FaceOverlayPainter extends CustomPainter {
  final bool showSkeleton;
  final List<Offset> facePoints;
  final String expression;
  final double fadeOpacity;
  final bool mirror;

  FaceOverlayPainter({
    required this.showSkeleton,
    required this.facePoints,
    required this.expression,
    required this.fadeOpacity,
    this.mirror = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!showSkeleton ||
        facePoints.isEmpty ||
        expression == "None" ||
        expression.isEmpty ||
        fadeOpacity <= 0.0) {
      return;
    }

    Offset p(Offset o) =>
        Offset((mirror ? 1.0 - o.dx : o.dx) * size.width, o.dy * size.height);

    final mappedPoints = facePoints.map((pt) => p(pt)).toList();

    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (final pt in mappedPoints) {
      final px = pt.dx;
      final py = pt.dy;

      if (px < minX) minX = px;
      if (px > maxX) maxX = px;
      if (py < minY) minY = py;
      if (py > maxY) maxY = py;
    }

    if (!minX.isFinite || !maxX.isFinite || !minY.isFinite || !maxY.isFinite) {
      return;
    }

    // 1. Draw face dots
    final dotPaint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (final pt in mappedPoints) {
      canvas.drawCircle(pt, 1.0, dotPaint);
    }

    // 2. Thin white box
    final boxPaint = Paint()
      ..color = Colors.white.withOpacity(fadeOpacity.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final rect = Rect.fromLTRB(minX, minY, maxX, maxY);
    canvas.drawRect(rect, boxPaint);

    // 3. Expression label tag at top-right
    final textPainter = TextPainter(
      text: TextSpan(
        text: expression,
        style: TextStyle(
          color: Colors.black.withOpacity(fadeOpacity.clamp(0.0, 1.0)),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    const paddingH = 4.0;
    const paddingV = 2.0;
    final tagWidth = textPainter.width + (paddingH * 2);
    final tagHeight = textPainter.height + (paddingV * 2);

    double tagLeft = maxX - tagWidth;
    if (tagLeft < 0) tagLeft = 0;
    double tagTop = minY - tagHeight;
    if (tagTop < 0) tagTop = minY;

    final tagRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(tagLeft, tagTop, tagWidth, tagHeight),
      const Radius.circular(3.0),
    );

    final tagBgPaint = Paint()
      ..color = Colors.white.withOpacity(fadeOpacity.clamp(0.0, 1.0))
      ..style = PaintingStyle.fill;

    canvas.drawRRect(tagRect, tagBgPaint);
    textPainter.paint(canvas, Offset(tagLeft + paddingH, tagTop + paddingV));
  }

  @override
  bool shouldRepaint(covariant FaceOverlayPainter oldDelegate) {
    return oldDelegate.showSkeleton != showSkeleton ||
        oldDelegate.facePoints != facePoints ||
        oldDelegate.expression != expression ||
        oldDelegate.fadeOpacity != fadeOpacity ||
        oldDelegate.mirror != mirror;
  }
}
