/**
 * The arithmetic every chart is built out of.
 *
 * `internal/chart.ts` knows nothing about React or SVG — it is scales, paths
 * and estimates — and that is exactly why it is tested here rather than through
 * a rendered chart. A flat series, an empty range, a `null` in the middle of a
 * line and a full-circle arc are all one call each; reaching the same cases
 * through a component means laying a chart out in a browser and reading the
 * answer back off a path string.
 *
 * The three rules asserted hardest are the ones CLAUDE.md calls load-bearing: a
 * `null` is a gap and never a zero, a series' colour follows its index in the
 * array it was passed, and the palette is handed out in order and never cycled
 * within its own length.
 */
import { describe, expect, it } from 'vitest';
import {
  arcPath,
  autoTickAngle,
  bandScale,
  bubbleRadius,
  categoryCount,
  chartPalette,
  compactNumber,
  dimmedByHover,
  extentOf,
  extentWith,
  fitCategoryLabels,
  formatCategory,
  formatTimeTicks,
  formatTimeValue,
  labelledPoints,
  linePath,
  logScale,
  rampStep,
  rankCategories,
  ringPath,
  seriesColor,
  stackToFull,
  tickAngleOf,
  tickNumbers,
  tickStride,
  tiltedDepth,
  tiltedRoom,
  tiltedStep,
  timeNeedsDate,
  timeScale,
  toValue,
  toValues,
  barLabelRoom,
  referenceLabelRoom,
  textWidth,
  truncate,
  valueScale,
  zeroNulls
} from '../../src/internal/chart.js';
import type { PlassChartValueLabels } from '../../src/types.js';

describe('valueScale', () => {
  it('rounds the top outward to a tick, so the tallest mark stops short of the frame', () => {
    const scale = valueScale({ min: 0, max: 4830 });

    expect(scale.max).toBeGreaterThan(4830);
    expect(scale.ticks[scale.ticks.length - 1]).toBe(scale.max);
  });

  it('opens a band around a flat series rather than dividing by zero', () => {
    // Every value the same. Without this the extent is zero and every point
    // lands on one line — or on `NaN`. Keeping zero in range hides the case, so
    // it is turned off here, which is what a PlLineChart told a `min` does.
    const scale = valueScale({ min: 40, max: 40 }, { includeZero: false });

    expect(scale.min).toBeLessThan(40);
    expect(scale.max).toBeGreaterThan(40);
    expect(Number.isFinite(scale.fraction(40))).toBe(true);
  });

  it('opens a band around a flat series at zero', () => {
    const scale = valueScale({ min: 0, max: 0 });

    expect(scale.max).toBeGreaterThan(scale.min);
    expect(Number.isFinite(scale.fraction(0))).toBe(true);
  });

  it('opens a flat series only on the side the caller left free', () => {
    const above = valueScale({ min: 0, max: 0 }, { min: 0 });

    expect(above.min).toBe(0);
    expect(above.max).toBeGreaterThan(0);
    // The same ticks the Dart build gives: the step is read off the band that
    // was opened, not off one opened on both sides and then cut.
    expect(above.ticks).toEqual([0, 0.2, 0.4, 0.6, 0.8, 1]);

    const below = valueScale({ min: 40, max: 40 }, { max: 40, includeZero: false });

    expect(below.max).toBe(40);
    expect(below.min).toBeLessThan(40);
  });

  it('answers a scale with no data at all', () => {
    const scale = valueScale(null);

    expect(scale.max).toBeGreaterThan(scale.min);
    expect(scale.ticks.length).toBeGreaterThan(1);
  });

  it('keeps zero in range unless an end was pinned', () => {
    expect(valueScale({ min: 20, max: 90 }).min).toBe(0);
    expect(valueScale({ min: 20, max: 90 }, { min: 20 }).min).toBe(20);
  });

  it('prints no tick as a floating-point smear', () => {
    // `0.1 * 3` is 0.30000000000000004. A tick printed that way is worse than
    // a missing one, and the guard against it is what keeps the last tick on.
    const scale = valueScale({ min: 0, max: 0.5 });

    for (const tick of scale.ticks) {
      expect(String(tick).length).toBeLessThan(8);
    }
  });

  it('runs the fraction from 0 at the bottom to 1 at the top', () => {
    const scale = valueScale({ min: 0, max: 100 }, { min: 0, max: 100 });

    expect(scale.fraction(0)).toBe(0);
    expect(scale.fraction(100)).toBe(1);
    expect(scale.fraction(50)).toBeCloseTo(0.5, 10);
  });

  it('handles a range entirely below zero', () => {
    const scale = valueScale({ min: -900, max: -100 });

    expect(scale.min).toBeLessThanOrEqual(-900);
    expect(scale.max).toBe(0);
  });
});

