'use client';

import * as React from 'react';
import {
  CartesianChart,
  markTransitionClasses,
  type CartesianChartProps,
  type CartesianContext,
  type CartesianLayout,
  type ChartMark,
  type ChartTableName,
  type ChartTooltipItem
} from '../../internal/chart-frame.js';
import {
  bubbleRadius,
  compactNumber,
  dimmedByHover,
  formatCategory,
  markerRadii,
  markGap,
  markPath,
  markShapes,
  onAxis,
  pointX,
  seriesColor,
  toValues,
  writeChartValue,
  type MarkShape
} from '../../internal/chart.js';
import { useDefaults, useLocale } from '../../internal/defaults.js';
import { cx, srOnlyClasses } from '../../internal/styles.js';
import { textOf } from '../../internal/text.js';
import type { PlassChartAxis, PlassChartCategory, PlassChartSeries } from '../../types.js';

/**
 * How many series the palette can tell apart on a plot where any two marks may
 * end up side by side.
 *
 * Measured against this library's own eight slots rather than assumed. A
 * scatter has no reading order, so every pair has to clear the colour-vision
 * check and not only the pairs that happen to touch — and run that way the
 * palette separates three. Taking the first three, the closest pair under
 * deuteranopia is ΔE 64 on the light sheet and 51 on the dark one; add the
 * fourth and those fall to 4.9 and 2.8, which is no difference at all.
 *
 * Reordering does not buy a fourth without also making a scatter's series 1 a
 * different colour from every other chart's, which is the promise the palette
 * exists to keep.
 */
const separableSeries = 3;

/** Nothing smaller than this, or a small-but-real value disappears. */
const minBubble = 2;

/**
 * A point's x as the x axis writes it, for the card and the table.
 *
 * A number goes through the axis' own `tickFormat` when it has one and is
 * written compactly when it has not, as the ticks under it are, so `12345` is
 * `12.3K` on the card, in the table and along the axis alike. Never through
 * `format`, which belongs to the y: a currency applied to an axis of years
 * prints `$2,019`. A moment keeps the date every card writes, and anything else
 * is not on the plot at all and is written as it was given.
 */
function writeX(
  x: PlassChartCategory,
  index: number,
  tickFormat: PlassChartAxis['tickFormat'],
  locale: string | undefined
): string {
  if (typeof x !== 'number') {
    return formatCategory(x, locale);
  }

  return tickFormat ? textOf(tickFormat(x, index)) : compactNumber(x, locale);
}

export interface PlScatterChartProps extends CartesianChartProps {
  /**
   * What each mark is drawn as.
   *
   * - `auto` — the default. A circle while colour alone can carry identity, and
   *   a shape per series from the fourth on, because past three it cannot: two
   *   of the palette's hues are indistinguishable under deuteranopia, and a
   *   shape is the one channel a dot has going spare.
   * - `varied` — a shape per series always, in the fixed order circle, square,
   *   triangle, diamond, cross. Reach for it when the chart will be printed or
   *   read in greyscale.
   * - one of the five names — every mark the same shape. On four or more series
   *   this is opting out of the second channel; do it only when each series
   *   carries a `color` of its own.
   * @default 'auto'
   */
  shape?: MarkShape | 'varied' | 'auto';
  /**
   * The radius of a mark with no `z`, in pixels.
   * @default the `size` ladder — 4 at `md`
   */
  pointRadius?: number;
  /**
   * The radius of the largest bubble, in pixels. Everything else is scaled
   * under it by area.
   * @default a twelfth of the chart's height
   */
  maxRadius?: number;
}

/**
 * Two numbers per point, and whether they move together.
 *
 * Both axes measure, which is what makes this the only chart in the library
 * with no categories: there is no column a mark belongs to and no order the
 * points could be shuffled out of. A point with a `z` is drawn as a bubble and
 * one without it as a dot, so a scatter and a bubble chart are the same
 * component reading the same data — the third number is simply present or not.
 *
 * `x` must be a number or a `Date`. A string has no place on a number line, and
 * a chart of named things against one measure is a
 * [`PlBarChart`](./bar-chart).
 */
