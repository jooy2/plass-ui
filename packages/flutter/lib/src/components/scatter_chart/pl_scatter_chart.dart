/// Two numbers per point, and whether they move together.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/internal/chart.dart';
import 'package:plass_ui/src/internal/chart_frame.dart';
import 'package:plass_ui/src/internal/date.dart';
import 'package:plass_ui/src/theme/theme.dart';
import 'package:plass_ui/src/types.dart';

/// How many series the palette can tell apart on a plot where any two marks may
/// end up side by side.
///
/// Measured against this library's own eight slots rather than assumed. A
/// scatter has no reading order, so every pair has to clear the colour-vision
/// check and not only the pairs that happen to touch — and run that way the
/// palette separates three. Taking the first three, the closest pair under
/// deuteranopia is ΔE 64 on the light sheet and 51 on the dark one; add the
/// fourth and those fall to 4.9 and 2.8, which is no difference at all.
const int _separableSeries = 3;

/// Nothing smaller than this, or a small-but-real value disappears.
const double _minBubble = 2;

/// What each mark is drawn as.
///
/// One enum where React takes `MarkShape | 'varied' | 'auto'`, because Dart has
/// no union to flatten: the two policies and the five shapes are the same
/// choice made once.
enum PlScatterShape {
  /// A circle while colour alone can carry identity, and a shape per series
  /// from the fourth on. The default.
  auto,

  /// A shape per series always, in the fixed order below. Reach for it when the
  /// chart will be printed or read in greyscale.
  varied,

  /// Every mark a circle.
  circle,

  /// Every mark a square.
  square,

  /// Every mark a triangle.
  triangle,

  /// Every mark a diamond.
  diamond,

  /// Every mark a cross.
  cross,
}

/// Two numbers per point, and whether they move together.
///
/// Both axes measure, which is what makes this the only chart in the library
/// with no categories: there is no column a mark belongs to and no order the
/// points could be shuffled out of. A point with a `z` is drawn as a bubble and
/// one without it as a dot, so a scatter and a bubble chart are the same widget
/// reading the same data — the third number is simply present or not.
///
/// `x` must be a number or a date. Text has no place on a number line, and a
/// chart of named things against one measure is a `PlBarChart`.
///
/// ```dart
/// PlScatterChart(
///   series: <PlassChartSeries>[
///     PlassChartSeries(name: 'Q1', data: readings),
///   ],
///   xAxis: const PlChartAxis(label: 'Spend'),
///   yAxis: const PlChartAxis(label: 'Revenue'),
/// )
/// ```
class PlScatterChart extends StatelessWidget {
  /// Creates a scatter chart.
  const PlScatterChart({
    required this.series,
    this.categories,
    this.shape = PlScatterShape.auto,
    this.pointRadius,
    this.maxRadius,
    this.xAxis = const PlChartAxis(),
    this.yAxis = const PlChartAxis(),
    this.reference = const <PlassChartReference>[],
    this.legend = const PlChartLegend(),
    this.tooltip = const PlChartTooltip(),
    this.height,
    this.format,
    this.semanticLabel,
    this.empty,
    this.size,
    super.key,
  });

  /// The data. Every point needs an `x`, or an index stands in for one.
  final List<PlassChartSeries> series;

  /// What the points sit against, when they do not carry their own `x`.
  final List<PlassChartCategory>? categories;

  /// What each mark is drawn as.
  final PlScatterShape shape;

  /// The radius of a mark with no `z`, in pixels. Falls back to the size
  /// ladder.
  final double? pointRadius;

  /// The radius of the largest bubble, in pixels. Everything else is scaled
  /// under it by area. Falls back to a twelfth of the chart's height.
  final double? maxRadius;

  /// The x axis, which measures here rather than naming.
  final PlChartAxis xAxis;

  /// The value axis.
  final PlChartAxis yAxis;