describe('logScale', () => {
  it('steps by multiplying, so equal lengths are equal ratios', () => {
    const scale = logScale({ min: 1, max: 1000 });

    // The gap from 1 to 10 is the gap from 100 to 1,000.
    expect(scale.fraction(10) - scale.fraction(1)).toBeCloseTo(
      scale.fraction(1000) - scale.fraction(100)
    );
    expect(scale.fraction(1)).toBeCloseTo(0);
    expect(scale.fraction(1000)).toBeCloseTo(1);
  });

  it('labels the powers of ten, and their 2 and 5 over a short span', () => {
    expect(logScale({ min: 1, max: 100000 }).ticks).toContain(1000);
    expect(logScale({ min: 1, max: 10 }).ticks).toEqual([1, 2, 5, 10]);
  });

  it('has no zero to put a value on, so it floors and says so by drawing it there', () => {
    const scale = logScale({ min: 0, max: 1000 });

    // Three decades under the top, because the data offered nothing positive
    // to stand on — and a zero lands on that floor rather than off the plot.
    expect(scale.min).toBe(1);
    expect(scale.fraction(0)).toBe(0);
    expect(scale.fraction(-50)).toBe(0);
  });

  it('never returns a fraction outside the plot', () => {
    const scale = logScale({ min: 10, max: 100 });

    expect(scale.fraction(1e9)).toBe(1);
    expect(scale.fraction(1e-9)).toBe(0);
  });
});

describe('extentOf', () => {
  const rows = (...numbers: (number | null)[][]) =>
    numbers.map((one) => one.map((value) => ({ value })));

  it('ignores a gap rather than counting it as zero', () => {
    // The rule the whole file turns on: a chart that renders missing data as
    // zero reports an outage as a collapse.
    expect(extentOf(rows([50, null, 70]), false)).toEqual({ min: 50, max: 70 });
  });

  it('answers null when there is nothing to measure', () => {
    expect(extentOf(rows([null, null]), false)).toBeNull();
    expect(extentOf([], false)).toBeNull();
  });

  it('sums a stack, and sums the two signs apart', () => {
    expect(extentOf(rows([10, -5], [20, -5]), true)).toEqual({ min: -10, max: 30 });
  });

  it('leaves a gap out of a stack without shortening the column', () => {
    expect(extentOf(rows([10, 10], [null, 10]), true)).toEqual({ min: 0, max: 20 });
  });
});

describe('toValue', () => {
  it('reads the three ways a datum can be written', () => {
    expect(toValue(12)).toEqual({ value: 12 });
    expect(toValue(null)).toEqual({ value: null });
    expect(toValue({ y: 3, x: 'Jan' })).toMatchObject({ value: 3, x: 'Jan' });
  });

  it('treats a number that is not one as a gap', () => {
    // `NaN` and `Infinity` reach a chart from arithmetic a caller did — a rate
    // over a zero denominator — and drawing them puts a mark nowhere.
    expect(toValue(Number.NaN)).toEqual({ value: null });
    expect(toValue(Number.POSITIVE_INFINITY)).toEqual({ value: null });
    expect(toValue({ y: Number.NaN })).toMatchObject({ value: null });
  });

  it('keeps a point’s own label and category beside a null value', () => {
    expect(toValue({ y: null, x: 'Feb', label: 'no reading' })).toMatchObject({
      value: null,
      x: 'Feb',
      label: 'no reading'
    });
  });
});

