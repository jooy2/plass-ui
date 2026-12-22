'use client';

import * as React from 'react';
import { useDisabled, useFormReport, useLabelReference } from '../../internal/form.js';
import { useDefaults, useLocale } from '../../internal/defaults.js';
import { Slider as BaseUISlider } from '@base-ui/react/slider';
import {
  controlSlots,
  focusRingClasses,
  forcedFieldEdgeClasses,
  forcedFillClasses,
  metaTextClasses
} from '../../internal/styles.js';
import type { PlassColor, PlassElevation, PlassOrientation, PlassSize } from '../../types.js';

type BaseSliderProps = Omit<
  React.ComponentPropsWithoutRef<typeof BaseUISlider.Root>,
  'className' | 'style' | 'render' | 'children' | 'orientation'
>;

export interface PlSliderProps extends BaseSliderProps {
  /** @default 'md' */
  size?: PlassSize;
  /** @default 'primary' */
  color?: PlassColor;
  /**
   * Drop shadow depth of the **thumb**. `1`, like a PlButton: the thumb is the
   * one part of a slider you press, and it rests on the sheet.
   * @default 1
   */
  elevation?: PlassElevation;
  /**
   * Which way the slider runs. A vertical slider has no length of its own, so
   * give it a height — the default `h-40` is a starting point, not a rule.
   * @default 'horizontal'
   */
  orientation?: PlassOrientation;
  /** The label above the track. */
  label?: React.ReactNode;
  /** Helper text below the track. Each thumb is described by it. */
  description?: React.ReactNode;
  /**
   * The name of the thumb at `index`, for a range whose two ends need names of
   * their own, such as "Minimum price" and "Maximum price". Left out, every
   * thumb takes the slider's own name: an `aria-labelledby`, else an
   * `aria-label`, else `label`.
   */
  getAriaLabel?: (index: number) => string;
  /**
   * What a screen reader says for the value of the thumb at `index`, given the
   * value formatted for the locale and the raw number. Left out, it is the
   * formatted number.
   */
  getAriaValueText?: (formattedValue: string, value: number, index: number) => string;
  /**
   * Shows the current value beside the label. Pass a function to format it —
   * the raw numbers and Base UI's already-localised strings are both handed in.
   * @default false
   */
  showValue?:
    boolean | ((formatted: readonly string[], values: readonly number[]) => React.ReactNode);
  /** Class names for the wrapper, not for the track. */
  className?: string;
  style?: React.CSSProperties;
}

/**
 * Groove thickness and thumb diameter.
 *
 * The thumb is deliberately far bigger than the groove — it is the only part of
 * the control you can actually hit, and a thumb sized to match a 6px rail is a
 * thumb nobody catches on a touchscreen.
 */
const trackThicknessClasses: Record<PlassSize, string> = {
  xs: 'h-1',
  sm: 'h-1.5',
  md: 'h-1.5',
  lg: 'h-2',
  xl: 'h-2.5'
};

const verticalThicknessClasses: Record<PlassSize, string> = {
  xs: 'w-1',
  sm: 'w-1.5',
  md: 'w-1.5',
  lg: 'w-2',
  xl: 'w-2.5'
};

const thumbSizeClasses: Record<PlassSize, string> = {
  xs: 'size-3',
  sm: 'size-3.5',
  md: 'size-4.5',
  lg: 'size-5',
  xl: 'size-6'
};

/**
 * The control is taller than the groove it holds so that the whole strip is a
 * pointer target, not just the rail. Base UI presses the track wherever you
 * click, and a 6px hit area would make that unusable.
 */
const trackBoxHeightClasses: Record<PlassSize, string> = {
  xs: 'h-4',
  sm: 'h-4.5',
  md: 'h-5',
  lg: 'h-6',
  xl: 'h-7'
};

const trackBoxWidthClasses: Record<PlassSize, string> = {
  xs: 'w-4',
  sm: 'w-4.5',
  md: 'w-5',
  lg: 'w-6',
  xl: 'w-7'
};

/**
 * The rail is `--plass-track`, the same groove a PlSwitch's off state is — one
 * neutral ink, so the two controls in a settings panel are visibly made of the
 * same thing.
 *
 * It used to be the glass at its most opaque with `--plass-well` cut into it,
 * on the reading that a rail and a filled field are the same recessed object.
 * They are not: a field is a box you look *into* and a rail is a line you look
 * *along*, and the part of it that matters is the part with nothing on it. A
 * 4px white-on-white line with a shadow in it is the run a reader is supposed
 * to be judging the value against, and on a light page there was nothing there
 * to judge it against at all.
 *
 * The indicator over it is the gradient, so the filled part of the run is made
 * of exactly the same material as the button that submits the form it is in.
 *
 * Both are pills rather than taking the radius ladder: this is a channel
 * something travels along, not a sheet.
 */