  /// Lines drawn across the plot at a value — a target, an average, a limit.
  ///
  /// Not data, and drawn as if they know it: dashed, in the muted ink, under
  /// the marks. They sit on the **value** axis, so one runs across a vertical
  /// chart and down a horizontal one. Each is written into the reading a screen
  /// reader is given with the chart.
  final List<PlassChartReference> reference;

  /// The legend.
  final PlChartLegend legend;

  /// The readout under the pointer.
  final PlChartTooltip tooltip;

  /// How tall the plot is.
  final double? height;

  /// How a value is written.
  final String Function(double value)? format;

  /// What the whole drawing is called.
  final String? semanticLabel;

  /// What is drawn when there is nothing to draw.
  final Widget? empty;

  /// Type scale, plot height and the default mark radius.
  final PlassSize? size;

  /// A number as every chart writes it: in the caller's [format], or compactly
  /// without one.
  String _write(double value) => format?.call(value) ?? compactNumber(value);

  /// A point's own x as a category: the one it carries, or the one at its
  /// place in [categories], or its place itself.
  PlassChartCategory _xOf(ChartValue value, int index) {
    final List<PlassChartCategory>? given = categories;

    return value.x ??
        (given != null && index < given.length
            ? given[index]
            : PlassChartCategory.number(index.toDouble()));
  }

  /// A point's x as the x axis writes it, for the card and the reading.
  ///
  /// A number goes through the axis' own `format` when it has one and is
  /// written compactly when it has not, as the ticks under it are, so `12345`
  /// is `12.3K` on the card and in the reading alike. Never through [format],
  /// which belongs to the y: a currency applied to an axis of years prints
  /// `$2,019`. A moment keeps the date every card writes.
  String _writeX(PlassChartCategory x, PlDateNames names) {
    final double? number = x.number;

    if (number == null) {
      return categoryText(x, names);
    }

    return xAxis.format?.call(number) ?? compactNumber(number);
  }