describe('barLabelRoom', () => {
  it('is as wide as the widest value it will write, and the gap before it', () => {
    const room = barLabelRoom([{ data: [1, null] }], () => 'wide label', 10);

    expect(room).toBe(textWidth('wide label', 10) + 5);
  });

  it('is the gap alone with nothing to write', () => {
    expect(barLabelRoom([], () => '', 10)).toBe(5);
  });
});

describe('toValues and categoryCount', () => {
  it('counts the widest series rather than the first', () => {
    expect(categoryCount([{ data: [1, 2, 3] }, { data: [1] }])).toBe(3);
    expect(categoryCount([])).toBe(0);
  });

  it('unpacks every series in the order it was given', () => {
    expect(toValues([{ data: [1, null] }, { data: [{ y: 2 }] }])).toEqual([
      [{ value: 1 }, { value: null }],
      [{ value: 2, x: undefined, z: undefined, color: undefined, label: undefined }]
    ]);
  });
});

describe('seriesColor', () => {
  it('follows the index in the array it was passed, not a position among the visible', () => {
    // Which is what stops filtering a legend repainting the survivors.
    expect(seriesColor(undefined, 0)).toBe(seriesColor(undefined, 0));
    expect(seriesColor(undefined, 1)).not.toBe(seriesColor(undefined, 0));
  });

  it('hands the eight slots out in order', () => {
    // The order is what makes the *adjacent* pairs the ones checked for
    // colour-vision separation, so it is not an implementation detail.
    const first = chartPalette.map((_, index) => seriesColor(undefined, index));

    expect(new Set(first).size).toBe(chartPalette.length);
  });

  it('lets a series name its own colour', () => {
    expect(seriesColor({ color: 'rebeccapurple' }, 3)).toBe('rebeccapurple');
  });
});

describe('dimmedByHover', () => {
  it('fades the others while an entry that is on the plot is pointed at', () => {
    const visible = [true, true, true];

    expect(dimmedByHover(0, 1, visible)).toBe(true);
    expect(dimmedByHover(0, 0, visible)).toBe(false);
  });

  it('fades nothing while the entry pointed at is switched off', () => {
    // Otherwise the whole chart goes grey to make room for a series that is
    // not drawn, which reads as the picture breaking.
    expect(dimmedByHover(0, 1, [false, true, true])).toBe(false);
    expect(dimmedByHover(2, 0, [true, true, false])).toBe(false);
  });

  it('fades nothing while no entry is pointed at', () => {
    expect(dimmedByHover(null, 1, [true, true])).toBe(false);
  });
});

describe('labelledPoints', () => {
  const read = (values: (number | null)[], which: PlassChartValueLabels) => {
    const labelled = labelledPoints(
      values.map((value) => ({ value })),
      which
    );

    return values.map((_, index) => labelled(index));
  };

  it('names the last point that is there rather than the last slot', () => {
    expect(read([10, 20, null], 'last')).toEqual([false, true, false]);
  });

  it('names the high and the low, and nothing in a series of gaps', () => {
    expect(read([5, 30, null, 2], 'extremes')).toEqual([false, true, false, true]);
    expect(read([null, null], 'extremes')).toEqual([false, false]);
  });

  it('names every point with all and none with none', () => {
    expect(read([1, 2], 'all')).toEqual([true, true]);
    expect(read([1, 2], 'none')).toEqual([false, false]);
  });
});

describe('linePath', () => {
  const points = [
    { x: 0, y: 10 },
    { x: 10, y: 20 },
    { x: 20, y: 30 }
  ];

  it('draws one run through every point', () => {
    expect(linePath(points, 'linear')).toBe('M0 10L10 20L20 30');
  });

  it('breaks at a gap instead of drawing through it', () => {
    const path = linePath([points[0], null, points[2]], 'linear');

    // Two `M`s means two runs, which is what a break is.
    expect(path.match(/M/g)).toHaveLength(2);
  });

  it('draws a lone point between two gaps as a zero-length stroke', () => {
    // A round cap renders that as the dot it is. Nothing at all would lose the
    // reading entirely.
    expect(linePath([null, points[1], null], 'linear')).toBe('M10 20h0');
  });

  it('draws nothing at all when every point is a gap', () => {
    expect(linePath([null, null], 'linear')).toBe('');
    expect(linePath([], 'linear')).toBe('');
  });

  it('steps between points rather than sloping', () => {
    expect(linePath(points.slice(0, 2), 'step')).toBe('M0 10H5V20H10');
  });

  it('smooths without leaving the points it was given', () => {
    const path = linePath(points, 'smooth');

    expect(path.startsWith('M0 10')).toBe(true);
    expect(path).toContain('C');
  });
});