const railClasses = `rounded-full bg-(--plass-track) ${forcedFieldEdgeClasses}`;

/**
 * The travel: what the thumb and the run both move over, and the one place in
 * the library a *position* is animated at all.
 *
 * Base UI writes the value straight into `inset-inline-start` (or `bottom`, run
 * the other way) and into the indicator's `width`, so those are the properties
 * rather than a `translate` — and that is why this does not touch the rule
 * against transforms on a control. Nothing is being scaled or shifted off its
 * own place; the thing being moved *is* the value.
 *
 * **Zero while a finger is on it.** A thumb that eased towards the pointer
 * would be a thumb that lags behind it, which reads as the control being slow
 * rather than as the motion being smooth. So the duration is the house one for
 * a step the reader did not drag — an arrow key, a press on the rail, a value
 * set from elsewhere — and nothing at all for the one they did.
 */
const travelClasses = /* @__PURE__ */ [
  '[transition-duration:var(--plass-duration)]',
  '[transition-timing-function:var(--plass-ease)]',
  'data-[dragging]:[transition-duration:0ms]',
  'motion-reduce:[transition-duration:0ms]'
].join(' ');

const indicatorClasses = /* @__PURE__ */ [
  'rounded-full [background-image:var(--p-fill)]',
  forcedFillClasses,
  'forced-colors:data-[disabled]:[background-color:GrayText]',
  '[transition-property:width,height,inset-inline-start,bottom,filter,opacity]',
  travelClasses
].join(' ');

/**
 * The thumb is a key of tinted glass on the same gradient as the run behind it,
 * separated from it by a ring in the page's own surface colour — white on a
 * light page, near-black on a dark one — so it never dissolves into the
 * indicator it is sitting on.
 *
 * It grows a halo on hover and while dragging rather than growing itself. The
 * no-transform rule is not relaxed just because this particular part carries no
 * label.
 */
const thumbClasses = /* @__PURE__ */ [
  'rounded-full border-2 [background-image:var(--p-fill)]',
  '[border-color:var(--plass-surface)]',
  // In forced-colours mode the gradient goes, and a thumb in the page's colour
  // would be a hole in the run. It is drawn in the text colour, cut out of the
  // highlight by a ring in the page's.
  'forced-colors:[background-color:CanvasText] forced-colors:[border-color:Canvas]',
  'forced-colors:data-[disabled]:[background-color:GrayText]',
  '[box-shadow:var(--p-elev),var(--p-lift)]',
  'cursor-grab select-none active:cursor-grabbing',
  // Its own property list rather than the house one: the only thing on a thumb
  // that changes with a state is the halo, and the two edges it travels along
  // have to be in the same declaration as that halo or one of them wins.
  '[transition-property:box-shadow,inset-inline-start,bottom,filter,opacity]',
  travelClasses,
  'hover:[box-shadow:var(--p-elev-hover),var(--p-lift-hover),0_0_0_4px_var(--p-soft)]',
  focusRingClasses,
  'data-[dragging]:[box-shadow:var(--p-elev-press),var(--p-lift-press),0_0_0_6px_var(--p-soft-hover)]'
].join(' ');

/**
 * Disabled is the light going out, exactly as it is on every other control: the
 * shape and the place stay, the saturation and half the opacity go.
 */
const disabledSliderClasses = 'opacity-50 saturate-[0.35] [&_*]:cursor-not-allowed';

/**
 * A value chosen along a range.
 *
 * Pass an array to `value` or `defaultValue` and it becomes a range slider with
 * one thumb per entry — there is no separate `range` prop, because the shape of
 * the value already says which one this is.
 */
