'use client';

import * as React from 'react';
import {
  CartesianChart,
  markTransitionClasses,
  type CartesianChartProps,
  type CartesianContext
} from '../../internal/chart-frame.js';
import {
  barBandRatio,
  barLabelRoom,
  barMaxThickness,
  barPath,
  barRadius,
  chartFontSizes,
  dimmedByHover,
  labelledPoints,
  markGap,
  rankCategories,
  stackToFull,
  writeChartValue,
  type ChartValue
} from '../../internal/chart.js';
import type {
  PlassChartCategory,
  PlassChartLabelColor,
  PlassChartSeries,
  PlassChartSort,
  PlassChartValueLabels,
  PlassOrientation,
  PlassSize
} from '../../types.js';
import { useDefaults, useLocale } from '../../internal/defaults.js';
import { useLabels } from '../../internal/labels.js';

export interface PlBarChartProps extends CartesianChartProps {
  /**
   * Which way the bars run.
   *
   * `vertical` — the default — grows them up from the bottom, which is what
   * most people mean by a bar chart. `horizontal` grows them out from the left,
   * and it is the right answer whenever the category names are words: a
   * horizontal chart has a whole column for them, and a vertical one has the
   * width of one bar.
   * @default 'vertical'
   */
  orientation?: PlassOrientation;
  /**
   * Puts the series on top of each other instead of beside each other.
   *
   * - `false` — grouped. Comparing series within a category.
   * - `true` — stacked. The bar's whole length is the total, and the segments
   *   are what it is made of.
   * - `'full'` — every bar the same length, so the chart is about share rather
   *   than size. The value axis becomes a percentage.
   * @default false
   */
  stacked?: boolean | 'full';
  /**
   * Cuts the corners off the data end of each bar. The baseline end stays
   * square — that is where the value starts from, and a rounded foot makes the
   * axis look scalloped.
   * @default true
   */
  rounded?: boolean;
  /**
   * How thick a bar may get, in pixels. Below the cap the bars fill their share
   * of the band; above it the leftover stays as air.
   * @default the `size` ladder — 24 at `md`
   */
  barSize?: number;
  /**
   * Which values are written on the bars.
   *
   * `all` is defensible here in a way it is not on a line chart: eight bars
   * with their numbers on them is a chart and a table at once. Past about a
   * dozen it stops being either.
   * @default 'none'
   */
  valueLabels?: PlassChartValueLabels;
  /**
   * What colour those numbers are written in.
   *
   * `series` — the default — gives each label the colour of the bar it is
   * sitting past, so a group of four labelled bars says which number belongs to
   * which series without the reader counting along the group. `ink` writes them
   * all in the page's own foreground: the chart palette clears 4:1 against the
   * sheet, which is the floor a *mark* is held to rather than the 4.5:1 body
   * text wants, so reach for it where the labels have to meet the text contrast
   * rule on their own.
   * @default 'series'
   */
  valueLabelColor?: PlassChartLabelColor;
  /**
   * Puts the categories in order of size rather than leaving them in the order
   * they were given.
   *
   * A bar chart is the one shape whose categories can be shuffled without
   * losing anything — that is the test for reaching for it over a line chart —
   * so sorting them is free, and it is what turns a wall of bars into a ranking
   * a reader can scan down. Leave it alone where the order already means
   * something: months, sizes, a funnel's steps.
   *
   * With more than one series the size of a category is the **total** across
   * all of them, and each series' magnitude rather than its signed value — a
   * category whose two series are +50 and −50 is a hundred units of chart, not
   * nothing. A series hidden from the legend is still counted, because a chart
   * whose columns rearranged themselves when an entry was clicked is one a
   * reader cannot use.
   * @default 'none'
   */
  sort?: PlassChartSort;
  /**
   * Keeps the largest this many categories and sums the rest into one.
   *
   * The answer to a chart of ninety countries: a bar too short to see is a bar
   * costing width without saying anything, and eighty of them is a chart of
   * nothing but noise. What is folded is decided by size and never by `sort`,
   * so `ascending` shows the small ones it kept rather than keeping the small
   * ones — and the fold is always last, wherever the sort would otherwise have
   * put it, because it is not a category but what is left.
   *
   * A fold of nothing but gaps stays a gap rather than becoming a zero.
   */
  maxCategories?: number;
  /**
   * What that fold is called. Falls back to the label pack's own word, which is
   * "Other" in English.
   */
  otherLabel?: string;
  /** The category axis' labels. Points may carry their own `x` instead. */
  categories?: readonly PlassChartCategory[];
}