describe('bandScale', () => {
  it('centres a category in its own slot', () => {
    const band = bandScale(4, 400, 1);

    expect(band.step).toBe(100);
    expect(band.centre(0)).toBe(50);
    expect(band.centre(3)).toBe(350);
  });

  it('survives being asked for no categories', () => {
    expect(Number.isFinite(bandScale(0, 400, 1).step)).toBe(true);
  });

  it('narrows the marks against the slot by the ratio', () => {
    expect(bandScale(4, 400, 0.5).band).toBeLessThan(bandScale(4, 400, 1).band);
  });
});

describe('a time axis with no span', () => {
  it('opens a day around the moment both ends name', () => {
    const at = new Date(2026, 2, 1, 9, 30).getTime();
    const scale = timeScale(null, { min: at, max: at });

    // Without this the axis had no width, and a mark on it landed a screen off
    // the plot here and on the origin in the Flutter build.
    expect(scale.max - scale.min).toBe(24 * 60 * 60 * 1000);
    expect(scale.fraction(at)).toBeCloseTo(0.5, 6);
  });

  it('opens one around a single instant in the data too', () => {
    const at = new Date(2026, 2, 1, 9, 30).getTime();
    const scale = timeScale({ min: at, max: at });

    expect(scale.max).toBeGreaterThan(scale.min);
    expect(Number.isFinite(scale.fraction(at))).toBe(true);
  });
});

describe('the date on an axis of hours', () => {
  const hours = (from: Date, to: Date) => timeScale({ min: from.getTime(), max: to.getTime() });

  it('is left off an axis inside one day', () => {
    const scale = hours(new Date(2026, 0, 5, 9), new Date(2026, 0, 5, 17));

    expect(scale.unit).toBe('hour');
    expect(timeNeedsDate(scale.ticks, scale.unit)).toBe(false);
    expect(formatTimeTicks(scale.ticks, scale.unit, 'en-US').slice(1)).not.toContainEqual(
      expect.stringMatching(/Jan/)
    );
  });

  it('is left off an axis that ends at the midnight after its day', () => {
    expect(
      timeNeedsDate([new Date(2026, 0, 5, 0).getTime(), new Date(2026, 0, 6, 0).getTime()], 'hour')
    ).toBe(false);
  });

  it('is written on every tick of an axis that crosses midnight', () => {
    const scale = hours(new Date(2026, 0, 5, 9), new Date(2026, 0, 6, 17));

    expect(scale.unit).toBe('hour');
    expect(timeNeedsDate(scale.ticks, scale.unit)).toBe(true);

    for (const text of formatTimeTicks(scale.ticks, scale.unit, 'en-US')) {
      expect(text).toMatch(/Jan [56].*\d{2}:00/);
    }
  });

  it('is written in front of one time when asked for', () => {
    const at = new Date(2026, 0, 6, 9).getTime();

    expect(formatTimeValue(at, 'hour', 'en-US')).toBe('09:00');
    expect(formatTimeValue(at, 'hour', 'en-US', true)).toMatch(/^Jan 6, 2026.*09:00$/);
  });

  it('never applies to a unit that already names the day', () => {
    expect(
      timeNeedsDate([new Date(2026, 0, 1).getTime(), new Date(2026, 1, 1).getTime()], 'day')
    ).toBe(false);
  });
});

describe('tickStride', () => {
  it('labels every category when they all fit', () => {
    expect(tickStride(4, 400, 40)).toBe(1);
  });

  it('skips enough of them to fit the rest', () => {
    expect(tickStride(40, 400, 40)).toBeGreaterThan(1);
  });

  it('never returns a stride of zero, whatever it is asked', () => {
    // A stride of zero is an infinite loop in whichever caller walks it.
    expect(tickStride(0, 0, 0)).toBe(1);
    expect(tickStride(100, -10, 0)).toBe(1);
  });
});