  @override
  Widget build(BuildContext context) {
    final PlassSize step = size ?? PlassTheme.sizeOf(context) ?? PlassSize.md;
    final double dot = pointRadius ?? markerRadii[step]!;
    final PlDateNames names = PlassTheme.defaultsOf(context).names ?? PlDateNames.english;

    // Unpacked once and closed over. The readout runs on every frame the
    // pointer moves, and unpacking the whole chart to answer "what is this one
    // dot" would be the series walked again per frame.
    final List<List<ChartValue>> values = toValues(series);

    /* How much room the biggest mark needs, which is also how big it is allowed
       to get. One number for both, and measured off the chart's *height* rather
       than off the laid-out plot, because the two would otherwise chase each
       other: the plot is only that size once the room has been taken out of it.
       The height is known before anything is measured, which breaks the loop
       and makes the reserve exactly the radius rather than a guess at it. */
    final double reserve = maxRadius ?? math.max(dot + 2, (height ?? plotHeights[step]!) / 12);

    /* Only the series taking a palette slot count against the ceiling: a caller
       who gave every series a colour of their own has already answered the
       question the ceiling exists to ask. */
    int palettes = 0;

    for (final PlassChartSeries one in series) {
      if (one.color == null) {
        palettes += 1;
      }
    }

    final bool varied =
        shape == PlScatterShape.varied ||
        (shape == PlScatterShape.auto && palettes > _separableSeries);

    // By its place in the list it was passed, exactly as the colour is, so
    // hiding a series from the legend cannot reshape the ones that are left.
    PlChartMarkShape shapeOf(int index) => varied
        ? markShapes[index % markShapes.length]
        : switch (shape) {
            PlScatterShape.square => PlChartMarkShape.square,
            PlScatterShape.triangle => PlChartMarkShape.triangle,
            PlScatterShape.diamond => PlChartMarkShape.diamond,
            PlScatterShape.cross => PlChartMarkShape.cross,
            _ => PlChartMarkShape.circle,
          };

    List<PlassChartMark> marks(PlassChartLayout layout) {
      final list = <PlassChartMark>[];

      /* One `z` scale for the whole chart rather than one per series, and taken
         over every series rather than the visible ones. Two bubbles the same
         size have to mean the same number wherever they are, and a size that
         changes when a legend is pressed is the same broken promise as a colour
         that does. */
      double biggest = 0;

      for (final List<ChartValue> one in layout.values) {
        for (final ChartValue value in one) {
          final double? z = value.z;

          if (value.value != null && z != null && !z.isNaN && !z.isInfinite) {
            biggest = math.max(biggest, z);
          }
        }
      }

      for (int i = 0; i < layout.values.length; i += 1) {
        if (!layout.visible[i]) {
          continue;
        }

        final List<ChartValue> one = layout.values[i];

        for (int at = 0; at < one.length; at += 1) {
          final double? y = one[at].value;

          if (y == null) {
            continue;
          }

          final double? x = pointX(one[at], at, categories);

          if (x == null) {
            continue;
          }

          // Off the plot when an axis is pinned short of it, and then not a mark
          // at all: drawn it would sit on the labels, and the pointer and the
          // arrow keys would stop on it there. The summary still reads it.
          if (!onAxis(layout.categoryScale?.fraction(x) ?? 0) ||
              !onAxis(layout.scale.fraction(y))) {
            continue;
          }

          list.add(
            PlassChartMark(
              series: i,
              index: at,
              centre: Offset(layout.categoryValuePx(x), layout.valuePx(y)),
              r: one[at].z == null ? dot : bubbleRadius(one[at].z!, biggest, reserve, _minBubble),
            ),
          );
        }
      }

      return list;
    }

    return PlassCartesianChart(
      series: series,
      categories: categories,
      xScale: PlassChartAxisScale.value,
      xAxis: xAxis,
      yAxis: yAxis,
      reference: reference,
      legend: legend,
      tooltip: tooltip,
      height: height,
      format: format,
      semanticLabel: semanticLabel,
      empty: empty,
      size: size,
      marks: marks,
      markInset: reserve,
      // Neither axis is forced to zero. What a position encodes is a *place*,
      // so cropping a scale slides every mark by the same amount and the shape
      // of the cloud — which is the whole of what a scatter says — survives. A
      // bar's length is the case where that is not true, and this is not one.
      includeZero: false,
      swatch: (int index, Color color) => SizedBox(
        width: 10,
        height: 10,
        child: CustomPaint(painter: _SwatchPainter(shapeOf(index), color)),
      ),
      // A card headed by the point's own x, over its series and its y, with a
      // bubble's z after the y in brackets, as the React card is and as every
      // other card is shaped: on a plot with two value axes the x is data
      // rather than a heading the marks were filed under, but it is still where
      // the point is.
      markHeading: (PlassChartMark mark) =>
          _writeX(_xOf(values[mark.series][mark.index], mark.index), names),
      // A series with no name has nothing beside its swatch, as on the React
      // card.
      markName: (PlassChartMark mark) => series[mark.series].name,
      markReadout: (PlassChartMark mark) {
        final ChartValue value = values[mark.series][mark.index];
        final double? z = value.z;

        // A point's own label wins over its y, as it does on every other card,
        // and stands in for the y alone: a bubble's z still follows it in
        // brackets, as it follows a written y.
        final String said = value.label ?? _write(value.value ?? 0);

        return z == null ? said : '$said (${_write(z)})';
      },
      semanticValue: (List<bool> visible) => _summary(values, visible, names),
      paint: (Canvas canvas, PlassChartLayout layout) => _paint(canvas, layout, shapeOf),
    );
  }