/**
 * Lengths, compared.
 *
 * A bar says *how much*, and it says it by being longer — which is the whole
 * reason its axis starts at zero and cannot be talked out of it. Crop the scale
 * and a bar twice as long stops meaning twice as much, and the reader has no
 * way to know it happened. Reach for a [PlLineChart](./line-chart) when what
 * matters is the shape of a change rather than the size of each value.
 *
 * Grouped bars answer "which series is bigger here"; stacked bars answer "what
 * is this total made of". They are different questions and the chart should be
 * asked only one of them at a time.
 */
export function PlBarChart({
  orientation = 'vertical',
  stacked = false,
  rounded = true,
  barSize,
  valueLabels = 'none',
  valueLabelColor = 'series',
  sort = 'none',
  maxCategories,
  otherLabel,
  series,
  categories,
  yAxis,
  format,
  locale,
  size: sizeProp,
  density: densityProp,
  ...props
}: PlBarChartProps) {
  const defaults = useDefaults();
  const size = sizeProp ?? defaults.size ?? 'md';
  const density = densityProp ?? defaults.density ?? 'default';
  const resolvedLocale = useLocale(locale);

  const horizontal = orientation === 'horizontal';
  const full = stacked === 'full';

  /* 100% stacking renormalises the data before anything is drawn, so the axis,
     the tooltip and the table all agree about what the number is. The original
     value survives as the point's label — a chart that can only tell you
     percentages has thrown away what it was given. */
  const words = useLabels();
  const other = otherLabel ?? words.chartOther;

  /* The order and the fold come first, because 100% stacking has to normalise
     what is actually going to be drawn: a category folded away afterwards would
     have taken its share of every other bar with it. Both are changes to the
     *data*, which is what lets the axis, the tooltip and the table agree with
     the picture about which categories there are. */
  const ranked = React.useMemo(
    () => rankCategories(series, categories, { sort, max: maxCategories, other }),
    [series, categories, sort, maxCategories, other]
  );

  const shown = React.useMemo<readonly PlassChartSeries[]>(
    () =>
      full
        ? stackToFull(ranked.series, (value) => writeChartValue(value, format, resolvedLocale))
        : ranked.series,
    [ranked.series, full, format, resolvedLocale]
  );

  return (
    <CartesianChart
      {...props}
      series={shown}
      categories={ranked.categories}
      format={format}
      locale={locale}
      size={size}
      density={density}
      horizontal={horizontal}
      stacked={stacked !== false}
      axisNamesValues={!full}
      yAxis={full ? { min: 0, max: 100, tickFormat: (value) => `${value}%`, ...yAxis } : yAxis}
      // A bar's length is its value, so zero is not optional.
      includeZero
      bandRatio={barBandRatio[density]}
      headroom={
        valueLabels === 'none'
          ? 0
          : horizontal
            ? barLabelRoom(
                shown,
                (value) => writeChartValue(value, format, resolvedLocale),
                chartFontSizes[size]
              )
            : 12
      }
    >
      {(context) => (
        <Bars
          context={context}
          stacked={stacked !== false}
          rounded={rounded}
          barSize={barSize ?? barMaxThickness[size]}
          valueLabels={valueLabels}
          valueLabelColor={valueLabelColor}
          size={size}
        />
      )}
    </CartesianChart>
  );
}

interface BarsProps {
  context: CartesianContext;
  stacked: boolean;
  rounded: boolean;
  barSize: number;
  valueLabels: PlassChartValueLabels;
  valueLabelColor: PlassChartLabelColor;
  size: PlassSize;
}

/**
 * The bars themselves, and the only part of a PlBarChart that is not the shared
 * frame.
 *
 * Two arrangements out of one loop: grouped bars split the band between the
 * visible series, stacked ones take the whole band and are pushed along by
 * whatever came before them. In both, the 2px between two touching marks is the
 * surface showing through and never a stroke — a border drawn around a bar is
 * ink that is not data.
 */
