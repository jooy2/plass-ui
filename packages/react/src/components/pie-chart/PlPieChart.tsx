'use client';

import * as React from 'react';
import {
  ChartDataTable,
  ChartLegendBar,
  ChartStatus,
  ChartSurface,
  ChartTooltipPanel,
  chartTableName,
  givenHeight,
  markTransitionClasses,
  useMeasuredSize,
  useVisibility,
  type ChartBaseProps,
  type ChartTooltipItem
} from '../../internal/chart-frame.js';
import {
  arcPath,
  categoryAt,
  chartFontSizes,
  compactNumber,
  dimmedByHover,
  formatCategory,
  markGap,
  plotHeights,
  seriesColor,
  toValue
} from '../../internal/chart.js';
import { useDefaults, useLocale } from '../../internal/defaults.js';
import { numberFormatter } from '../../internal/format.js';
import { useLabels } from '../../internal/labels.js';
import { cx, metaTextClasses, srOnlyClasses } from '../../internal/styles.js';
import type {
  PlassChartCategory,
  PlassChartDatum,
  PlassChartLegend,
  PlassChartSeries,
  PlassChartTooltip
} from '../../types.js';

/** How much of the middle is cut out, per shape, when the caller says nothing. */
const holes = { pie: 0, donut: 0.62, semi: 0.62 } as const;

/** Keeps a number inside a range, whatever a caller passed. */
const clamp = (value: number, low: number, high: number) => Math.min(high, Math.max(low, value));

export interface PlPieChartProps extends ChartBaseProps {
  /**
   * The slices. Numbers, or points that carry their own name and colour.
   *
   * One series and not an array of them, because that is what a pie *is*: the
   * slices are the entities here, so each one takes a palette slot of its own
   * and the legend lists them rather than listing series.
   */
  data: readonly PlassChartDatum[];
  /** What each slice is called. Points may carry their own `x` instead. */
  categories?: readonly PlassChartCategory[];
  /**
   * - `pie` — a filled disc. The default.
   * - `donut` — a ring, with room in the middle for the total.
   * - `semi` — half a ring, opened along the bottom. For a gauge, or for a
   *   dashboard tile that is wider than it is tall.
   * @default 'pie'
   */
  shape?: 'pie' | 'donut' | 'semi';
  /**
   * Where the first slice starts, in degrees clockwise from twelve o'clock.
   * Ignored by `semi`, which is defined by where it opens.
   * @default 0
   */
  startAngle?: number;
  /**
   * How much of the middle is cut out, as a fraction of the radius: `0` is a
   * filled disc and `0.8` is a thin band. Clamped to `0`–`0.95`.
   *
   * `shape` already picks one — nothing for a `pie`, and a little under two
   * thirds for a `donut` and a `semi`, which is the proportion that leaves a
   * ring thick enough to read a colour off and a hole big enough to put the
   * total in. This is for when the hole has a particular job: a wider one for a
   * two-line readout, a narrower one on a small dashboard tile. Setting it on a
   * `pie` opens a hole in one, which is a `donut` by another name.
   */
  innerRadius?: number;
  /**
   * The gap between two neighbouring slices, in degrees. Clamped to `0`–`10`.
   *
   * Left alone it is the 2px the library puts between any two marks, worked out
   * at the rim — so the gap is a constant *on screen* rather than a constant in
   * the data, and a small pie is not drawn with the same sliver of surface a
   * large one gets. Widen it to make a ring read as separate segments; `0`
   * closes it, which is what a pie of two or three slices usually wants.
   *
   * A slice narrower than twice the gap keeps none of it, or a one-degree
   * sliver would invert and draw the whole circle instead of nothing.
   */
  padAngle?: number;
  /**
   * What goes in the hole. A `donut` or a `semi` with nothing in the middle is
   * a pie with a bite out of it; the total, or the one figure the chart is
   * about, is what the ring was drawn around.
   */
  center?: React.ReactNode;
  /**
   * Writes each slice's share on it, where the slice is wide enough for the
   * text to fit with room either side. A label that does not fit is dropped
   * rather than clipped — the tooltip and the table still have it.
   *
   * The number written is the **share**, not the value: a share is what a pie
   * is a picture of, and the value is one hover away.
   * @default 'none'
   */
  valueLabels?: 'none' | 'all';
}