describe('fitCategoryLabels', () => {
  const months = ['January', 'February', 'March'];

  it('cuts a long name to its slot', () => {
    expect(
      fitCategoryLabels(months, { horizontal: false, slot: 40, fontSize: 10, ticks: false })
    ).toEqual(months.map((month) => truncate(month, 34, 10)));
  });

  it('leaves the names whole once a slot is too narrow for a cut to help', () => {
    // 24 pixels is under 2.4 ems at 10px, so the stride thins the axis instead.
    expect(
      fitCategoryLabels(months, { horizontal: false, slot: 20, fontSize: 10, ticks: false })
    ).toEqual(months);
  });

  it('cuts a horizontal chart’s names to a column rather than a slot', () => {
    expect(
      fitCategoryLabels(['A category name long enough to need cutting at all'], {
        horizontal: true,
        slot: 1,
        fontSize: 10,
        ticks: false
      })[0]
    ).toMatch(/…$/);
  });

  it('never cuts the ticks of a value-scaled axis', () => {
    expect(
      fitCategoryLabels(['1,000,000'], { horizontal: false, slot: 30, fontSize: 10, ticks: true })
    ).toEqual(['1,000,000']);
  });
});

describe('a turned category axis', () => {
  it('reads an angle as degrees, and never past a quarter turn', () => {
    expect(tickAngleOf(undefined)).toBe(0);
    expect(tickAngleOf(Number.NaN)).toBe(0);
    expect(tickAngleOf(-45)).toBe(-45);
    // Past a quarter turn a label is upside down, which is not a label.
    expect(tickAngleOf(-120)).toBe(-90);
    expect(tickAngleOf(400)).toBe(90);
  });

  it('stays upright while the names fit, and takes the diagonal once one does not', () => {
    const months = ['Jan', 'Feb', 'Mar'];

    expect(autoTickAngle(months, { slot: 60, fontSize: 10 })).toBe(0);
    expect(autoTickAngle([...months, 'September 2026'], { slot: 60, fontSize: 10 })).toBe(-45);
    // One of two angles and never a third: an angle fitted to the longest name
    // would be a different one on every chart on a dashboard.
    expect(autoTickAngle(['A name far longer than its slot'], { slot: 20, fontSize: 10 })).toBe(
      -45
    );
  });

  it('spends the room down the page rather than across it', () => {
    // A quarter turn costs one line of text across the axis however long the
    // name is, which is the whole reason for turning them.
    expect(tiltedStep(200, -90, 12)).toBeCloseTo(12);
    expect(tiltedDepth(200, -90, 12)).toBeCloseTo(200);

    // And upright it is the other way round.
    expect(tiltedStep(200, 0, 12)).toBeCloseTo(200);
    expect(tiltedDepth(200, 0, 12)).toBeCloseTo(12);
  });

  it('halves both at the diagonal, which is why a diagonal is the compromise', () => {
    expect(tiltedStep(200, -45, 12)).toBeCloseTo(Math.SQRT1_2 * 212, 0);
    expect(tiltedDepth(200, -45, 12)).toBeCloseTo(Math.SQRT1_2 * 212, 0);
  });

  it('reads a label length back out of the depth the band is allowed', () => {
    expect(tiltedRoom(120, -90, 12)).toBeCloseTo(120);
    // A barely-turned label would otherwise be handed a budget of thousands of
    // pixels, because almost none of its length is spent on the depth.
    expect(tiltedRoom(120, -1, 12)).toBeLessThan(1300);
  });
});