export function PlScatterChart({
  shape = 'auto',
  pointRadius,
  maxRadius,
  series,
  categories,
  size: sizeProp,
  xAxis,
  ...props
}: PlScatterChartProps) {
  const defaults = useDefaults();
  const size = sizeProp ?? defaults.size ?? 'md';
  const locale = useLocale(props.locale);
  const format = props.format;

  const dot = pointRadius ?? markerRadii[size];

  // The same unpacking and the same colours the frame works from, so the card
  // below describes exactly the point the frame drew.
  const values = React.useMemo(() => toValues(series), [series]);
  const colors = React.useMemo(() => series.map((one, index) => seriesColor(one, index)), [series]);

  /**
   * How much room the biggest mark needs, which is also how big it is allowed
   * to get, for a chart drawn `height` pixels tall.
   *
   * One number for both, and measured off the chart's *height* rather than off
   * the laid-out plot, because the two would otherwise chase each other: the
   * plot is only that size once the room has been taken out of it. The height
   * is known before the plot is laid out, the `height` asked for or the box's
   * own for a CSS length, which breaks the loop and makes the reserve exactly
   * the radius rather than a guess at it.
   */
  const reserve = React.useCallback(
    (height: number) => maxRadius ?? Math.max(dot + 2, height / 12),
    [maxRadius, dot]
  );

  /* Only the series taking a palette slot count against the ceiling: a caller
     who gave every series a colour of their own has already answered the
     question the ceiling exists to ask. */
  const palettes = series.reduce((count, one) => (one.color ? count : count + 1), 0);

  /** What every mark is when they are not being told apart by shape. */
  const plain: MarkShape = shape === 'auto' || shape === 'varied' ? 'circle' : shape;
  const varied = shape === 'varied' || (shape === 'auto' && palettes > separableSeries);

  const shapeOf = React.useCallback(
    (index: number): MarkShape =>
      // By its place in the array it was passed, exactly as the colour is, so
      // hiding a series from the legend cannot reshape the ones that are left.
      varied ? markShapes[index % markShapes.length] : plain,
    [varied, plain]
  );

  /**
   * Every mark, in the order the data was given.
   *
   * Which is deliberately not the order they are painted in — the arrow keys
   * walk this list, and walking a scatter largest-bubble-first would be walking
   * it in an order the reader has no way to anticipate.
   */
  const marks = React.useCallback(
    (layout: CartesianLayout): ChartMark[] => {
      const list: ChartMark[] = [];

      /* One `z` scale for the whole chart rather than one per series, and taken
         over every series rather than the visible ones. Two bubbles the same
         size have to mean the same number wherever they are, and a size that
         changes when a legend is clicked is the same broken promise as a colour
         that does. */
      let biggest = 0;

      layout.values.forEach((one) => {
        one.forEach((value) => {
          if (value.value !== null && value.z !== undefined && Number.isFinite(value.z)) {
            biggest = Math.max(biggest, value.z);
          }
        });
      });

      layout.values.forEach((one, index) => {
        if (!layout.visible[index]) {
          return;
        }

        one.forEach((value, at) => {
          if (value.value === null) {
            return;
          }

          const x = pointX(value, at, categories);

          /* Off the plot when an axis is pinned short of it, and then not a
             mark at all: drawn it would sit on the labels, and the pointer and
             the arrow keys would stop on it there. The table still lists it. */
          if (
            x === null ||
            !onAxis(layout.categoryScale?.fraction(x) ?? 0) ||
            !onAxis(layout.scale.fraction(value.value))
          ) {
            return;
          }

          list.push({
            series: index,
            index: at,
            x: layout.categoryValuePx(x),
            y: layout.valuePx(value.value),
            r:
              value.z === undefined
                ? dot
                : bubbleRadius(value.z, biggest, reserve(layout.height), minBubble)
          });
        });
      });

      return list;
    },
    [categories, dot, reserve]
  );

  /**
   * What the card and the live region say about a mark: its x, written as the
   * axis writes it, over its series and its y, as the frame writes a mark, and
   * on a bubble the z after the y in brackets. A point's own `label` stands in for its y and for nothing else,
   * so a labelled bubble is its label with the z after it.
   */
  const markTooltip = React.useCallback(
    (mark: ChartMark) => {
      const value = values[mark.series]?.[mark.index];

      if (!value || value.value === null) {
        return null;
      }

      const items: ChartTooltipItem[] = [
        {
          seriesIndex: mark.series,
          name: series[mark.series]?.name,
          color: value.color ?? colors[mark.series],
          value: value.value,
          formatted: writeChartValue(value.value, format, locale),
          label: value.label,
          aside: value.z === undefined ? undefined : writeChartValue(value.z, format, locale)
        }
      ];

      return {
        heading: writeX(
          value.x ?? categories?.[mark.index] ?? mark.index,
          mark.index,
          xAxis?.tickFormat,
          locale
        ),
        items
      };
    },
    [values, series, colors, categories, xAxis?.tickFormat, format, locale]
  );

  return (
    <CartesianChart
      {...props}
      series={series}
      categories={categories}
      size={size}
      xScale="value"
      xAxis={xAxis}
      marks={marks}
      markTooltip={markTooltip}
      markInset={reserve}
      // Neither axis is forced to zero. What a position encodes is a *place*,
      // so cropping a scale slides every mark by the same amount and the shape
      // of the cloud — which is the whole of what a scatter says — survives. A
      // bar's length is the case where that is not true, and this is not one.
      includeZero={false}
      swatch={(index, color) => (
        <svg viewBox="0 0 10 10" className="size-2.5 overflow-visible" aria-hidden="true">
          <path d={markPath(shapeOf(index), 5, 5, 4)} fill={color} />
        </svg>
      )}
      table={(id, name) => (
        <ScatterTable
          id={id}
          {...name}
          series={series}
          categories={categories}
          xLabel={xAxis?.label}
          yLabel={props.yAxis?.label}
          xFormat={xAxis?.tickFormat}
          locale={locale}
          format={format}
        />
      )}
    >
      {(context) => <ScatterMarks context={context} shapeOf={shapeOf} />}
    </CartesianChart>
  );
}