function Bars({
  context,
  stacked,
  rounded,
  barSize,
  valueLabels,
  valueLabelColor,
  size
}: BarsProps) {
  const {
    values,
    visible,
    colors,
    hovered,
    activeIndex,
    plot,
    band,
    horizontal,
    valuePx,
    categoryPx,
    scale,
    zeroPx,
    format
  } = context;

  const drawn = values
    .map((one, index) => ({ one, index }))
    .filter((entry) => visible[entry.index]);
  const lanes = stacked ? 1 : Math.max(1, drawn.length);

  const laneWidth = Math.min(barSize, Math.max(1, (band.band - markGap * (lanes - 1)) / lanes));
  const groupWidth = laneWidth * lanes + markGap * (lanes - 1);

  /* Where each stacked segment starts, kept per category and per sign: a
     negative segment grows down from zero while the positives grow up, or a
     series that dips takes a bite out of the one above it. */
  const positive: number[] = [];
  const negative: number[] = [];

  const within = (value: number) => Math.min(scale.max, Math.max(scale.min, value));

  // The same type as an axis tick. A value written on a mark is the same kind
  // of thing as one written under it, and two sizes of number on one chart
  // reads as two levels of importance that are not there.
  const labelSize = chartFontSizes[size];

  return (
    <g>
      {drawn.map(({ one, index }, lane) => {
        const color = colors[index];
        const dimmed = dimmedByHover(hovered, index, visible);
        const labelled = labelledPoints(one, valueLabels);

        return (
          <g key={index} opacity={dimmed ? 0.28 : 1} className={markTransitionClasses}>
            {one.map((value: ChartValue, category: number) => {
              if (value.value === null) {
                return null;
              }

              const centre = categoryPx(category);
              const offset = stacked
                ? 0
                : lane * (laneWidth + markGap) - groupWidth / 2 + laneWidth / 2;

              const base = stacked
                ? value.value >= 0
                  ? (positive[category] ?? 0)
                  : (negative[category] ?? 0)
                : 0;

              // Held to the axis, whose end the caller may have pinned short of
              // the bar: past it the bar would run over the labels.
              const from = valuePx(within(base));
              const to = valuePx(within(base + value.value));

              if (stacked) {
                if (value.value >= 0) {
                  positive[category] = base + value.value;
                } else {
                  negative[category] = base + value.value;
                }
              }

              // The gap between two stacked segments is taken off the far end of
              // each, so the stack still totals the right length and the seam is
              // the sheet rather than a line drawn on it.
              const shrink = stacked && base !== 0 ? markGap : 0;
              const length = Math.abs(to - from) - shrink;

              if (length <= 0) {
                return null;
              }

              const grows = to < from;
              const active = category === activeIndex;

              const path = horizontal
                ? barPath(
                    Math.min(from, to) + (grows ? 0 : shrink),
                    plot.top + centre + offset - laneWidth / 2,
                    length,
                    laneWidth,
                    rounded && !stacked ? barRadius : rounded ? barRadius / 2 : 0,
                    value.value >= 0 ? 'right' : 'left'
                  )
                : barPath(
                    plot.left + centre + offset - laneWidth / 2,
                    Math.min(from, to) + (grows ? 0 : shrink),
                    laneWidth,
                    length,
                    rounded && !stacked ? barRadius : rounded ? barRadius / 2 : 0,
                    value.value >= 0 ? 'up' : 'down'
                  );

              return (
                <g key={category}>
                  <path
                    d={path}
                    fill={value.color ?? color}
                    opacity={active ? 1 : 0.92}
                    className={markTransitionClasses}
                  />

                  {!labelled(category) ? null : (
                    // Always just past the data end, on the outside — which for
                    // a bar that grows downward means *below* it. Kept at the
                    // end rather than inside the fill so it never has to be
                    // white on one bar and ink on the next.
                    <text
                      x={
                        horizontal ? to + (value.value >= 0 ? 5 : -5) : plot.left + centre + offset
                      }
                      y={
                        horizontal
                          ? plot.top + centre + offset
                          : value.value >= 0
                            ? to - 5
                            : to + labelSize + 2
                      }
                      textAnchor={horizontal ? (value.value >= 0 ? 'start' : 'end') : 'middle'}
                      dominantBaseline={horizontal ? 'central' : undefined}
                      fontSize={labelSize}
                      fontWeight={600}
                      // In the bar's own colour, so a group of four labelled
                      // bars says which number belongs to which series without
                      // the reader counting along the group.
                      fill={valueLabelColor === 'ink' ? 'var(--plass-fg)' : (value.color ?? color)}
                      className="tabular-nums"
                    >
                      {value.label ?? format(value.value)}
                    </text>
                  )}
                </g>
              );
            })}
          </g>
        );
      })}

      {/* The baseline, redrawn over the bars. Every bar starts here and the line
          is what says so; under them it is half-hidden by the first pixel of
          each one. */}
      {horizontal ? (
        <line
          x1={zeroPx}
          x2={zeroPx}
          y1={plot.top}
          y2={plot.top + plot.height}
          stroke="var(--plass-chart-baseline)"
          strokeWidth={1}
        />
      ) : (
        <line
          x1={plot.left}
          x2={plot.left + plot.width}
          y1={zeroPx}
          y2={zeroPx}
          stroke="var(--plass-chart-baseline)"
          strokeWidth={1}
        />
      )}
    </g>
  );
}