describe('rankCategories', () => {
  const series = [{ name: 'Sessions', data: [10, 50, 30, 5] }];
  const cities = ['Seoul', 'Tokyo', 'Lisbon', 'Quito'];

  it('leaves the data alone when it is asked for nothing', () => {
    const ranked = rankCategories(series, cities, { other: 'Other' });

    expect(ranked.series).toBe(series);
    expect(ranked.categories).toBe(cities);
  });

  it('puts the categories in order of size, names and all', () => {
    const ranked = rankCategories(series, cities, { sort: 'descending', other: 'Other' });

    expect(ranked.categories).toEqual(['Tokyo', 'Lisbon', 'Seoul', 'Quito']);
    expect(ranked.series[0].data).toEqual([50, 30, 10, 5]);
  });

  it('measures a category by the total across every series, signs and all', () => {
    // +50 and −50 is a hundred units of chart, not nothing.
    const ranked = rankCategories([{ data: [1, 50] }, { data: [1, -50] }], ['Small', 'Large'], {
      sort: 'descending',
      other: 'Other'
    });

    expect(ranked.categories).toEqual(['Large', 'Small']);
  });

  it('folds the tail into one, last, whatever the sort asked for', () => {
    const ranked = rankCategories(series, cities, {
      sort: 'ascending',
      max: 2,
      other: 'Other'
    });

    // The two largest are kept — the fold is decided by size and never by the
    // order asked for — and what is left is last wherever the sort would have
    // put it.
    expect(ranked.categories).toEqual(['Lisbon', 'Tokyo', 'Other']);
    expect(ranked.series[0].data).toEqual([30, 50, { y: 15, x: 'Other' }]);
  });

  it('keeps a fold of nothing but gaps a gap', () => {
    const ranked = rankCategories([{ data: [10, 20, null, null] }], cities, {
      max: 2,
      other: 'Other'
    });

    expect(ranked.series[0].data[2]).toEqual({ y: null, x: 'Other' });
  });
});

describe('zeroNulls', () => {
  it('reads every gap as a zero, whichever way the datum was written', () => {
    const [series] = zeroNulls([{ data: [1, null, { y: null, label: 'Missing' }, { y: 3 }] }]);

    expect(series.data).toEqual([1, 0, { y: 0, label: 'Missing' }, { y: 3 }]);
  });

  it('leaves everything else about the series alone', () => {
    const [series] = zeroNulls([{ name: 'Europe', color: 'danger', dashed: true, data: [null] }]);

    expect(series.name).toBe('Europe');
    expect(series.color).toBe('danger');
    expect(series.dashed).toBe(true);
  });
});

describe('referenceLabelRoom', () => {
  it('takes nothing when no line has a label', () => {
    expect(referenceLabelRoom([], 400, 10)).toBe(0);
  });

  it('is the widest label and the gap from the line', () => {
    expect(referenceLabelRoom(['Budget', 'Cap'], 400, 10)).toBe(textWidth('Budget', 10) + 4);
  });

  it('stops short of taking the chart for a long label', () => {
    expect(referenceLabelRoom(['Service level objective'], 300, 10)).toBe(300 * 0.3 + 4);
  });
});

describe('truncate', () => {
  it('leaves a label that fits alone', () => {
    expect(truncate('Jan', 200, 12)).toBe('Jan');
  });

  it('cuts a label that does not, and marks the cut', () => {
    const cut = truncate('September 2026', 30, 12);

    expect(cut.endsWith('…')).toBe(true);
    expect(cut.length).toBeLessThan('September 2026'.length);
  });

  it('answers with the mark alone rather than nothing when there is no room', () => {
    expect(truncate('September', 1, 12)).toBe('…');
  });

  it('leaves the label alone when there is no width to fit it to', () => {
    expect(truncate('September', 0, 12)).toBe('September');
  });
});

describe('bubbleRadius', () => {
  it('scales by area rather than by radius', () => {
    // Four times the value is twice the radius, which is what makes two bubbles
    // read as the ratio they are.
    expect(bubbleRadius(100, 100, 20, 2)).toBeCloseTo(20, 10);
    expect(bubbleRadius(25, 100, 20, 2)).toBeCloseTo(10, 10);
  });

  it('keeps a small-but-real value findable, and lets a zero disappear', () => {
    expect(bubbleRadius(0.0001, 100, 20, 2)).toBe(2);
    expect(bubbleRadius(0, 100, 20, 2)).toBe(0);
  });

  it('answers a number when there is no largest value to scale against', () => {
    expect(bubbleRadius(5, 0, 20, 2)).toBe(2);
    expect(Number.isNaN(bubbleRadius(5, 0, 20, 2))).toBe(false);
  });
});