export const PlSlider = /* @__PURE__ */ React.forwardRef<HTMLDivElement, PlSliderProps>(
  function PlSlider(
    {
      size: sizeProp,
      color: colorProp,
      elevation = 1,
      orientation = 'horizontal',
      label,
      description,
      getAriaLabel,
      getAriaValueText,
      showValue = false,
      disabled: disabledProp = false,
      locale: localeProp,
      className,
      style,
      onValueChange,
      'aria-label': ariaLabel,
      'aria-labelledby': ariaLabelledBy,
      ...props
    },
    ref
  ) {
    const descriptionId = React.useId();
    const reference = useLabelReference(ariaLabel, ariaLabelledBy);
    const defaults = useDefaults();
    const locale = useLocale(localeProp);
    const disabled = useDisabled(disabledProp);
    const size = sizeProp ?? defaults.size ?? 'md';
    const color = colorProp ?? defaults.color ?? 'primary';

    const vertical = orientation === 'vertical';

    // One thumb per value. The count comes off whichever of the two was given, so
    // an uncontrolled range slider works without being told it is one.
    const values = props.value ?? props.defaultValue;
    const thumbCount = Array.isArray(values) ? values.length : 1;

    // The slider has no `Field` for Base UI's `Form` to collect it from, and
    // Base UI holds the value of an uncontrolled one, so the last it handed out
    // is kept here for the `PlForm` around it to read.
    const held = React.useRef<number | readonly number[]>(props.defaultValue ?? props.min ?? 0);

    useFormReport(props.name, () => props.value ?? held.current, !disabled);

    return (
      <BaseUISlider.Root
        ref={ref}
        orientation={orientation}
        disabled={disabled}
        locale={locale}
        className={[
          'flex',
          vertical ? 'w-fit flex-col items-center gap-2' : 'w-full flex-col gap-1.5',
          disabled ? disabledSliderClasses : '',
          className ?? ''
        ]
          .filter(Boolean)
          .join(' ')}
        // `solid`, always: the run and the thumb are the coloured thing, so the
        // interaction light on them is white rather than the family's own tint.
        style={{ ...controlSlots(color, elevation, 'solid'), ...style }}
        // Both name the group, an `aria-label` in a visible label's place and
        // an `aria-labelledby` over both. Base UI names the group by the label
        // unless it is given a reference, so an `aria-label` comes with one, to
        // a hidden copy of its words.
        aria-label={ariaLabel}
        aria-labelledby={reference.labelledBy}
        onValueChange={(next, details) => {
          onValueChange?.(next, details);

          if (!details.isCanceled) {
            held.current = next;
          }
        }}
        {...props}
      >
        {label || showValue ? (
          <div className={`flex w-full items-baseline gap-2 ${metaTextClasses[size]}`}>
            {label ? (
              <BaseUISlider.Label className="font-semibold text-(--plass-fg)">
                {label}
              </BaseUISlider.Label>
            ) : null}
            {showValue ? (
              <BaseUISlider.Value className="ms-auto tabular-nums text-(--plass-muted-fg)">
                {typeof showValue === 'function' ? showValue : null}
              </BaseUISlider.Value>
            ) : null}
          </div>
        ) : null}

        <BaseUISlider.Control
          className={[
            'flex touch-none items-center justify-center select-none',
            vertical
              ? `${trackBoxWidthClasses[size]} h-40 flex-col`
              : `w-full ${trackBoxHeightClasses[size]}`
          ].join(' ')}
        >
          <BaseUISlider.Track
            className={[
              railClasses,
              vertical
                ? `${verticalThicknessClasses[size]} h-full`
                : `${trackThicknessClasses[size]} w-full`
            ].join(' ')}
          >
            <BaseUISlider.Indicator className={indicatorClasses} />
            {Array.from({ length: thumbCount }, (_, index) => (
              <BaseUISlider.Thumb
                key={index}
                index={index}
                // Each goes onto the thumb's own `<input type="range">`, which is
                // the element a screen reader lands on. An `aria-label` does not
                // reach it through the group, so it is handed down here, where
                // it pushes a visible label out, and only where a caller's
                // `aria-labelledby`, which Base UI hands every thumb, does not
                // outrank it: a thumb's own `aria-label` would push that out too.
                aria-label={ariaLabelledBy === undefined ? ariaLabel : undefined}
                getAriaLabel={getAriaLabel}
                getAriaValueText={getAriaValueText}
                aria-describedby={description ? descriptionId : undefined}
                className={`${thumbClasses} ${thumbSizeClasses[size]}`}
              />
            ))}
          </BaseUISlider.Track>
        </BaseUISlider.Control>

        {description ? (
          <div id={descriptionId} className={`${metaTextClasses[size]} text-(--plass-muted-fg)`}>
            {description}
          </div>
        ) : null}

        {reference.node}
      </BaseUISlider.Root>
    );
  }
);
