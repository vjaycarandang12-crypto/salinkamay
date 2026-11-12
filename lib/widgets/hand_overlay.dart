import 'dart:collection';
import 'dart:math' as math;
import 'package:flutter/material.dart';

// Fingertip landmarks: thumb, index, middle, ring, pinky.
const List<int> _tips = [4, 8, 12, 16, 20];

const List<List<int>> _bones = [
  [0, 1], [1, 2], [2, 3], [3, 4],
  [0, 5], [5, 6], [6, 7], [7, 8],
  [5, 9], [9, 10], [10, 11], [11, 12],
  [9, 13], [13, 14], [14, 15], [15, 16],
  [13, 17], [17, 18], [18, 19], [19, 20],
  [0, 17],
];

class _Pt {
  final Offset pt;
  final int ms;

  _Pt(this.pt, this.ms);
}

/// hands: up to 2 hands, each with 21 NORMALIZED (0..1) landmarks.
/// show: the showSkeleton toggle. When false nothing is drawn and history is cleared.
class HandOverlay extends StatefulWidget {
  final List<List<Offset>> hands;
  final bool show;
  final int historyLength;
  final int trailMs;
  final bool mirror; // set true for front camera if the overlay is flipped

  const HandOverlay({
    super.key,
    required this.hands,
    this.show = true,
    this.historyLength = 18,
    this.trailMs = 1000,
    this.mirror = false,
  });

  @override
  State<HandOverlay> createState() => _HandOverlayState();
}

class _HandOverlayState extends State<HandOverlay> {
  final List<Map<int, List<_Pt>>> _hist = [{}, {}];

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void didUpdateWidget(HandOverlay old) {
    super.didUpdateWidget(old);
    _update();
  }

  void _update() {
    if (!widget.show) {
      for (final map in _hist) {
        map.clear();
      }
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;

    for (var h = 0; h < 2; h++) {
      if (h < widget.hands.length && widget.hands[h].length == 21) {
        final hand = widget.hands[h];
        for (final tipIdx in _tips) {
          final list = _hist[h].putIfAbsent(tipIdx, () => []);
          list.add(_Pt(hand[tipIdx], nowMs));

          list.removeWhere((p) => nowMs - p.ms > widget.trailMs);
          while (list.length > widget.historyLength) {
            list.removeAt(0);
          }
        }
      } else {
        _hist[h].clear(); // hand disappeared
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasData = _hist.any((map) => map.values.any((list) => list.isNotEmpty));
    if (!widget.show || (!hasData && widget.hands.isEmpty)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _HandPainter(
          hist: _hist,
          hands: widget.hands,
          mirror: widget.mirror,
          trailMs: widget.trailMs,
        ),
      ),
    );
  }
}

class _HandPainter extends CustomPainter {
  final List<Map<int, List<_Pt>>> hist;
  final List<List<Offset>> hands;
  final bool mirror;
  final int trailMs;

  _HandPainter({
    required this.hist,
    required this.hands,
    required this.mirror,
    required this.trailMs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    Offset p(Offset o) => Offset(
          (mirror ? 1 - o.dx : o.dx) * size.width,
          o.dy * size.height,
        );

    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // 1. Draw fingertip trails (short segments with smooth quadratic curves, faded alpha, tapered width)
    for (int h = 0; h < hist.length; h++) {
      final tipMap = hist[h];
      if (tipMap.isEmpty) continue;

      for (final tipIdx in _tips) {
        final pts = tipMap[tipIdx];
        if (pts == null || pts.length < 2) continue;

        // Filter valid points within trailMs
        final valid = pts.where((pt) => nowMs - pt.ms <= trailMs).toList();
        final n = valid.length;
        if (n < 2) continue;

        final screenPoints = valid.map((pt) => p(pt.pt)).toList();

        if (n == 2) {
          final age = ((nowMs - valid[1].ms) / trailMs).clamp(0.0, 1.0);
          final alpha = math.pow(1.0 - age, 1.5).toDouble();
          if (alpha >= 0.03) {
            final width = 1.0 + 3.0 * (1.0 - age);
            final paint = Paint()
              ..color = Colors.white.withOpacity(alpha.clamp(0.0, 1.0))
              ..style = PaintingStyle.stroke
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round;

            final path = Path()
              ..moveTo(screenPoints[0].dx, screenPoints[0].dy)
              ..lineTo(screenPoints[1].dx, screenPoints[1].dy);

            canvas.drawPath(path, paint);
          }
        } else {
          // Compute midpoints between consecutive points for smooth quadratic curve
          final midpoints = <Offset>[];
          for (int i = 0; i < n - 1; i++) {
            midpoints.add(Offset(
              (screenPoints[i].dx + screenPoints[i + 1].dx) / 2,
              (screenPoints[i].dy + screenPoints[i + 1].dy) / 2,
            ));
          }

          final numSegments = n - 1;
          for (int k = 0; k < numSegments; k++) {
            final segTime = valid[k + 1].ms; // timestamp at end of segment
            final age = ((nowMs - segTime) / trailMs).clamp(0.0, 1.0);
            final alpha = math.pow(1.0 - age, 1.5).toDouble();

            if (alpha < 0.03) continue;

            final width = 1.0 + 3.0 * (1.0 - age);

            final paint = Paint()
              ..color = Colors.white.withOpacity(alpha.clamp(0.0, 1.0))
              ..style = PaintingStyle.stroke
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round;

            final segmentPath = Path();
            if (k == 0) {
              segmentPath.moveTo(screenPoints[0].dx, screenPoints[0].dy);
              segmentPath.lineTo(midpoints[0].dx, midpoints[0].dy);
            } else if (k == numSegments - 1) {
              segmentPath.moveTo(midpoints[k - 1].dx, midpoints[k - 1].dy);
              segmentPath.lineTo(screenPoints[n - 1].dx, screenPoints[n - 1].dy);
            } else {
              segmentPath.moveTo(midpoints[k - 1].dx, midpoints[k - 1].dy);
              segmentPath.quadraticBezierTo(
                screenPoints[k].dx,
                screenPoints[k].dy,
                midpoints[k].dx,
                midpoints[k].dy,
              );
            }

            canvas.drawPath(segmentPath, paint);
          }
        }
      }
    }

    // 2. Skeleton & dots from latest frame of hands
    final bonePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final dotPaint = Paint()..color = const Color(0xFF1E88E5);

    for (final hand in hands) {
      if (hand.length != 21) continue;

      for (final b in _bones) {
        canvas.drawLine(p(hand[b[0]]), p(hand[b[1]]), bonePaint);
      }
      for (final pt in hand) {
        canvas.drawCircle(p(pt), 5, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HandPainter old) => true;
}