interface MarksProps {
  context: CartesianContext;
  shapeOf: (index: number) => MarkShape;
}

/**
 * The marks, and the only part of a PlScatterChart that is not the shared
 * frame.
 *
 * Painted largest first, which is the whole of what keeps a bubble chart
 * readable: a small bubble sitting inside a big one is invisible if the big one
 * is drawn on top of it, and the usual fix — dropping every fill to half alpha
 * — would undo the contrast the palette was solved for. Paint order costs
 * nothing and takes nothing away.
 */
function ScatterMarks({ context, shapeOf }: MarksProps) {
  const { marks, values, colors, visible, hovered, activeMark } = context;

  const painted = React.useMemo(() => [...marks].sort((a, b) => b.r - a.r), [marks]);

  return (
    <g>
      {painted.map((mark) => {
        const value = values[mark.series]?.[mark.index];
        const dimmed = dimmedByHover(hovered, mark.series, visible);
        const active = activeMark?.series === mark.series && activeMark?.index === mark.index;

        return (
          <path
            key={`${mark.series}-${mark.index}`}
            d={markPath(shapeOf(mark.series), mark.x, mark.y, mark.r)}
            fill={value?.color ?? colors[mark.series]}
            // The surface showing through, not a stroke drawn around the mark —
            // which is what keeps two overlapping dots two dots, and is part of
            // the hit target rather than only spacing.
            stroke="var(--plass-chart-gap)"
            strokeWidth={markGap}
            opacity={dimmed ? 0.28 : 1}
            className={markTransitionClasses}
            // A pixel bigger under the crosshair, and the pixel is a `scale`
            // because the size of an arbitrary shape lives inside `d`, which
            // nothing can travel along. The origin is the point the mark is
            // pinned to rather than the middle of its own bounding box, so a
            // triangle grows where it stands instead of drifting as it grows.
            style={{
              transformBox: 'view-box',
              transformOrigin: `${mark.x}px ${mark.y}px`,
              scale: active && mark.r > 0 ? (mark.r + 1) / mark.r : 1
            }}
          />
        );
      })}
    </g>
  );
}

interface TableProps extends ChartTableName {
  id: string;
  series: readonly PlassChartSeries[];
  categories?: readonly PlassChartCategory[];
  xLabel?: React.ReactNode;
  yLabel?: React.ReactNode;
  xFormat?: PlassChartAxis['tickFormat'];
  locale?: string;
  format?: Intl.NumberFormatOptions;
}

/**
 * The scatter, as a table.
 *
 * A row per point rather than the frame's grid of categories against series,
 * because there are no categories to put down the side: two points that are
 * both the fifth of their series have nothing whatever to do with each other,
 * and a table that filed them in one row would be inventing a relationship.
 *
 * The columns are named from the axis labels when there are any, and `x`, `y`
 * and `z` when there are not — the names the data model itself uses, which is
 * the honest fallback for a heading nobody supplied. The `x` is written as the
 * axis and the card write it, and `y` and `z` as every chart writes a value.
 */
function ScatterTable({
  id,
  caption,
  labelledBy,
  series,
  categories,
  xLabel,
  yLabel,
  xFormat,
  locale,
  format
}: TableProps) {
  const sized = series.some((one) =>
    one.data.some((datum) => typeof datum === 'object' && datum !== null && datum.z !== undefined)
  );

  return (
    <table id={id} className={cx(srOnlyClasses)} aria-labelledby={labelledBy}>
      {caption ? <caption>{caption}</caption> : null}
      <thead>
        <tr>
          <th scope="col" />
          <th scope="col">{xLabel ?? 'x'}</th>
          <th scope="col">{yLabel ?? 'y'}</th>
          {sized ? <th scope="col">z</th> : null}
        </tr>
      </thead>
      <tbody>
        {series.flatMap((one, index) =>
          one.data.map((datum, at) => {
            const point = typeof datum === 'object' && datum !== null ? datum : null;
            const y = point ? point.y : typeof datum === 'number' ? datum : null;
            const x = point?.x ?? categories?.[at] ?? at;

            return (
              <tr key={`${index}-${at}`}>
                <th scope="row">{one.name ?? index + 1}</th>
                <td>{writeX(x, at, xFormat, locale)}</td>
                {/* A point's own label in place of its y, as on the card and on
                    every other chart's table. A `null` is a gap and prints as
                    an empty cell, exactly as it does there too. A zero written
                    here would be the one place the library reported missing
                    data as a number. */}
                <td>
                  {point?.label !== undefined
                    ? point.label
                    : y === null || !Number.isFinite(y)
                      ? ''
                      : writeChartValue(y, format, locale)}
                </td>
                {sized ? (
                  <td>{point?.z === undefined ? '' : writeChartValue(point.z, format, locale)}</td>
                ) : null}
              </tr>
            );
          })
        )}
      </tbody>
    </table>
  );
}