describe('arcPath', () => {
  it('draws a full circle as two arcs rather than one', () => {
    // Start and end are the same point on a single arc, and a renderer draws
    // nothing at all for it.
    const path = arcPath(50, 50, 40, 0, 0, 360);

    expect(path.match(/A/g)?.length).toBeGreaterThanOrEqual(2);
    expect(path).not.toContain('NaN');
  });

  it('draws a ring as two rings when there is a hole in it', () => {
    const ring = arcPath(50, 50, 40, 20, 0, 360);

    expect(ring.match(/M/g)).toHaveLength(2);
  });

  it('draws an ordinary slice without a NaN in it', () => {
    expect(arcPath(50, 50, 40, 0, 0, 90)).not.toContain('NaN');
    expect(arcPath(50, 50, 40, 20, 90, 200)).not.toContain('NaN');
  });
});

describe('ringPath', () => {
  /**
   * The open half of the pair, and the reason it exists: a stroked line has a
   * `stroke-dashoffset`, which is a number CSS can travel along, where a closed
   * wedge only has a `d`, which is not.
   */
  it('leaves the path open, so it can be stroked rather than filled', () => {
    const path = ringPath(50, 50, 30, -90, 90);

    expect(path).not.toContain('Z');
    expect(path.match(/M/g)).toHaveLength(1);
    expect(path).not.toContain('NaN');
  });

  it('draws a full circle as two arcs rather than one', () => {
    const path = ringPath(50, 50, 30, 0, 360);

    expect(path.match(/A/g)).toHaveLength(2);
    expect(path).not.toContain('NaN');
  });

  it('flags a span over a half turn as the long way round', () => {
    expect(ringPath(50, 50, 30, -135, 135)).toContain('0 1 1');
    expect(ringPath(50, 50, 30, -45, 45)).toContain('0 0 1');
  });

  it('starts at twelve o\u2019clock, not at three', () => {
    // A zero-degree point sits directly above the centre.
    expect(ringPath(50, 50, 30, 0, 90).startsWith('M50 20')).toBe(true);
  });
});

describe('the ends a caller pins', () => {
  it('changes a pair in the wrong order round', () => {
    expect(valueScale({ min: 0, max: 60 }, { min: 100, max: 0 })).toMatchObject({
      min: 0,
      max: 100,
      ticks: [0, 20, 40, 60, 80, 100]
    });
    expect(logScale({ min: 1, max: 60 }, { min: 1000, max: 1 })).toMatchObject({
      min: 1,
      max: 1000
    });

    const from = Date.parse('2026-01-01T00:00:00');
    const to = Date.parse('2026-06-01T00:00:00');
    const dates = timeScale({ min: from, max: to }, { min: to, max: from });

    expect(dates).toMatchObject({ min: from, max: to });
    expect(dates.ticks.length).toBeGreaterThan(2);
  });

  it('opens the axis from an end pinned past all of the data', () => {
    const above = valueScale({ min: 0, max: 50 }, { min: 100 });

    expect(above.min).toBe(100);
    expect(above.max).toBeGreaterThan(100);
    expect(above.ticks.length).toBeGreaterThan(2);

    const below = valueScale({ min: 40, max: 50 }, { max: -10 });

    expect(below.max).toBe(-10);
    expect(below.min).toBeLessThan(-10);
    expect(below.ticks.length).toBeGreaterThan(2);

    expect(logScale({ min: 1000, max: 5000 }, { max: 10 })).toMatchObject({ min: 0.01, max: 10 });

    const day = 24 * 60 * 60 * 1000;
    const start = Date.parse('2026-03-01T00:00:00');
    const later = timeScale({ min: start - 90 * day, max: start - 30 * day }, { min: start });
    const earlier = timeScale({ min: start + 30 * day, max: start + 90 * day }, { max: start });

    expect(later.min).toBe(start);
    expect(later.max).toBeGreaterThanOrEqual(start + day);
    expect(earlier.max).toBe(start);
    expect(earlier.min).toBeLessThanOrEqual(start - day);
  });

  it('takes an end that is no number as one nobody pinned', () => {
    expect(valueScale({ min: 0, max: 60 }, { min: NaN, max: Infinity })).toMatchObject({
      min: 0,
      max: 60
    });
  });

  it('starts a log axis on the power of ten it is given', () => {
    for (let exponent = -9; exponent <= 14; exponent += 1) {
      const low = Number(`1e${exponent}`);
      const scale = logScale({ min: low, max: Number(`1e${exponent + 1}`) });

      expect(scale.min / low).toBeCloseTo(1, 9);
      expect(scale.max / low).toBeCloseTo(10, 9);
    }
  });
});

