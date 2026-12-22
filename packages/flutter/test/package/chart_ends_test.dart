// What a chart draws where an axis stops.
//
// A caller can pin either end of an axis, and a reference line can lie past the
// data, so what is drawn and what the axis holds are two separate questions.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import '../support/canvas.dart';
import '../support/host.dart';

/// What the chart's own painters draw, as they stand now.
RecordingCanvas _paint(WidgetTester tester, Finder chart) {
  final RecordingCanvas canvas = RecordingCanvas();

  for (final Element element
      in find.descendant(of: chart, matching: find.byType(CustomPaint)).evaluate()) {
    final CustomPaint paint = element.widget as CustomPaint;
    final RenderBox box = element.renderObject! as RenderBox;

    paint.painter?.paint(canvas, box.size);
  }

  return canvas;
}

Future<void> _pump(WidgetTester tester, Widget chart) async {
  tester.view.physicalSize = const Size(600, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(host(chart, width: 500));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('draws a pie of one slice as a whole circle', (WidgetTester tester) async {
    await _pump(
      tester,
      const PlPieChart(data: <PlassChartDatum>[PlassChartDatum(10)], padAngle: 40),
    );

    final RecordingCanvas canvas = _paint(tester, find.byType(PlPieChart));
    final Path slice = canvas.paths.first;
    final Rect box = slice.getBounds();

    // Straight up from the middle is where the two ends of the slice meet.
    expect(slice.contains(Offset(box.center.dx, box.top + 3)), isTrue);
  });
}
