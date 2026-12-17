/// The mark inside a ticked box: a `PlCheckbox`'s, and the box a `PlSelect`
/// row draws with `PlSelectIndicator.checkbox`. One painter, so the two cannot
/// drift.
library;

import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

/// The mark is drawn at 70% of the box, so it never touches the corners.
const double plassTickMarkFraction = 0.7;

/// The tick, or the dash that stands for "some of them".
///
/// Both are drawn in the same 12-unit box the React package's SVGs use, at the
/// same weight — a dash a quarter-point lighter than the tick beside it in a
/// tree of checkboxes reads as two controls.
///
/// [drawn] is how much of the stroke has been laid down, from nothing at 0 to
/// the whole mark at 1. The React build spends a `stroke-dashoffset` on the
/// same effect; here the path is measured and cut, which is the same statement
/// in the medium that has `PathMetric`.
class PlassTickPainter extends CustomPainter {
  /// Draws a tick, or with [dash] a dash, laid down as far as [drawn].
  const PlassTickPainter({required this.color, required this.dash, required this.drawn});

  /// The ink of the stroke.
  final Color color;

  /// Whether this is the dash that stands for "some of them" rather than the tick.
  final bool dash;

  /// How much of the stroke has been laid down, from 0 to 1.
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawn <= 0) {
      return;
    }

    final path = Path();

    if (dash) {
      path
        ..moveTo(2.5, 6)
        ..lineTo(9.5, 6);
    } else {
      path
        ..moveTo(2, 6.2)
        ..lineTo(4.6, 8.8)
        ..lineTo(10, 3.4);
    }

    canvas
      ..save()
      ..scale(size.shortestSide / 12)
      ..drawPath(
        drawn >= 1 ? path : _upTo(path, drawn),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      )
      ..restore();
  }

  /// The leading [fraction] of [path], measured along the path rather than
  /// across the box — so the tick's short leg and its long one are laid down at
  /// the same speed rather than in the same time.
  static Path _upTo(Path path, double fraction) {
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (double sum, PathMetric m) => sum + m.length);
    final cut = Path();
    double remaining = total * fraction;

    for (final PathMetric metric in metrics) {
      if (remaining <= 0) {
        break;
      }

      cut.addPath(
        metric.extractPath(0, remaining < metric.length ? remaining : metric.length),
        Offset.zero,
      );
      remaining -= metric.length;
    }

    return cut;
  }

  @override
  bool shouldRepaint(PlassTickPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.dash != dash || oldDelegate.drawn != drawn;
  }
}
