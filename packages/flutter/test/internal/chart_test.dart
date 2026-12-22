/// The arithmetic every chart is built out of.
///
/// `internal/chart.dart` knows nothing about a `Canvas` — it is scales, paths
/// and estimates — and that is exactly why it is tested here rather than
/// through a rendered chart. A flat series, an empty range and a gap in the
/// middle of a line are one call each; reaching the same cases through a widget
/// means laying a chart out and reading the answer back off a `Path`.
///
/// The rules asserted hardest are the load-bearing ones: a gap is never a zero,
/// a series' colour follows its index in the list it was passed, and the
/// palette is handed out in order.
library;

import 'dart:ui' show Color, Offset, Path, PathMetric, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';
import 'package:plass_ui/src/internal/chart.dart';

const List<Color> _palette = <Color>[Color(0xFF000001), Color(0xFF000002), Color(0xFF000003)];

void main() {
  group('barLabelRoom', () {
    test('is as wide as the widest value it will write, and the gap before it', () {
      const series = <PlassChartSeries>[
        PlassChartSeries(data: <PlassChartDatum>[PlassChartDatum(1), PlassChartDatum.gap()]),
      ];

      expect(
        barLabelRoom(series, (double value) => 'wide label', 10),
        textWidth('wide label', 10) + 5,
      );
    });

    test('is the gap alone with nothing to write', () {
      expect(barLabelRoom(const <PlassChartSeries>[], (double value) => '', 10), 5);
    });
  });

  group('logScale', () {
    test('steps by multiplying, so equal lengths are equal ratios', () {
      final LogScale scale = logScale(const ChartExtent(1, 1000));

      // The gap from 1 to 10 is the gap from 100 to 1,000.
      expect(
        scale.fraction(10) - scale.fraction(1),
        closeTo(scale.fraction(1000) - scale.fraction(100), 1e-9),
      );
      expect(scale.fraction(1), closeTo(0, 1e-9));
      expect(scale.fraction(1000), closeTo(1, 1e-9));
    });

    test('labels the powers of ten, and their 2 and 5 over a short span', () {
      expect(logScale(const ChartExtent(1, 100000)).ticks, contains(1000.0));
      expect(logScale(const ChartExtent(1, 10)).ticks, <double>[1, 2, 5, 10]);
    });

    test('has no zero to put a value on, so it floors and draws it there', () {
      final LogScale scale = logScale(const ChartExtent(0, 1000));

      expect(scale.min, 1);
      expect(scale.fraction(0), 0);
      expect(scale.fraction(-50), 0);
    });

    test('never returns a fraction outside the plot', () {
      final LogScale scale = logScale(const ChartExtent(10, 100));

      expect(scale.fraction(1e9), 1);
      expect(scale.fraction(1e-9), 0);
    });
  });

  group('toValue', () {
    test('reads a bare number', () {
      expect(toValue(const PlassChartDatum(12)).value, 12);
    });

    test('reads a gap as a gap and never as a zero', () {
      expect(toValue(const PlassChartDatum.gap()).value, isNull);
      expect(toValue(const PlassChartDatum(null)).value, isNull);
    });

    test('folds a NaN and an infinity into the same gap', () {
      expect(toValue(PlassChartDatum(double.nan)).value, isNull);
      expect(toValue(const PlassChartDatum(double.infinity)).value, isNull);
    });

    test('reads a point, and everything on it', () {
      final ChartValue value = toValue(
        PlassChartDatum.point(
          PlassChartPoint(
            y: 3,
            x: const PlassChartCategory.text('Jan'),
            z: 9,
            color: const Color(0xFFAABBCC),
            label: 'January',
          ),
        ),
      );

      expect(value.value, 3);
      expect(value.x, const PlassChartCategory.text('Jan'));
      expect(value.z, 9);
      expect(value.color, const Color(0xFFAABBCC));
      expect(value.label, 'January');
    });
  });

  group('seriesColor', () {
    test('hands the palette out in the order it is written', () {
      expect(seriesColor(null, 0, _palette), _palette[0]);
      expect(seriesColor(null, 1, _palette), _palette[1]);
      expect(seriesColor(null, 2, _palette), _palette[2]);
    });

    test('follows the index rather than the visible position', () {
      // A legend that hid series two must not repaint series three.
      expect(seriesColor(null, 2, _palette), _palette[2]);
    });

    test('wraps past the end rather than running out', () {
      expect(seriesColor(null, 3, _palette), _palette[0]);
    });

    test('lets a series name its own', () {
      expect(seriesColor(const Color(0xFF123456), 1, _palette), const Color(0xFF123456));
    });
  });

  group('dimmedByHover', () {
    test('fades the others while an entry that is on the plot is pointed at', () {
      expect(dimmedByHover(0, 1, <bool>[true, true, true]), isTrue);
      expect(dimmedByHover(0, 0, <bool>[true, true, true]), isFalse);
    });

    test('fades nothing while the entry pointed at is switched off', () {
      // Otherwise the whole chart goes grey to make room for a series that is
      // not drawn, which reads as the picture breaking.
      expect(dimmedByHover(0, 1, <bool>[false, true, true]), isFalse);
      expect(dimmedByHover(2, 0, <bool>[true, true, false]), isFalse);
    });

    test('fades nothing while no entry is pointed at', () {
      expect(dimmedByHover(null, 1, <bool>[true, true]), isFalse);
    });
  });

  group('labelledPoints', () {
    List<bool> read(List<double?> values, PlassChartValueLabels which) {
      final bool Function(int) labelled = labelledPoints(<ChartValue>[
        for (final double? value in values) ChartValue(value: value),
      ], which);

      return <bool>[for (int i = 0; i < values.length; i += 1) labelled(i)];
    }

    test('names the last point that is there rather than the last slot', () {
      expect(read(<double?>[10, 20, null], PlassChartValueLabels.last), <bool>[false, true, false]);
    });

    test('names the high and the low, and nothing in a series of gaps', () {
      expect(read(<double?>[5, 30, null, 2], PlassChartValueLabels.extremes), <bool>[
        false,
        true,
        false,
        true,
      ]);
      expect(read(<double?>[null, null], PlassChartValueLabels.extremes), <bool>[false, false]);
    });

    test('names every point with all and none with none', () {
      expect(read(<double?>[1, 2], PlassChartValueLabels.all), <bool>[true, true]);
      expect(read(<double?>[1, 2], PlassChartValueLabels.none), <bool>[false, false]);
    });
  });

  group('extentOf', () {
    List<List<ChartValue>> unpack(List<List<double?>> rows) {
      return rows
          .map((List<double?> row) => row.map((double? v) => ChartValue(value: v)).toList())
          .toList();
    }

    test('spans the values it was given', () {
      final ChartExtent? extent = extentOf(
        unpack(<List<double?>>[
          <double?>[1, 5, 3],
        ]),
        stacked: false,
      );

      expect(extent!.min, 1);
      expect(extent.max, 5);
    });

    test('skips the gaps rather than counting them as zero', () {
      final ChartExtent? extent = extentOf(
        unpack(<List<double?>>[
          <double?>[4, null, 6],
        ]),
        stacked: false,
      );

      expect(extent!.min, 4);
    });

    test('measures the totals when it is stacked', () {
      final ChartExtent? extent = extentOf(
        unpack(<List<double?>>[
          <double?>[2, 3],
          <double?>[4, 1],
        ]),
        stacked: true,
      );

      expect(extent!.max, 6);
    });

    test('accumulates the two arms apart, so a negative does not shorten a positive', () {
      final ChartExtent? extent = extentOf(
        unpack(<List<double?>>[
          <double?>[5],
          <double?>[-3],
        ]),
        stacked: true,
      );

      expect(extent!.min, -3);
      expect(extent.max, 5);
    });

    test('has no extent at all when everything is a gap', () {
      expect(
        extentOf(
          unpack(<List<double?>>[
            <double?>[null, null],
          ]),
          stacked: false,
        ),
        isNull,
      );
    });
  });

  group('valueScale', () {
    test('rounds the ends outward to a clean number', () {
      final ValueScale scale = valueScale(const ChartExtent(0, 4830));

      expect(scale.max, 5000);
      expect(scale.ticks.first, 0);
      expect(scale.ticks.last, 5000);
    });

    test('keeps zero in range unless it is told not to', () {
      expect(valueScale(const ChartExtent(98, 99)).min, 0);
      expect(valueScale(const ChartExtent(98, 99), includeZero: false).min, lessThan(98.1));
    });

    test('opens a band around a flat series rather than dividing by zero', () {
      final ValueScale scale = valueScale(const ChartExtent(7, 7), includeZero: false);

      expect(scale.min, lessThan(7));
      expect(scale.max, greaterThan(7));
    });

    test('opens a flat series only on the side the caller left free', () {
      final ValueScale above = valueScale(const ChartExtent(0, 0), min: 0);

      expect(above.min, 0);
      expect(above.max, greaterThan(0));
      // The same ticks the React build gives: the step is read off the band
      // that was opened, not off one opened on both sides and then cut.
      expect(above.ticks, <double>[0, 0.2, 0.4, 0.6, 0.8, 1]);

      final ValueScale below = valueScale(const ChartExtent(40, 40), max: 40, includeZero: false);

      expect(below.max, 40);
      expect(below.min, lessThan(40));
    });

    test('lands on both ends when the caller pinned them', () {
      final ValueScale scale = valueScale(null, min: 99.5, max: 100);

      expect(scale.min, 99.5);
      expect(scale.max, 100);
      expect(scale.ticks.last, 100);
    });

    test('gives a fraction of nought at the bottom and one at the top', () {
      final ValueScale scale = valueScale(const ChartExtent(0, 100), min: 0, max: 100);

      expect(scale.fraction(0), 0);
      expect(scale.fraction(100), 1);
      expect(scale.fraction(50), 0.5);
    });

    test('writes no tick as 0.30000000000000004', () {
      final ValueScale scale = valueScale(const ChartExtent(0, 0.5));

      for (final double tick in scale.ticks) {
        expect(tick.toString().length, lessThan(6));
      }
    });
  });

  group('stackToFull', () {
    test('renormalises each category to a hundred and keeps the value as a label', () {
      final List<PlassChartSeries> full = stackToFull(const <PlassChartSeries>[
        PlassChartSeries(
          name: 'Direct',
          data: <PlassChartDatum>[PlassChartDatum(30), PlassChartDatum.gap()],
        ),
        PlassChartSeries(
          name: 'Search',
          data: <PlassChartDatum>[PlassChartDatum(90), PlassChartDatum(5)],
        ),
      ], (double value) => 'wrote $value');

      final List<List<ChartValue>> values = toValues(full);

      expect(values[0][0].value, closeTo(25, 0.0001));
      expect(values[1][0].value, closeTo(75, 0.0001));
      // The number the caller passed survives as the label, so a tooltip is
      // not left with percentages alone.
      expect(values[1][0].label, 'wrote 90.0');
      // A gap is still a gap rather than a nought per cent.
      expect(values[0][1].value, isNull);
    });

    test('draws nothing rather than dividing by a category that adds up to nothing', () {
      final List<PlassChartSeries> full = stackToFull(const <PlassChartSeries>[
        PlassChartSeries(data: <PlassChartDatum>[PlassChartDatum(0)]),
      ], (double value) => '$value');

      expect(toValues(full)[0][0].value, 0);
    });
  });

  group('squarify', () {
    test('keeps tiles of the same value in the order they were given', () {
      // Forty and not four: Dart sorts a short list by insertion, which is
      // stable anyway, and reaches for a quicksort past thirty-two. A tile
      // that changes places takes another one's colour, and the React build
      // never does, because a JavaScript sort is required to be stable.
      final List<TreemapTile> tiles = squarify(List<double>.filled(40, 1), 400, 300);

      expect(
        tiles.map((TreemapTile tile) => tile.index).toList(),
        List<int>.generate(40, (int index) => index),
      );
    });

    test('still lays the largest tile first', () {
      final List<TreemapTile> tiles = squarify(<double>[1, 5, 3], 400, 300);

      expect(tiles.first.index, 1);
    });
  });

  group('the ends a caller pins', () {
    test('change round when they are in the wrong order', () {
      final ValueScale scale = valueScale(const ChartExtent(0, 60), min: 100, max: 0);

      expect(scale.min, 0);
      expect(scale.max, 100);
      expect(scale.ticks, <double>[0, 20, 40, 60, 80, 100]);

      final LogScale decades = logScale(const ChartExtent(1, 60), min: 1000, max: 1);

      expect(decades.min, 1);
      expect(decades.max, 1000);

      final double from = DateTime(2026).millisecondsSinceEpoch.toDouble();
      final double to = DateTime(2026, 6).millisecondsSinceEpoch.toDouble();
      final TimeScale dates = timeScale(ChartExtent(from, to), min: to, max: from);

      expect(dates.min, from);
      expect(dates.max, to);
      expect(dates.ticks.length, greaterThan(2));
    });

    test('open the axis when one is past all of the data', () {
      final ValueScale above = valueScale(const ChartExtent(0, 50), min: 100);

      expect(above.min, 100);
      expect(above.max, greaterThan(100));
      expect(above.ticks.length, greaterThan(2));

      final ValueScale below = valueScale(const ChartExtent(40, 50), max: -10);

      expect(below.max, -10);
      expect(below.min, lessThan(-10));
      expect(below.ticks.length, greaterThan(2));

      final LogScale decades = logScale(const ChartExtent(1000, 5000), max: 10);

      expect(decades.min, closeTo(0.01, 1e-12));
      expect(decades.max, 10);

      const double day = 24 * 60 * 60 * 1000;
      final double start = DateTime(2026, 3).millisecondsSinceEpoch.toDouble();
      final TimeScale later = timeScale(
        ChartExtent(start - 90 * day, start - 30 * day),
        min: start,
      );
      final TimeScale earlier = timeScale(
        ChartExtent(start + 30 * day, start + 90 * day),
        max: start,
      );

      expect(later.min, start);
      expect(later.max, greaterThanOrEqualTo(start + day));
      expect(earlier.max, start);
      expect(earlier.min, lessThanOrEqualTo(start - day));
    });

    test('are nobody\'s when they are no number', () {
      final ValueScale scale = valueScale(
        const ChartExtent(0, 60),
        min: double.nan,
        max: double.infinity,
      );

      expect(scale.min, 0);
      expect(scale.max, 60);
    });

    test('start a log axis on the power of ten they are given', () {
      for (int exponent = -9; exponent <= 14; exponent += 1) {
        final double low = double.parse('1e$exponent');
        final LogScale scale = logScale(ChartExtent(low, double.parse('1e${exponent + 1}')));

        expect(scale.min / low, closeTo(1, 1e-9));
        expect(scale.max / low, closeTo(10, 1e-9));
      }
    });
  });

  group('extentWith', () {
    test('stretches the axis to a line outside the data', () {
      final ChartExtent? extent = extentWith(const ChartExtent(10, 60), const <PlassChartReference>[
        PlassChartReference(value: 100),
        PlassChartReference(value: -5),
      ]);

      expect(extent!.min, -5);
      expect(extent.max, 100);
    });

    test('leaves out a line that has no place on the axis', () {
      final ChartExtent? extent = extentWith(const ChartExtent(10, 60), const <PlassChartReference>[
        PlassChartReference(value: double.nan),
        PlassChartReference(value: 0),
      ], positive: true);

      expect(extent!.min, 10);
      expect(extent.max, 60);
      expect(extentWith(null, const <PlassChartReference>[PlassChartReference(value: 1)]), isNull);
    });
  });

  group('stackToFull', () {
    test('counts a negative value as no share and keeps its number', () {
      final List<List<ChartValue>> shares = toValues(
        stackToFull(const <PlassChartSeries>[
          PlassChartSeries(data: <PlassChartDatum>[PlassChartDatum(30), PlassChartDatum(10)]),
          PlassChartSeries(data: <PlassChartDatum>[PlassChartDatum(-20), PlassChartDatum(30)]),
        ], (double value) => value.toStringAsFixed(0)),
      );

      expect(shares[0].map((ChartValue one) => one.value), <double>[100, 25]);
      expect(shares[1].map((ChartValue one) => one.value), <double>[0, 75]);
      expect(shares[1].first.label, '-20');
    });
  });

  group('rampStep', () {
    test('lands two values the same way from the middle on mirrored steps', () {
      for (double value = 0; value <= 8; value += 1) {
        final int above = rampStep(value, -8, 8, PlChartScaleKind.diverging);
        final int below = rampStep(-value, -8, 8, PlChartScaleKind.diverging);

        expect(above - 2, 2 - below);
      }

      // A tie goes away from the neutral.
      expect(rampStep(2, -8, 8, PlChartScaleKind.diverging), 3);
      expect(rampStep(-2, -8, 8, PlChartScaleKind.diverging), 1);
    });
  });

  group('tickNumbers', () {
    test('writes every tick as the number it is', () {
      expect(tickNumbers(<double>[0, 0.001, 0.002]), <String>['0', '0.001', '0.002']);
      expect(tickNumbers(<double>[0, 0.025, 0.05]), <String>['0', '0.025', '0.05']);
      expect(tickNumbers(<double>[10000, 10002, 10004]), <String>['10,000', '10,002', '10,004']);
      expect(tickNumbers(<double>[0, 20000, 40000]), <String>['0', '20K', '40K']);
    });

    test('writes no tick as a negative zero', () {
      final ValueScale scale = valueScale(
        const ChartExtent(0, 0),
        min: -0.7,
        max: 0.3,
        tickCount: 10,
      );

      expect(scale.ticks, hasLength(11));
      expect(tickNumbers(scale.ticks), contains('0'));
    });
  });

  group('compactNumber', () {
    test('keeps two digits of a value too small for two decimals', () {
      expect(compactNumber(0.0042), '0.0042');
      expect(compactNumber(-0.00156), '-0.0016');
      expect(compactNumber(0.015), anyOf('0.01', '0.02'));
    });

    test('writes the same figures the React default writes', () {
      // Every one of these is what `Intl` with `notation: 'compact'` and one
      // decimal place gives in `en-US`, which is the React default.
      expect(compactNumber(0), '0');
      expect(compactNumber(1.5), '1.5');
      expect(compactNumber(999), '999');
      expect(compactNumber(9999), '9,999');
      expect(compactNumber(10000), '10K');
      expect(compactNumber(12345), '12.3K');
      expect(compactNumber(48300), '48.3K');
      expect(compactNumber(99900), '99.9K');
      expect(compactNumber(1234567), '1.2M');
      expect(compactNumber(1500000000), '1.5B');
      expect(compactNumber(1.5e12), '1.5T');
      expect(compactNumber(1.5e15), '1500T');
      expect(compactNumber(-48300), '-48.3K');
    });

    test('moves a unit along rather than writing a thousand of the one below', () {
      expect(compactNumber(999999), '1M');
    });

    test('groups the thousands under ten thousand as English does', () {
      // `Intl` in `en-US` with at most two decimals, which is the React
      // default below the compact threshold.
      expect(compactNumber(1000), '1,000');
      expect(compactNumber(1234.5), '1,234.5');
      expect(compactNumber(-1234.567), '-1,234.57');
      expect(compactNumber(-9999), '-9,999');
      // Rounded first and grouped after, so a value that rounds up to a
      // thousand is written as one.
      expect(compactNumber(999.999), '1,000');
      expect(compactNumber(123.456), '123.46');
    });

    test('groups the figure in front of the last unit from five digits up, as `Intl` does', () {
      // `Intl`'s compact notation groups only from five whole digits, where a
      // plain number is grouped from four.
      expect(compactNumber(1.234e15), '1234T');
      expect(compactNumber(1.5e16), '15,000T');
      expect(compactNumber(1.23456e16), '12,345.6T');
      expect(compactNumber(1.5e18), '1,500,000T');
      expect(compactNumber(-1.5e18), '-1,500,000T');
    });

    test('writes a value that is not a number as `Intl` does, with no unit', () {
      // What `Intl` gives the React build in `en-US`, compact or plain.
      expect(compactNumber(double.infinity), '∞');
      expect(compactNumber(double.negativeInfinity), '-∞');
      expect(compactNumber(double.nan), 'NaN');
    });
  });

  group('a time axis before 1970', () {
    test('starts an axis of seconds at or before its own data', () {
      final double from = DateTime(1969, 6, 3, 9, 30, 25).millisecondsSinceEpoch.toDouble();
      final double to = DateTime(1969, 6, 3, 9, 30, 45).millisecondsSinceEpoch.toDouble();
      final TimeScale scale = timeScale(ChartExtent(from, to));

      // An axis of seconds is rounded out to the minute holding it, and
      // truncating towards zero put that on the minute *above* a negative
      // timestamp: every tick landed past the data, the axis had one of them
      // and nothing to span, and it came out a day wide.
      expect(scale.unit, PlChartTimeUnit.second);
      expect(scale.ticks.first, lessThanOrEqualTo(from));
      expect(scale.max - scale.min, lessThan(60 * 1000));
    });
  });

  group('a time axis with no span', () {
    test('opens a day around the moment both ends name', () {
      final double at = DateTime(2026, 3, 1, 9, 30).millisecondsSinceEpoch.toDouble();
      final TimeScale scale = timeScale(null, min: at, max: at);

      // Without this the axis had no width, and a mark on it landed on the
      // origin here and a screen off the plot in the React build.
      expect(scale.max - scale.min, 24 * 60 * 60 * 1000);
      expect(scale.fraction(at), closeTo(0.5, 0.000001));
    });

    test('opens one around a single instant in the data too', () {
      final double at = DateTime(2026, 3, 1, 9, 30).millisecondsSinceEpoch.toDouble();
      final TimeScale scale = timeScale(ChartExtent(at, at));

      expect(scale.max, greaterThan(scale.min));
      expect(scale.fraction(at).isFinite, isTrue);
    });
  });

  group('the date on an axis of hours', () {
    double at(int day, int hour) => DateTime(2026, 1, day, hour).millisecondsSinceEpoch.toDouble();

    test('is left off an axis inside one day', () {
      final TimeScale scale = timeScale(ChartExtent(at(5, 9), at(5, 17)));

      expect(scale.unit, PlChartTimeUnit.hour);
      expect(timeNeedsDate(scale.ticks, scale.unit), isFalse);
      expect(
        formatTimeTicks(scale.ticks, scale.unit, PlDateNames.english).skip(1),
        everyElement(isNot(contains('Jan'))),
      );
    });

    test('is left off an axis that ends at the midnight after its day', () {
      expect(timeNeedsDate(<double>[at(5, 0), at(6, 0)], PlChartTimeUnit.hour), isFalse);
    });

    test('is written on every tick of an axis that crosses midnight', () {
      final TimeScale scale = timeScale(ChartExtent(at(5, 9), at(6, 17)));

      expect(scale.unit, PlChartTimeUnit.hour);
      expect(timeNeedsDate(scale.ticks, scale.unit), isTrue);
      expect(
        formatTimeTicks(scale.ticks, scale.unit, PlDateNames.english),
        everyElement(matches(RegExp(r'^Jan [56], .*\d{2}:00$'))),
      );
    });

    test('is written in front of one time when asked for', () {
      expect(formatTimeValue(at(6, 9), PlChartTimeUnit.hour, PlDateNames.english), '09:00');
      expect(
        formatTimeValue(at(6, 9), PlChartTimeUnit.hour, PlDateNames.english, withDate: true),
        'Jan 6, 2026, 09:00',
      );
    });

    test('never applies to a unit that already names the day', () {
      expect(timeNeedsDate(<double>[at(1, 0), at(31, 0)], PlChartTimeUnit.day), isFalse);
    });
  });

  group('bandScale', () {
    test('centres a mark in its slot', () {
      final band = BandScale(4, 400, 0.5);

      expect(band.step, 100);
      expect(band.band, 50);
      expect(band.centre(0), 50);
      expect(band.centre(3), 350);
    });
  });

  group('referenceLabelRoom', () {
    test('takes nothing when no line has a label', () {
      expect(referenceLabelRoom(const <String>[], 400, 10), 0);
    });

    test('is the widest label and the gap from the line', () {
      expect(
        referenceLabelRoom(const <String>['Budget', 'Cap'], 400, 10),
        textWidth('Budget', 10) + 4,
      );
    });

    test('stops short of taking the chart for a long label', () {
      expect(referenceLabelRoom(const <String>['Service level objective'], 300, 10), 300 * 0.3 + 4);
    });
  });

  group('labels', () {
    test('estimates a wide script as a whole em and a narrow one as 0.6', () {
      expect(textWidth('abc', 10), closeTo(18, 0.001));
      expect(textWidth('한글', 10), closeTo(20, 0.001));
    });

    test('cuts a label to the room it has rather than dropping it', () {
      final String cut = truncateLabel('Onboarding flow', 40, 10);

      expect(cut.endsWith('…'), isTrue);
      expect(cut.length, lessThan('Onboarding flow'.length));
    });

    test('leaves a label that fits alone', () {
      expect(truncateLabel('Jan', 100, 10), 'Jan');
    });

    test('cuts a long category name to its slot', () {
      const List<String> months = <String>['January', 'February', 'March'];

      expect(
        fitCategoryLabels(months, horizontal: false, slot: 40, fontSize: 10, ticks: false),
        <String>[for (final String month in months) truncateLabel(month, 34, 10)],
      );
    });

    test('leaves the names whole once a slot is too narrow for a cut to help', () {
      // 24 pixels is under 2.4 ems at 10px, so the stride thins the axis instead.
      const List<String> months = <String>['January', 'February', 'March'];

      expect(
        fitCategoryLabels(months, horizontal: false, slot: 20, fontSize: 10, ticks: false),
        months,
      );
    });

    test('cuts a horizontal chart’s names to a column rather than a slot', () {
      expect(
        fitCategoryLabels(
          <String>['A category name long enough to need cutting at all'],
          horizontal: true,
          slot: 1,
          fontSize: 10,
          ticks: false,
        ).single,
        endsWith('…'),
      );
    });

    test('never cuts the ticks of a value-scaled axis', () {
      expect(
        fitCategoryLabels(
          <String>['1,000,000'],
          horizontal: false,
          slot: 30,
          fontSize: 10,
          ticks: true,
        ),
        <String>['1,000,000'],
      );
    });

    test('keeps the first label and every nth after it', () {
      final int stride = tickStride(30, 300, 40);

      expect(stride, greaterThan(1));
      expect(showsTick(0, 30, stride, roomForLast: false), isTrue);
      expect(showsTick(1, 30, stride, roomForLast: false), isFalse);
    });

    test('keeps the last one when there is room for it', () {
      expect(showsTick(13, 14, 2, roomForLast: true), isTrue);
      expect(showsTick(13, 14, 2, roomForLast: false), isFalse);
    });
  });

  group('areaPath', () {
    // Two bands stacked on one floor, one over the other, sampled half a step
    // either side of the middle point so a straight floor and a curved or
    // stepped one would disagree there.
    const List<Offset?> top = <Offset?>[Offset(0, 10), Offset(100, 30), Offset(200, 10)];
    const List<Offset?> floor = <Offset?>[Offset(0, 50), Offset(100, 70), Offset(200, 50)];
    const List<Offset?> ground = <Offset?>[Offset(0, 90), Offset(100, 90), Offset(200, 90)];

    for (final PlChartCurve curve in PlChartCurve.values) {
      test('fills the whole band between its two edges, ${curve.name}', () {
        final Path band = areaPath(top, floor, curve);

        expect(band.contains(const Offset(100, 50)), isTrue);
        expect(band.contains(const Offset(20, 30)), isTrue);
        expect(band.contains(const Offset(100, 5)), isFalse);
        expect(band.contains(const Offset(100, 80)), isFalse);
      });

      test('meets the band under it with no gap and no overlap, ${curve.name}', () {
        final Path upper = areaPath(top, floor, curve);
        final Path lower = areaPath(floor, ground, curve);
        final Path edge = linePath(floor, curve);

        // Just above and just below the shared edge, at every tenth of the way.
        for (int x = 5; x < 200; x += 20) {
          final double y = _yAt(edge, x.toDouble());

          expect(upper.contains(Offset(x.toDouble(), y - 1)), isTrue, reason: 'above at $x');
          expect(lower.contains(Offset(x.toDouble(), y - 1)), isFalse, reason: 'above at $x');
          expect(lower.contains(Offset(x.toDouble(), y + 1)), isTrue, reason: 'below at $x');
          expect(upper.contains(Offset(x.toDouble(), y + 1)), isFalse, reason: 'below at $x');
        }
      });
    }
  });

  group('linePath', () {
    /// The drawn length of a path, which is what says whether two points were
    /// actually joined. A gap leaves two zero-length strokes — a round cap
    /// renders each as the dot it is — and those measure nothing.
    double drawn(Path path) =>
        path.computeMetrics().fold<double>(0, (double sum, PathMetric m) => sum + m.length);

    test('breaks at a gap rather than interpolating across it', () {
      final Path path = linePath(<Offset?>[
        const Offset(0, 0),
        null,
        const Offset(20, 0),
      ], PlChartCurve.linear);

      expect(drawn(path), closeTo(0, 0.001));
      // Both points are still on the page — they are dots, not nothing.
      expect(path.getBounds().width, 20);
    });

    test('joins a run with no gaps in it', () {
      final Path path = linePath(<Offset?>[
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(20, 0),
      ], PlChartCurve.linear);

      expect(drawn(path), closeTo(20, 0.001));
    });

    test('never overshoots a value both neighbours are above', () {
      // Fritsch–Carlson clamps the tangent to zero where the slopes disagree,
      // which is what stops a smooth curve dipping below a local minimum.
      final path = linePath(<Offset?>[
        const Offset(0, 100),
        const Offset(10, 0),
        const Offset(20, 100),
      ], PlChartCurve.smooth);

      expect(path.getBounds().top, greaterThanOrEqualTo(-0.001));
    });

    test('holds a step at each value until the next one', () {
      final path = linePath(<Offset?>[const Offset(0, 0), const Offset(10, 20)], PlChartCurve.step);

      // The step's corner reaches the far y before the far x.
      expect(path.getBounds().height, 20);
      expect(path.getBounds().width, 10);
    });
  });

  group('markPath', () {
    test('draws every shape it names', () {
      for (final PlChartMarkShape shape in markShapes) {
        expect(markPath(shape, 10, 10, 4).getBounds().isEmpty, isFalse);
      }
    });

    test('centres the mark on the point', () {
      final Rect bounds = markPath(PlChartMarkShape.circle, 10, 20, 4).getBounds();

      expect(bounds.center.dx, closeTo(10, 0.001));
      expect(bounds.center.dy, closeTo(20, 0.001));
    });

    test('draws each shape as one outline', () {
      // Two overlapping rectangles cover the same ink as a cross and stroke
      // very differently: outlined separately, the ring draws a hatch through
      // the middle of the mark.
      for (final PlChartMarkShape shape in markShapes) {
        expect(markPath(shape, 10, 10, 4).computeMetrics().length, 1, reason: shape.name);
      }
    });

    test('covers the same area whatever shape it is', () {
      // Equal area and not equal radius: on a bubble chart the area is already
      // carrying a magnitude, so a square covering a third more ink than the
      // circle beside it is a square reporting a value it was not given.
      final double circle = _area(markPath(PlChartMarkShape.circle, 0, 0, 40));

      for (final PlChartMarkShape shape in markShapes) {
        expect(_area(markPath(shape, 0, 0, 40)) / circle, closeTo(1, 0.02));
      }
    });
  });
}

/// How much ink a shape covers, by counting the grid points inside it.
///
/// A `Path` has no area to ask for, and working the area out from the corners
/// would be working it out from the same arithmetic the test is checking.
double _area(Path path) {
  const double step = 0.5;
  int inside = 0;

  for (double x = -80; x < 80; x += step) {
    for (double y = -80; y < 80; y += step) {
      if (path.contains(Offset(x, y))) {
        inside += 1;
      }
    }
  }

  return inside * step * step;
}

/// Where a line drawn left to right crosses the vertical at [x].
double _yAt(Path line, double x) {
  for (final PathMetric metric in line.computeMetrics()) {
    for (double d = 0; d <= metric.length; d += 0.25) {
      final Offset? at = metric.getTangentForOffset(d)?.position;

      if (at != null && (at.dx - x).abs() < 0.2) {
        return at.dy;
      }
    }
  }

  throw StateError('the line does not reach $x');
}