/**
 * Parts of a whole, at a glance.
 *
 * The narrowest chart in the library and the easiest one to misuse. An angle is
 * a poor thing to compare — two slices within a few percent of each other are
 * indistinguishable, and a reader cannot rank six of them — so the pie is right
 * for exactly one question: *is one of these most of it?* Anything finer than
 * that, and anything past six slices, is a [`PlBarChart`](./bar-chart).
 *
 * A slice's colour follows the slice and not its size, so a chart that is
 * refiltered or resorted keeps every category the colour it had.
 */
export function PlPieChart({
  data,
  categories,
  shape = 'pie',
  startAngle = 0,
  innerRadius,
  padAngle,
  center,
  valueLabels = 'none',
  height,
  initialWidth,
  format,
  locale: localeProp,
  label,
  'aria-label': ariaLabel,
  'aria-labelledby': ariaLabelledBy,
  'aria-describedby': ariaDescribedBy,
  legend,
  tooltip,
  empty,
  size: sizeProp,
  variant = 'ghost',
  padded = false,
  className,
  ...box
}: PlPieChartProps) {
  const defaults = useDefaults();
  const size = sizeProp ?? defaults.size ?? 'md';
  const locale = useLocale(localeProp);

  const hostRef = React.useRef<HTMLDivElement>(null);
  const { width, height: measuredHeight, guessed } = useMeasuredSize(hostRef, initialWidth);
  const words = useLabels();
  const tableId = React.useId();
  const summaryId = React.useId();
  const emptyId = React.useId();
  const centreId = React.useId();

  const formatValue = React.useCallback(
    (value: number) =>
      format ? numberFormatter(locale, format).format(value) : compactNumber(value, locale),
    [format, locale]
  );

  const values = React.useMemo(() => data.map(toValue), [data]);

  /* A pie's slices are what the legend, the visibility and the palette are all
     keyed on, so they are turned into one-value series here. That is not a
     workaround: everywhere else in the library the thing that gets a colour and
     a legend row is a series, and a slice is playing exactly that part. */
  const slices = React.useMemo<PlassChartSeries[]>(
    () =>
      values.map((value, index) => ({
        name: formatCategory(categoryAt(index, categories, [values]), locale),
        data: [data[index]],
        color: value.color
      })),
    [values, categories, data, locale]
  );

  const legendOptions: PlassChartLegend =
    legend === false
      ? { interactive: false }
      : legend === true || legend === undefined
        ? {}
        : legend;
  const showLegend = legend !== false && slices.length > 1;
  const legendSide = legendOptions.side ?? 'bottom';

  const visibility = useVisibility(slices, showLegend && legendOptions.interactive !== false);

  /* The slice being read, held by the key of its legend entry rather than by
     its place, so a slice leaving the data ahead of it does not move the
     reading onto whichever slice takes its place. */
  const [activeKey, setActiveKey] = React.useState<string | null>(null);
  const setActive = (index: number | null) =>
    setActiveKey(index === null ? null : (visibility.keys[index] ?? null));

  const colors = slices.map((slice, index) => seriesColor(slice, index));

  const total = values.reduce(
    (sum, value, index) =>
      visibility.visible[index] && value.value !== null ? sum + Math.abs(value.value) : sum,
    0
  );

  const semi = shape === 'semi';
  // A CSS length is drawn at the height the box is measured at, and at none
  // until then, which leaves the pie undrawn.
  const fixedHeight = givenHeight(height, plotHeights[size]);
  const plotHeight = fixedHeight ?? measuredHeight ?? 0;
  const fontSize = chartFontSizes[size];

  const tooltipOptions: PlassChartTooltip =
    tooltip === false ? { mode: 'none' } : tooltip === true || tooltip === undefined ? {} : tooltip;
  const tooltipOff = tooltipOptions.mode === 'none';

  // A semicircle gets the *whole* height as its radius rather than half of it —
  // it only draws the top half, so reserving room for the bottom one would leave
  // a blank band under the chart. Its centre then sits below the middle of the
  // box by half a radius, which puts the arc itself in the middle: pinned to the
  // bottom edge instead, a wide card would draw a thin band with an empty half
  // above it.
  const centreX = width / 2;
  const outer = Math.max(0, Math.min(width / 2, semi ? plotHeight : plotHeight / 2) - 2);
  const centreY = semi ? Math.min(plotHeight, plotHeight / 2 + outer / 2) : plotHeight / 2;
  const inner = outer * clamp(innerRadius ?? holes[shape], 0, 0.95);

  // Decided by the data alone. The box has no width on a server and before the
  // first measurement, and a pie that said "nothing here" until then would say
  // it to a crawler, and would leave the table out of the page it rendered.
  const nothing = total <= 0;

  // Whether the caller's content is in the hole, which a pie without one never
  // has, and an empty ring never has either: it draws no ring, and its empty
  // state's words sit where the hole would be. The drawing and the description
  // both ask, so they cannot disagree.
  const centred = !nothing && Boolean(center) && inner > 0;

  // The 2px between two slices, as the angle that subtends it at the rim. Wider
  // for a small pie than for a large one, which is the point: the gap is a
  // constant on screen, not a constant in the data. A caller who names one is
  // naming the angle itself, which is how a ring is made to read as segments.
  const pad =
    padAngle === undefined
      ? outer > 0
        ? Math.min(4, (markGap / outer) * (180 / Math.PI))
        : 0
      : clamp(padAngle, 0, 10);
  const sweep = semi ? 180 : 360;
  const from = semi ? -90 : startAngle;

  const arcs: {
    index: number;
    start: number;
    end: number;
    value: number;
    share: number;
  }[] = [];

  let angle = from;

  values.forEach((value, index) => {
    if (!visibility.visible[index] || value.value === null || value.value === 0) {
      return;
    }

    const share = Math.abs(value.value) / total;
    const span = share * sweep;

    arcs.push({ index, start: angle, end: angle + span, value: value.value, share });
    angle += span;
  });

  /* A slice that no longer draws an arc, because it left the data or is now
     worth nothing or a gap, has nothing left to read, so the reading is let go
     rather than reading it as "0 · 0%" with every other slice faded for it.
     Let go in the render that finds it gone, and React renders again before
     anything is painted. A slice that still draws one goes on being read,
     wherever it has moved to. */
  const held = activeKey === null ? -1 : visibility.keys.indexOf(activeKey);
  const active = arcs.some((arc) => arc.index === held) ? held : null;

  if (activeKey !== null && active === null) {
    setActiveKey(null);
  }

  /* A slice's value and what part of the whole it is, which is the reading a
     sighted reader takes from the angle. One writing of it, because the tooltip
     and the summary a screen reader is handed have to agree. */
  const share = (value: number) =>
    `${formatValue(value)} · ${
      Math.round(((Math.abs(value) / total) * 100 + Number.EPSILON) * 10) / 10
    }%`;

  const items: ChartTooltipItem[] =
    active === null
      ? []
      : [
          {
            seriesIndex: active,
            name: slices[active]?.name,
            color: values[active]?.color ?? colors[active],
            value: values[active]?.value ?? null,
            formatted: share(values[active]?.value ?? 0),
            label: values[active]?.label
          }
        ];

  /* What the card writes and the live region reads. The slice's name heads
     both, so the row beside the swatch is only what the slice is worth: under
     its name as well, the name would be written twice and read twice, "Search,
     Search: 40 · 40%". A caller's own `tooltip.render` is still handed the
     slice with its name, and lays the two out itself. */
  const said = items.map((item) => ({ ...item, name: undefined }));

  return (
    <ChartSurface
      {...box}
      size={size}
      variant={variant}
      padded={padded}
      className={className}
      legendSide={legendSide}
      legend={
        showLegend ? (
          <ChartLegendBar
            series={slices}
            colors={colors}
            options={legendOptions}
            visibility={visibility}
            size={size}
            values={
              legendOptions.showValue
                ? values.map((value) =>
                    value.value === null ? undefined : formatValue(value.value)
                  )
                : undefined
            }
          />
        ) : null
      }
      table={
        nothing ? null : (
          <ChartDataTable
            id={tableId}
            {...chartTableName({
              label,
              'aria-label': ariaLabel,
              'aria-labelledby': ariaLabelledBy
            })}
            categories={slices.map((slice) => slice.name ?? '')}
            // The value column is headed by the words the chart is named by,
            // an `aria-label` in `label`'s place, and by nothing for a chart
            // named by reference or not at all: the table's one series is the
            // chart itself, and "1", a series' place, would be a name nobody
            // gave it.
            series={[{ name: ariaLabel ?? label ?? '', data }]}
            values={[values]}
            format={formatValue}
            locale={locale}
          />
        )
      }
    >
      {/* Two children rather than one: the readout under the picture has to be
          a *sibling* of it and not a child — see `ChartStatus`. */}
      {/* eslint-disable-next-line jsx-a11y/no-noninteractive-element-interactions -- the chart is a picture whose numbers are in the table beside it, and it takes the focus so the arrow keys can walk its tooltip from mark to mark */}
      <div
        ref={hostRef}
        role="img"
        tabIndex={nothing ? undefined : 0}
        // A caller's reference, then their words in `label`'s place, then
        // `label`, as on every chart: see `CartesianChart`.
        aria-labelledby={ariaLabelledBy}
        aria-label={ariaLabel ?? label ?? words.chart}
        // A caller's description first, taken off the box as the name is.
        // What the hole holds and the empty state's words are inside the
        // picture, so they are read only through this reference: the centre
        // ahead of the slices, as it is the figure the ring was drawn around,
        // and the empty state's words in place of them.
        aria-describedby={cx(
          ariaDescribedBy,
          nothing ? emptyId : centred ? `${centreId} ${summaryId}` : summaryId
        )}
        onPointerLeave={() => setActive(null)}
        onBlur={() => setActive(null)}
        onKeyDown={(event) => {
          // With the tooltip off there is nothing to read, as on every other
          // chart, so no key is taken and every one goes on to what the chart
          // sits in.
          if (tooltipOff) {
            return;
          }

          if (event.key === 'Escape' && active !== null) {
            // Only while a slice is being read, as on every other chart: with
            // nothing to clear, the key belongs to the sheet the chart sits in,
            // and with something to clear, the first press closes the readout
            // and not that sheet as well.
            setActive(null);
            event.stopPropagation();
            event.preventDefault();

            return;
          }

          if (event.key !== 'ArrowRight' && event.key !== 'ArrowLeft') {
            return;
          }

          const order = arcs.map((arc) => arc.index);

          if (order.length === 0) {
            return;
          }

          const at = active === null ? -1 : order.indexOf(active);
          const forward = event.key === 'ArrowRight';
          // Nothing read yet: forward starts at the first, and back at the last.
          const next =
            at === -1
              ? forward
                ? 0
                : order.length - 1
              : (at + (forward ? 1 : -1) + order.length) % order.length;

          setActive(order[next]);
          event.preventDefault();
        }}
        className={cx(
          'relative w-full rounded-(--plass-radius-xs)',
          'focus-visible:[outline:2px_solid_var(--p-ring)] focus-visible:outline-offset-2',
          guessed && 'overflow-hidden'
        )}
        style={{ height: fixedHeight ?? height }}
      >
        {nothing ? (
          <div
            id={emptyId}
            className={cx(
              'flex h-full items-center justify-center text-(--plass-muted-fg)',
              metaTextClasses[size]
            )}
          >
            {empty ?? words.empty}
          </div>
        ) : width > 0 && outer > 0 ? (
          <svg
            width={width}
            height={plotHeight}
            viewBox={`0 0 ${width} ${plotHeight}`}
            aria-hidden="true"
            className="block"
          >
            {arcs.map((arc) => {
              const dimmed =
                dimmedByHover(visibility.hovered, arc.index, visibility.visible) ||
                (active !== null && active !== arc.index);

              // The pad is taken off both ends and never off a slice narrower
              // than two of it, or a one-degree sliver inverts and draws the
              // whole circle instead of nothing. A slice on its own has no
              // neighbour to be parted from, and gets no gap either.
              const room = arcs.length > 1 && arc.end - arc.start > pad * 2 ? pad / 2 : 0;

              return (
                <path
                  key={arc.index}
                  d={arcPath(centreX, centreY, outer, inner, arc.start + room, arc.end - room)}
                  fill={values[arc.index].color ?? colors[arc.index]}
                  opacity={dimmed ? 0.32 : 1}
                  onPointerEnter={tooltipOff ? undefined : () => setActive(arc.index)}
                  className={markTransitionClasses}
                />
              );
            })}

            {valueLabels === 'all'
              ? arcs.map((arc) => {
                  const middle = ((arc.start + arc.end) / 2 - 90) * (Math.PI / 180);
                  const radius = inner > 0 ? (inner + outer) / 2 : outer * 0.68;
                  const text = `${Math.round(arc.share * 100)}%`;

                  // Measured before it is placed: a label wider than the slice
                  // is dropped, never clipped and never spilled over the
                  // neighbour it would then be labelling.
                  const room = (arc.end - arc.start) * (Math.PI / 180) * radius;

                  if (room < fontSize * 2 || outer - inner < fontSize * 1.6) {
                    return null;
                  }

                  return (
                    <text
                      key={arc.index}
                      x={centreX + radius * Math.cos(middle)}
                      y={centreY + radius * Math.sin(middle)}
                      textAnchor="middle"
                      dominantBaseline="central"
                      fontSize={fontSize}
                      fontWeight={600}
                      // Inside a filled mark is the one place a label wears
                      // something other than an ink token, and it is the sheet's
                      // own colour rather than white: a pale slice would swallow
                      // white and the label would be gone.
                      fill="var(--plass-surface)"
                      className="tabular-nums"
                    >
                      {text}
                    </text>
                  );
                })
              : null}
          </svg>
        ) : null}

        {centred ? (
          <div
            id={centreId}
            className="pointer-events-none absolute flex flex-col items-center justify-center text-center"
            // The box is the same either way round: its centre is the plot's
            // own centre, so measuring from the start edge and from the left
            // edge land in exactly the same place.
            style={{
              insetInlineStart: centreX - inner,
              top: centreY - inner,
              width: inner * 2,
              height: semi ? inner : inner * 2
            }}
          >
            {center}
          </div>
        ) : null}

        {active !== null && !tooltipOff ? (
          tooltipOptions.render ? (
            <div className="pointer-events-none absolute top-0 start-1/2 z-10">
              {tooltipOptions.render({
                index: active,
                category: slices[active]?.name ?? active,
                items
              })}
            </div>
          ) : (
            <ChartTooltipPanel
              heading={slices[active]?.name}
              items={said}
              x={centreX}
              y={8}
              flip={false}
              size={size}
            />
          )
        ) : null}
      </div>

      {/* Every slice and its share, which is the reading a sighted reader takes
          from the angles — and not the table, which `aria-describedby` would
          flatten into one string of every value, ahead of anything else, on
          every focus. The table is a sibling in the reading order either way.
          Read after the centre, when there is one, and parted from it the way
          two slices are parted, or the last word of the centre would run into
          the name of the first slice. */}
      {nothing ? null : (
        <span id={summaryId} className={srOnlyClasses}>
          {arcs.map((arc, index) => (
            <React.Fragment key={arc.index}>
              {index > 0 || centred ? ', ' : null}
              {slices[arc.index]?.name} {values[arc.index]?.label ?? share(arc.value)}
            </React.Fragment>
          ))}
        </span>
      )}

      {/* Only where there is a crosshair to report — see `ChartStatus`. */}
      {tooltipOff ? null : (
        <ChartStatus heading={active === null ? undefined : slices[active]?.name} items={said} />
      )}
    </ChartSurface>
  );
}
