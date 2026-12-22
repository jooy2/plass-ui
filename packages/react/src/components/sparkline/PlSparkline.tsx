'use client';

import * as React from 'react';
import {
  areaPath,
  barMaxThickness,
  barPath,
  barRadius,
  extentOf,
  linePath,
  lineWidths,
  markerRadii,
  markGap,
  pinnedEnds,
  resolveColor,
  sparklineHeights,
  toValue,
  writeChartValue
} from '../../internal/chart.js';
import { useMeasuredSize, type ChartBaseProps } from '../../internal/chart-frame.js';
import { useDefaults, useLocale } from '../../internal/defaults.js';
import { cx, srOnlyClasses } from '../../internal/styles.js';
import type { PlassChartCurve, PlassChartDatum, PlassColor, PlassSize } from '../../types.js';

export interface PlSparklineProps
  extends
    Omit<React.ComponentPropsWithoutRef<'div'>, 'color' | 'children'>,
    Pick<ChartBaseProps, 'initialWidth'> {
  /** The values. `null` is a gap, exactly as it is on every other chart. */
  data: readonly PlassChartDatum[];
  /**
   * Which mark. A line for a trend, an area for a quantity, bars for a count of
   * discrete things — the same three sentences the full charts say, at a size
   * where nothing else is being said at all.
   * @default 'line'
   */
  shape?: 'line' | 'area' | 'bar';
  /** How the line gets from one point to the next. @default 'linear' */
  curve?: PlassChartCurve;
  /**
   * How tall the strip is. Sized against the line of text it sits beside rather
   * than against the page — a sparkline is a word in a sentence, not a picture.
   * @default 'md'
   */
  size?: PlassSize;
  /**
   * The mark's colour. A `PlassColor` family, or any CSS colour.
   *
   * Unlike the full charts this one takes it directly: a sparkline has exactly
   * one series and no legend, so there is nothing for a palette to hand out.
   * @default the first chart slot
   */
  color?: PlassColor | (string & {});
  /**
   * Puts a dot on the last point. The one direct label a strip this small has
   * room for, and it says where the series ended up.
   * @default false
   */
  endDot?: boolean;
  /**
   * Draws a rule across the strip at this value — a target, a budget, last
   * year's average. The one piece of context a sparkline can carry.
   */
  baseline?: number;
  /**
   * The bottom of the scale. Left out, the strip fills itself with its own
   * range, which is what makes a sparkline legible at twenty pixels tall — and
   * what makes two of them side by side incomparable. Pass the same `min` and
   * `max` to a row of them and they become a small-multiples chart.
   */
  min?: number;
  /** And the top of it. */
  max?: number;
  /**
   * How wide. Fills its container by default.
   *
   * A number is the width the strip is drawn at from the first render, the
   * server's included, so `initialWidth` only matters for any other length.
   */
  width?: number | string;
  /**
   * A name for the strip, read out in place of it.
   *
   * An `aria-label` names the strip in its place and an `aria-labelledby`
   * outranks both. With none of the three the strip is decoration, and is
   * taken off the accessibility tree.
   */
  label?: string;
}

/**
 * A chart with everything taken away except the shape.
 *
 * No axes, no grid, no legend, no tooltip — it is not a small chart, it is a
 * different thing: a word-sized picture that goes inside a sentence, beside a
 * [`PlStat`](../display/stat), or in a table cell, and says which way something
 * has been going. Every number it could label is one the surrounding text
 * already has, which is why it labels none of them.
 *
 * It scales itself to its own range, so the strip is always full. That is what
 * makes it readable this small and it is also the trap: two sparklines side by
 * side are drawn on two different scales unless they are given the same `min`
 * and `max`.
 */