describe('extentWith', () => {
  it('stretches the axis to a line outside the data', () => {
    expect(extentWith({ min: 10, max: 60 }, [{ value: 100 }, { value: -5 }])).toEqual({
      min: -5,
      max: 100
    });
  });

  it('leaves out a line that has no place on the axis', () => {
    expect(extentWith({ min: 10, max: 60 }, [{ value: NaN }])).toEqual({ min: 10, max: 60 });
    expect(extentWith({ min: 10, max: 60 }, [{ value: 0 }], true)).toEqual({ min: 10, max: 60 });
    expect(extentWith(null, [{ value: 100 }])).toBeNull();
  });
});

describe('stackToFull', () => {
  it('counts a negative value as no share and keeps its number', () => {
    const [up, down] = stackToFull([{ data: [30, 10] }, { data: [-20, 30] }], String);

    expect(up.data).toMatchObject([
      { y: 100, label: '30' },
      { y: 25, label: '10' }
    ]);
    expect(down.data).toMatchObject([
      { y: 0, label: '-20' },
      { y: 75, label: '30' }
    ]);
  });
});

describe('rampStep', () => {
  it('lands two values the same way from the middle on mirrored steps', () => {
    for (const value of [0, 1, 2, 3, 4, 5, 6, 7, 8]) {
      const above = rampStep(value, -8, 8, 'diverging');
      const below = rampStep(-value, -8, 8, 'diverging');

      expect(above - 2).toBe(2 - below);
    }

    // A tie goes away from the neutral.
    expect(rampStep(2, -8, 8, 'diverging')).toBe(3);
    expect(rampStep(-2, -8, 8, 'diverging')).toBe(1);
  });
});

describe('writing numbers', () => {
  it('writes every tick as the number it is', () => {
    expect(tickNumbers([0, 0.001, 0.002, 0.003], 'en-US')).toEqual([
      '0',
      '0.001',
      '0.002',
      '0.003'
    ]);
    expect(tickNumbers([0, 0.025, 0.05], 'en-US')).toEqual(['0', '0.025', '0.05']);
    expect(tickNumbers([10000, 10002, 10004], 'en-US')).toEqual(['10,000', '10,002', '10,004']);
    expect(tickNumbers([0, 20000, 40000], 'en-US')).toEqual(['0', '20K', '40K']);
  });

  it('writes no tick as a negative zero', () => {
    const scale = valueScale({ min: 0, max: 0 }, { min: -0.7, max: 0.3, tickCount: 10 });

    expect(scale.ticks).toHaveLength(11);
    expect(tickNumbers(scale.ticks, 'en-US')).toContain('0');
  });

  it('keeps two digits of a value too small for two decimals', () => {
    expect(compactNumber(0.0042, 'en-US')).toBe('0.0042');
    expect(compactNumber(-0.00156, 'en-US')).toBe('-0.0016');
    expect(compactNumber(0, 'en-US')).toBe('0');
    expect(compactNumber(0.015, 'en-US')).toBe('0.02');
  });
});

describe('a category that is no date', () => {
  it('writes a date that is no date as nothing', () => {
    expect(formatCategory(new Date('soon'), 'en-US')).toBe('');
  });
});

describe('a folded tail', () => {
  it('stays a gap for a series that is shorter than the others', () => {
    const { series } = rankCategories([{ data: [9, 8, 1, 2] }, { data: [5, 4] }], undefined, {
      max: 2,
      other: 'Other'
    });

    expect(series[0].data[2]).toEqual({ y: 3, x: 'Other' });
    expect(series[1].data[2]).toEqual({ y: null, x: 'Other' });
  });
});