  /// What one point is worth in the text handed over in place of the drawing.
  ///
  /// Its x as the card heads it, and nothing for an x that is not on the plot,
  /// then its y, or its own label in place of the y as on the card.
  String _readout(ChartValue value, int index, PlDateNames names) {
    final bool placed = pointX(value, index, categories) != null;
    final String x = placed ? '${_writeX(_xOf(value, index), names)}, ' : '';
    final String pair = '$x${value.label ?? _write(value.value ?? 0)}';

    return value.z == null ? pair : '$pair (${_write(value.z!)})';
  }

  /// Every point, because a cloud has no "where it ended up".
  String _summary(List<List<ChartValue>> values, List<bool> visible, PlDateNames names) {
    final parts = <String>[];

    for (int i = 0; i < values.length; i += 1) {
      if (!visible[i]) {
        continue;
      }

      final name = series[i].name ?? '${i + 1}';
      final points = <String>[];

      for (int at = 0; at < values[i].length; at += 1) {
        if (values[i][at].value == null) {
          continue;
        }

        points.add(_readout(values[i][at], at, names));
      }

      parts.add('$name: ${points.join('; ')}');
    }

    return parts.join('. ');
  }

  /// The marks, painted largest first.
  ///
  /// Which is the whole of what keeps a bubble chart readable: a small bubble
  /// sitting inside a big one is invisible if the big one is drawn on top of
  /// it, and the usual fix — dropping every fill to half alpha — would undo the
  /// contrast the palette was solved for. Paint order costs nothing and takes
  /// nothing away.
  void _paint(Canvas canvas, PlassChartLayout layout, PlChartMarkShape Function(int) shapeOf) {
    final List<PlassChartMark> painted = List<PlassChartMark>.from(layout.marks)
      ..sort((PlassChartMark a, PlassChartMark b) => b.r.compareTo(a.r));

    for (final PlassChartMark mark in painted) {
      final ChartValue value = layout.values[mark.series][mark.index];
      // A pixel bigger under the crosshair, grown and shrunk over the house
      // duration as the React mark's `scale` is. Only the size eases: where
      // the mark stands is data, and moves at once.
      final double r = mark.r > 0 ? mark.r + layout.markLit(mark) : mark.r;
      final Path path = markPath(shapeOf(mark.series), mark.centre.dx, mark.centre.dy, r);
      // The React `scale` grows the ring with the mark, so it widens by the
      // ratio the radius grew by.
      final double gap = mark.r > 0 ? markGap * r / mark.r : markGap;
      final double alpha = layout.seriesOpacity(mark.series);

      // A faded mark is drawn whole into a layer and the layer is faded, as the
      // React `opacity` fades the fill and the ring together. Faded one by one,
      // the dot would show through the ring where the ring lies over it. A mark
      // at full strength needs no layer.
      if (alpha < 1) {
        canvas.saveLayer(
          // A mitred corner reaches twice the ring's width past the path.
          path.getBounds().inflate(gap * 2),
          Paint()..color = const Color(0xFF000000).withValues(alpha: alpha),
        );
      }

      // The ring is the surface showing through, not a stroke drawn around the
      // mark — which is what keeps two overlapping dots two dots. It is stroked
      // over the fill, as the React mark's is, so its inner half covers the
      // edge of the fill: the colour shows to half the ring's width inside the
      // mark's radius, and the ring runs to half its width outside it. The fill
      // keeps the alpha its colour was given, as the React mark's does; a fade
      // is the layer's, on top of it.
      canvas
        ..drawPath(path, Paint()..color = value.color ?? layout.colors[mark.series])
        ..drawPath(
          path,
          Paint()
            ..color = layout.tokens.surface
            ..style = PaintingStyle.stroke
            ..strokeWidth = gap,
        );

      if (alpha < 1) {
        canvas.restore();
      }
    }
  }
}

/// One mark's shape, drawn small enough to sit beside a word.
class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.shape, this.color);

  final PlChartMarkShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      markPath(shape, size.width / 2, size.height / 2, size.width * 0.4),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.shape != shape || old.color != color;
}