export const PlSparkline = /* @__PURE__ */ React.forwardRef<HTMLDivElement, PlSparklineProps>(
  function PlSparkline(
    {
      data,
      shape = 'line',
      curve = 'linear',
      size: sizeProp,
      color,
      endDot = false,
      baseline,
      min,
      max,
      width: widthProp,
      initialWidth,
      label,
      'aria-label': ariaLabel,
      'aria-labelledby': ariaLabelledBy,
      'aria-describedby': ariaDescribedBy,
      className,
      style,
      ...props
    },
    ref
  ) {
    const defaults = useDefaults();
    const locale = useLocale();
    const size = sizeProp ?? defaults.size ?? 'md';

    const hostRef = React.useRef<HTMLDivElement>(null);
    const { width: measured, guessed } = useMeasuredSize(hostRef, initialWidth);
    const id = React.useId().replace(/:/g, '');

    /* What the strip is called: a caller's reference, then their words in
       `label`'s place, then `label`, as on every chart. Taken here rather than
       left on the box, a `<div>` with no role, where they would name nothing,
       and a caller's description with them. Any of the three makes the strip
       a picture that owes its reader the values; with none it is decoration,
       which nothing describes. */
    const name = ariaLabel || label;
    const named = Boolean(ariaLabelledBy || name);

    const values = React.useMemo(() => data.map(toValue), [data]);
    const height = sparklineHeights[size];
    const stroke = lineWidths[size];
    const radius = markerRadii[size];

    const extent = extentOf([values], false);
    const ends = pinnedEnds(min, max);
    // The end left free gives way to a pinned one past all of the data, or the
    // strip would be drawn upside down.
    const low =
      ends.min ??
      Math.min(extent ? Math.min(extent.min, baseline ?? extent.min) : 0, ends.max ?? Infinity);
    const high =
      ends.max ??
      Math.max(extent ? Math.max(extent.max, baseline ?? extent.max) : 1, ends.min ?? -Infinity);
    const span = high - low || 1;

    const fixed = typeof widthProp === 'number';
    const width = fixed ? widthProp : measured;
    const fill = resolveColor(color ?? 'var(--plass-chart-1)');

    // The stroke straddles the path, so the drawable band comes in by half of
    // it at both ends — otherwise the highest and lowest points are shaved off
    // by the edge of the box.
    const inset = shape === 'bar' ? 0 : stroke / 2 + (endDot ? radius : 0);
    const usable = Math.max(1, height - inset * 2);

    const y = (value: number) => inset + (1 - (value - low) / span) * usable;
    const step = values.length > 1 ? width / (values.length - 1) : width;

    const points = values.map((value, index) =>
      value.value === null ? null : { x: index * step, y: y(value.value) }
    );

    /** The last point that is actually a point — where the end dot goes. */
    const lastIndex = (() => {
      for (let index = values.length - 1; index >= 0; index--) {
        if (values[index].value !== null) {
          return index;
        }
      }

      return -1;
    })();

    /* Whether the end dot has a place in the strip. A value outside a pinned
       `min` or `max` is cut away with the rest of the marks below, and a dot
       left standing past the edge would be the one part of it still seen. */
    const lastValue = lastIndex >= 0 ? values[lastIndex].value : null;
    const endShown = lastValue !== null && lastValue >= low && lastValue <= high;

    const slot = width / Math.max(1, values.length);
    const barWidth = Math.min(barMaxThickness[size] / 2, Math.max(1, slot - markGap));
    // Where a bar grows from: zero, or the end of the scale nearest zero when the
    // whole scale is on one side of it, so bars that are all below zero hang from
    // the top of the strip instead of from a zero above it.
    const foot = y(Math.min(Math.max(low, 0), high));

    // Where a bar's box starts. A value at the foot is still drawn a pixel tall,
    // and that pixel stays inside the strip: below the foot, or above it when the
    // foot is the bottom edge, as it is under the lowest value of a series above
    // zero.
    const barTop = (value: number) => {
      const top = Math.min(y(value), foot);

      return Math.abs(y(value) - foot) < 1 ? Math.min(top, height - 1) : top;
    };

    return (
      <div
        ref={ref}
        className={cx('relative block', className ?? undefined)}
        style={{ width: widthProp ?? '100%', height, ...style }}
        {...props}
      >
        <div
          ref={hostRef}
          className={cx('absolute inset-0', guessed && !fixed && 'overflow-hidden')}
        >
          {width > 0 && values.length > 0 ? (
            <svg
              width={width}
              height={height}
              viewBox={`0 0 ${width} ${height}`}
              role={named ? 'img' : 'presentation'}
              aria-labelledby={ariaLabelledBy || undefined}
              aria-label={name || undefined}
              aria-describedby={named ? ariaDescribedBy || undefined : undefined}
              aria-hidden={named ? undefined : true}
              className="block overflow-visible"
            >
              <defs>
                {/* The strip's own height, and room to either side. A value
                    outside a pinned `min` or `max` is cut at the edge rather
                    than drawn past it — a bar for 2 under a `min` of 5 is not
                    seen at all. Only the height is held: the round ends of the
                    line are meant to reach past the two sides, and a range left
                    to itself never reaches past the top or the bottom, so
                    nothing inside it is cut. */}
                <clipPath id={`${id}-strip`}>
                  <rect x={-width} y={0} width={width * 3} height={height} />
                </clipPath>
                {shape === 'area' ? (
                  <linearGradient id={`${id}-fill`} x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor={`color-mix(in oklab, ${fill} 32%, transparent)`} />
                    <stop
                      offset="100%"
                      stopColor={`color-mix(in oklab, ${fill} 2%, transparent)`}
                    />
                  </linearGradient>
                ) : null}
              </defs>

              <g clipPath={`url(#${id}-strip)`}>
                {shape === 'area' ? (
                  <path d={areaPath(points, height, curve)} fill={`url(#${id}-fill)`} />
                ) : null}

                {baseline !== undefined ? (
                  <line
                    x1={0}
                    x2={width}
                    y1={y(baseline)}
                    y2={y(baseline)}
                    stroke="var(--plass-chart-baseline)"
                    strokeWidth={1}
                  />
                ) : null}

                {shape === 'bar' ? (
                  values.map((value, index) =>
                    value.value === null ? null : (
                      <path
                        key={index}
                        d={barPath(
                          index * slot + (slot - barWidth) / 2,
                          barTop(value.value),
                          barWidth,
                          Math.max(1, Math.abs(y(value.value) - foot)),
                          barRadius / 2,
                          value.value >= 0 ? 'up' : 'down'
                        )}
                        fill={value.color ?? fill}
                      />
                    )
                  )
                ) : (
                  <path
                    d={linePath(points, curve)}
                    fill="none"
                    stroke={fill}
                    strokeWidth={stroke}
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                )}
              </g>

              {/* Outside the cut, because its ring may reach a pixel past the
                  strip at its extremes and that pixel is not a value; the value
                  itself is held to the strip by `endShown`. */}
              {endDot && endShown && shape !== 'bar' ? (
                <circle
                  cx={points[lastIndex]!.x}
                  cy={points[lastIndex]!.y}
                  r={radius}
                  fill={fill}
                  stroke="var(--plass-chart-gap)"
                  strokeWidth={markGap}
                />
              ) : null}
            </svg>
          ) : null}
        </div>

        {/* The numbers, for the readers the strip does not reach. A sparkline is
            a picture of a trend and nothing else, so what it owes is the values
            — not a description of the shape they happen to make — written as
            every chart writes a value it was given no `format` for. */}
        {named ? (
          <span className={srOnlyClasses}>
            {values
              .map((value) =>
                value.value === null ? '—' : writeChartValue(value.value, undefined, locale)
              )
              .join(', ')}
          </span>
        ) : null}
      </div>
    );
  }
);
