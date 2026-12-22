// What a chart draws where an axis stops.
//
// A caller can pin either end of an axis, and a reference line can lie past the
// data, so what is drawn and what the axis holds are two separate questions.
import 'package:flutter/semantics.dart';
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

/// The y of every gridline, top one first.
List<double> _grid(RecordingCanvas canvas) {
  return <double>[
    for (final (Offset from, Offset to, Paint _) in canvas.lines)
      if (from.dy == to.dy) from.dy,
  ]..sort();
}

String _said(WidgetTester tester) {
  final SemanticsNode node = tester.getSemantics(find.bySemanticsLabel('Chart'));

  return node.value;
}

Future<void> _pump(WidgetTester tester, Widget chart) async {
  tester.view.physicalSize = const Size(600, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(host(chart, width: 500));
  await tester.pumpAndSettle();
}

const List<PlassChartCategory> _months = <PlassChartCategory>[
  PlassChartCategory.text('Jan'),
  PlassChartCategory.text('Feb'),
  PlassChartCategory.text('Mar'),
];

const List<PlassChartSeries> _web = <PlassChartSeries>[
  PlassChartSeries(
    name: 'Web',
    data: <PlassChartDatum>[PlassChartDatum(10), PlassChartDatum(20), PlassChartDatum(30)],
  ),
];

void main() {
  testWidgets('draws an axis pinned the wrong way round', (WidgetTester tester) async {
    await _pump(
      tester,
      const PlLineChart(categories: _months, series: _web, yAxis: PlChartAxis(min: 100, max: 0)),
    );

    expect(tester.takeException(), isNull);
    expect(_grid(_paint(tester, find.byType(PlLineChart))).toSet().length, greaterThan(3));
  });

  testWidgets('stacks a negative value to full as no share and reads its number', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const PlBarChart(
        stacking: PlBarStacking.full,
        categories: <PlassChartCategory>[PlassChartCategory.text('Q1')],
        series: <PlassChartSeries>[
          PlassChartSeries(name: 'New', data: <PlassChartDatum>[PlassChartDatum(30)]),
          PlassChartSeries(name: 'Lost', data: <PlassChartDatum>[PlassChartDatum(-20)]),
        ],
        yAxis: PlChartAxis(label: 'Share'),
      ),
    );

    final RecordingCanvas canvas = _paint(tester, find.byType(PlBarChart));
    final List<double> grid = _grid(canvas);

    expect(canvas.paths, hasLength(1));
    expect(canvas.paths.single.getBounds().height, closeTo(grid.last - grid.first, 0.5));
    // The axis measures shares there and the reading does not.
    expect(_said(tester), 'New: Q1 30. Lost: Q1 -20');
  });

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
