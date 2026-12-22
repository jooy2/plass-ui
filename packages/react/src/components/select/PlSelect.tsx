'use client';

import * as React from 'react';
import { controlNaming, useDisabled } from '../../internal/form.js';
import { useDefaults } from '../../internal/defaults.js';
import { Select as BaseUISelect } from '@base-ui/react/select';
import { Field } from '@base-ui/react/field';
import { CheckIcon, CheckMark, ChevronIcon } from '../../internal/icons.js';
import { WidthSizer } from '../../internal/sizer.js';
import { textOf } from '../../internal/text.js';
import { glowPointerMove } from '../../internal/glow.js';
import {
  FieldNotch,
  floatControlClassName,
  floatPlaceholderClassName,
  notchShellStyle,
  resolveNotch
} from '../../internal/notch.js';
import { hotKeyHandler } from '../../internal/keys.js';
import {
  controlHeightClasses,
  controlTextLeadingClasses,
  cx,
  disabledClasses,
  fieldDescriptionClasses,
  fieldReadOnlyClasses,
  fieldRestClasses,
  fieldSlots,
  focusWithinRingClasses,
  forcedHighlightedClasses,
  gapClasses,
  glassClasses,
  hasContent,
  iconClasses,
  metaTextClasses,
  paddingXClasses,
  radiusClasses,
  stackGapClasses,
  surfaceSlots,
  tickRadiusClasses,
  transitionClasses
} from '../../internal/styles.js';
import type {
  PlassColor,
  PlassElevation,
  PlassFieldClassNames,
  PlassHotKeys,
  PlassFieldLabelPlacement,
  PlassStyleProps
} from '../../types.js';

/**
 * What a select's value may be.
 *
 * Deliberately not generic over arbitrary objects. A select is a form control,
 * its value is what a form submits, and every escape from that — object values,
 * custom equality, a stringifier for the trigger — buys flexibility by making
 * the common case harder to write. Keep the identifier here and look the object
 * up on the other side.
 */
export type PlSelectValue = string | number;

export interface PlSelectOption {
  /** Submitted, and what `value` / `onValueChange` speak in. */
  value: PlSelectValue;
  /** Shown in the list and in the trigger. Defaults to the value itself. */
  label?: React.ReactNode;
  /** Unavailable, but still listed — the option exists, it just cannot be picked. */
  disabled?: boolean;
}

/** One value, or an array of them, depending on `multiple`. */
type Selection<Multiple extends boolean | undefined> = Multiple extends true
  ? PlSelectValue[]
  : PlSelectValue | null;

/**
 * What a caller hands in, which with `multiple` may be a readonly array: the
 * select never writes into it, and Base UI takes one as it is.
 */
type HeldSelection<Multiple extends boolean | undefined> = Multiple extends true
  ? readonly PlSelectValue[]
  : PlSelectValue | null;

/**
 * How a row says it is chosen.
 *
 * - `check`: a tick on the chosen rows only.
 * - `checkbox`: a box on every row, ticked once the row is chosen.
 * - `radio`: a ring on every row, with a dot once the row is chosen.
 */
export type PlSelectIndicator = 'check' | 'checkbox' | 'radio';

/**
 * The indicators a mode may draw. A box says "any of these" and a ring says
 * "one of these", so a box on a list that takes one answer, or a ring on one
 * that takes several, tells the reader the opposite of what the list does.
 */
type IndicatorFor<Multiple extends boolean | undefined> = Multiple extends true
  ? 'check' | 'checkbox'
  : 'check' | 'radio';

export interface PlSelectProps<Multiple extends boolean | undefined = false>
  extends
    PlassStyleProps,
    Omit<React.ComponentPropsWithoutRef<'div'>, 'color' | 'defaultValue' | 'children'> {
  /** @default 'glass' */
  variant?: PlassStyleProps['variant'];
  /** Classes on the parts a `className` does not reach. */
  classNames?: PlassFieldClassNames;
  /**
   * Chords this field answers to, in the vocabulary `PlHotKeys` draws.
   *
   * `{ 'Mod+Enter': save, Escape: cancel }` — the same string a `PlHotKeys`
   * beside the field would print, so the cap and the binding cannot drift. A
   * chord that matches is **consumed**: the handler runs and the key reaches
   * neither the control's own behaviour nor the form around it.
   */
  hotKeys?: PlassHotKeys;
  /**
   * The options, as data. There is no `<PlSelect.Option>` to compose: what a
   * caller has is almost always an array already, and the list has to be
   * available to the trigger before the popup has ever been opened.
   */
  items: readonly PlSelectOption[];
  /**
   * Whether the select holds a set of values rather than one. A press on a row
   * then adds it or takes it off, and the list stays open for the next one.
   * The trigger writes the chosen labels in the order they were chosen.
   * @default false
   */
  multiple?: Multiple;
  /**
   * The chosen value, or with `multiple` the chosen values. Use with
   * `onValueChange` for a controlled select. With `multiple`, `null` is an
   * empty set.
   */
  value?: HeldSelection<Multiple> | null;
  /** The initially chosen value, or values, for an uncontrolled select. */
  defaultValue?: HeldSelection<Multiple> | null;
  /**
   * Called with the new value. With `multiple`, the whole new array, in the
   * order the values were chosen: a value taken off leaves the rest in their
   * order, and a value added goes at the end.
   */
  onValueChange?: (value: Selection<Multiple>) => void;
  /**
   * How a row says it is chosen. `check` ticks the chosen rows only.
   * `checkbox` draws a box on every row and is for `multiple`; `radio` draws a
   * ring on every row and is for a single select. Any value other than `check`
   * draws the control that matches the mode.
   * @default 'checkbox' with `multiple`, 'check' without
   */
  indicator?: IndicatorFor<Multiple>;
  /**
   * Whether choosing a row closes the list. Off, the list stays open and the
   * value still changes on each press; Escape, a press outside, Tab and a
   * press on the trigger close it as always.
   * @default true without `multiple`, false with it
   */
  closeOnSelect?: boolean;
  /**
   * Whether the list is open. Use with `onOpenChange` to control it. A
   * read-only select stays shut whatever this says.
   */
  open?: boolean;
  /** Whether the list starts open, for an uncontrolled select. @default false */
  defaultOpen?: boolean;
  /**
   * Called when the list opens or closes. A press that `closeOnSelect` keeps
   * from closing the list is not a close, and is not reported.
   */
  onOpenChange?: (open: boolean) => void;
  /** Shown in the trigger while nothing is chosen. */
  placeholder?: React.ReactNode;
  /**
   * Drop shadow depth of the *trigger*. `0`, like a PlTextField: a field is cut
   * into the sheet rather than resting on it. The popup has its own, fixed at
   * `3` — it genuinely floats above the page, which is the one case elevation
   * is for.
   * @default 0
   */
  elevation?: PlassElevation;
  /** The name of what the select holds, wired to the trigger by Base UI's Field. */
  label?: React.ReactNode;
  /**
   * Where the `label` goes — above the trigger, in its top edge, or inside it
   * where the choice would be written until the select is focused, open or
   * holds a value. With a `startIcon` a `float` label stays in the edge,
   * because the icon is where it would rest.
   * Falls back to the nearest `PlassProvider`, then to `top`.
   * @default 'top'
   */
  labelPlacement?: PlassFieldLabelPlacement;
  /** Helper text below the trigger. */
  description?: React.ReactNode;
  /** Error message below. Its presence also turns the select invalid. */
  error?: React.ReactNode;
  /** Forces the invalid state without a message. Defaults to whether `error` has content. */
  invalid?: boolean;
  /** Content placed before the value. Sized in `em`, so it tracks the text. */
  startIcon?: React.ReactNode;
  /** Stretches to the width of the container. */
  fullWidth?: boolean;
  /** Unavailable. */
  disabled?: boolean;
  /** The value is shown but cannot be changed. */
  readOnly?: boolean;
  /** Whether a value must be chosen before the form is submitted. */
  required?: boolean;
  /** Identifies the field when a form is submitted. */
  name?: string;
  id?: string;
}

/** The trigger is a PlTextField's shell, to the pixel. */
const triggerBaseClasses = /* @__PURE__ */ [
  // `p-0` for the reason `PlButton` gives: a browser's padding would sit the
  // value half a pixel high in WebKit, and a `p-*` in `classNames.control`
  // still outranks it.
  'group relative flex w-full cursor-pointer items-center select-none p-0',
  '[-webkit-tap-highlight-color:transparent] [touch-action:manipulation]',
  transitionClasses,
  iconClasses
].join(' ');

/**
 * The ring, added at the call site rather than above: a notched trigger does
 * not have one. An outline is a rectangle and the label is sitting on the edge
 * it would be drawn along, so there the edge itself thickens. See
 * `internal/notch`.
 */
const triggerRingClasses = focusWithinRingClasses;

/**
 * The popup is the one surface in the library that is *supposed* to float, so
 * unlike everything else it carries a shadow by default — at level 3.
 *
 * It is the glass at its most opaque, because it has a page under it rather
 * than a sheet: a 62%-translucent pane over arbitrary body copy is a pane you
 * read the body copy through.
 *
 * Every `--p-*` it reads is set on the popup itself rather than inherited from
 * the Field around it. A portalled popup renders at the end of `<body>`, so it
 * is outside the element the slots were declared on, and a `var()` with nothing
 * to resolve to is not a fallback — `border-color` collapses to `currentColor`
 * (a black hairline) and `background-color` to transparent.
 *
 * Opacity only, which is what every other floating surface here fades on: a
 * list that slid or grew would be dragging its own options across the trigger
 * they are being read against. Base UI holds the popup in the document for the
 * length of the ending transition, so the way out is the way in reversed
 * rather than a disappearance.
 */
const popupClasses = /* @__PURE__ */ [
  glassClasses,
  'max-h-[min(20rem,var(--available-height))] overflow-y-auto overscroll-contain',
  'min-w-[var(--anchor-width)] border bg-(--plass-glass-press) p-1',
  '[border-color:var(--plass-glass-line)]',
  '[box-shadow:var(--plass-shadow-3),var(--plass-gloss-glass)]',
  '[outline:none]',
  '[transition:opacity_var(--plass-duration)_var(--plass-ease)]',
  'motion-reduce:[transition-duration:0ms]',
  'data-[starting-style]:opacity-0 data-[ending-style]:opacity-0'
].join(' ');

const itemBaseClasses = /* @__PURE__ */ [
  'relative flex cursor-pointer items-center gap-2 select-none',
  'rounded-(--plass-radius-xs) py-1.5 pe-2 ps-7',
  transitionClasses,
  // `data-highlighted` rather than `:hover`: it is also what the arrow keys
  // move, so the mouse and the keyboard light the same row.
  'data-[highlighted]:bg-(--p-soft-hover) data-[highlighted]:text-(--p-accent)',
  forcedHighlightedClasses,
  'data-[disabled]:cursor-not-allowed data-[disabled]:opacity-50',
  '[outline:none]'
].join(' ');

/**
 * A row that a tick marks: the chosen one is also written in the accent, at a
 * heavier weight.
 *
 * A row with a box or a ring leaves its words alone. The control says which
 * rows are chosen, and a label that turned bold as it was ticked would widen
 * the list under the pointer of a reader who is ticking the next one.
 */
const itemClasses = /* @__PURE__ */ [
  itemBaseClasses,
  'data-[selected]:font-semibold data-[selected]:text-(--p-accent)'
].join(' ');

/**
 * A row with a box or a ring, named so that the control inside it can answer
 * the row's `data-selected` and `data-disabled` without a state of its own.
 */
const controlItemClasses = /* @__PURE__ */ `${itemBaseClasses} group/option`;

/**
 * The box or the ring a row draws in its tick's gutter: the same place and the
 * same 16px box the tick uses, so the label does not move between modes.
 *
 * It is the library's own checkbox and radio, as they are drawn rather than as
 * controls: clear glass with the neutral hairline round it, filled with the
 * family's gradient once the row is chosen, the fill faded in on its own layer.
 * Two of their decorations stay off. There is no focus ring, because the row is
 * what has the focus and its tint is what marks it, and no backdrop blur,
 * because the list it sits on already blurs, and a blur per row would be a
 * second pass over the page for every option.
 *
 * Nothing here is a control. The row is the option a screen reader meets and
 * the one thing a press reaches, so this is `aria-hidden` and has no role and
 * no handler: a real checkbox inside an option is two controls in one, and is
 * read twice.
 *
 * A row that cannot be chosen is already drawn at a disabled control's fade,
 * so the box only drains its colour, as a disabled `PlCheckbox` does, and does
 * not fade a second time.
 *
 * In forced colours the fill is dropped with every other gradient, so the box
 * is drawn clear, in the row's own ink, and the mark inside it carries the
 * state.
 */
const rowControlClasses = /* @__PURE__ */ [
  'pointer-events-none absolute start-1.5 flex size-4 items-center justify-center border',
  'bg-(--plass-glass) [border-color:var(--plass-border)]',
  'plass-fill [--p-fill-edge:1px]',
  transitionClasses,
  'group-data-[selected]/option:[--p-fill-on:1] group-data-[selected]/option:text-(--p-on-solid)',
  'group-data-[selected]/option:[border-color:transparent]',
  'group-data-[disabled]/option:saturate-[0.35]',
  'forced-colors:bg-transparent forced-colors:[border-color:currentColor]',
  'forced-colors:group-data-[selected]/option:[border-color:currentColor]',
  'forced-colors:group-data-[selected]/option:[color:inherit]'
].join(' ');

/** A box rather than a ring: the tick's own fillet at this size, so it never reads as round. */
const rowBoxClasses = /* @__PURE__ */ `${rowControlClasses} ${tickRadiusClasses.sm}`;

const rowRingClasses = /* @__PURE__ */ `${rowControlClasses} rounded-full`;

/**
 * The tick inside the box, drawn on along its length as a `PlCheckbox`'s is.
 * Kept on every row, so a row ticked while the list stays open answers with
 * the same motion as the checkbox does, and one ticked off draws back out.
 */
const rowTickClasses = /* @__PURE__ */ [
  'flex size-[70%] items-center justify-center',
  '[&_path]:[stroke-dasharray:1] [&_path]:[stroke-dashoffset:1]',
  'group-data-[selected]/option:[&_path]:[stroke-dashoffset:0]',
  '[&_path]:[transition:stroke-dashoffset_var(--plass-duration)_var(--plass-ease)]',
  'motion-reduce:[&_path]:[transition-duration:0ms]'
].join(' ');

/**
 * The dot inside the ring, grown out of its middle by its width and height, as
 * a `PlRadio`'s is: never a `scale`, which would resample it.
 *
 * Forced colours drop a fill that is not a system colour, which would take the
 * dot with it, so there the dot keeps its own colour, which is the row's ink.
 */
const rowDotClasses = /* @__PURE__ */ [
  'size-0 rounded-full bg-current',
  'group-data-[selected]/option:size-1.5',
  '[transition-property:width,height]',
  '[transition-duration:var(--plass-duration)]',
  '[transition-timing-function:var(--plass-ease)]',
  'motion-reduce:[transition-duration:0ms]',
  'forced-colors:[forced-color-adjust:none]'
].join(' ');

/**
 * The popup's slots when its rows draw a box or a ring: the surface's own, and
 * the fill a chosen box is painted with and the ink on it. The popup is
 * portalled out of the field that declares the family, so whatever it reads
 * has to be declared on it again.
 */
function popupControlSlots(family: PlassColor): React.CSSProperties {
  return {
    ...surfaceSlots(family, 3),
    '--p-fill': `var(--plass-${family}-fill)`,
    '--p-on-solid': `var(--plass-${family}-on-solid)`
  } as React.CSSProperties;
}

/** The empty set, shared, so a select with nothing chosen holds the same array each render. */
const nothing: readonly PlSelectValue[] = [];

/**
 * Always an array, for a `multiple` select, however the caller spells it.
 *
 * `null` and `undefined` are the empty set. An array is passed on as it came
 * rather than copied: Base UI takes a new array for a new value, and clears a
 * `PlForm` error and validates again each time it sees one.
 */
function toArray(value: unknown): readonly PlSelectValue[] {
  if (value === null || value === undefined) {
    return nothing;
  }

  return Array.isArray(value) ? (value as readonly PlSelectValue[]) : [value as PlSelectValue];
}

/**
 * The indicator a mode draws. `check` is the same in both; anything else is
 * the control that matches the mode, so a list never draws the one that says
 * the opposite of what it does.
 */
function resolveIndicator(
  indicator: PlSelectIndicator | undefined,
  multiple: boolean
): PlSelectIndicator {
  if (indicator === 'check') {
    return 'check';
  }

  if (indicator === undefined) {
    return multiple ? 'checkbox' : 'check';
  }

  return multiple ? 'checkbox' : 'radio';
}

/**
 * One value chosen from a list of them, or with `multiple` a set of them.
 *
 * The trigger is a PlTextField's shell wearing a chevron, on purpose: a form
 * where the select is a different height, radius or material from the fields
 * around it is a form that looks assembled rather than designed. That is why
 * `fieldRestClasses` lives in `internal/styles` and not in either component.
 *
 * Base UI owns everything hard about this — the popup's positioning and
 * flipping, the focus trap, typeahead, the hidden input that makes it submit,
 * and with `multiple` one hidden input per value — and the work here is the
 * surface it all wears.
 *
 * Generic in `multiple`, so a caller who passes it has to pass an array and is
 * handed one back. `forwardRef` cannot carry a type parameter, so the
 * signature is restated on the result.
 */
export const PlSelect = /* @__PURE__ */ React.forwardRef(function PlSelect(
  {
    variant = 'glass',
    size: sizeProp,
    color: colorProp,
    density: densityProp,
    elevation = 0,
    items,
    multiple,
    value,
    defaultValue,
    onValueChange,
    indicator: indicatorProp,
    closeOnSelect: closeOnSelectProp,
    open: openProp,
    defaultOpen = false,
    onOpenChange,
    placeholder,
    label,
    labelPlacement: labelPlacementProp,
    description,
    error,
    invalid,
    startIcon,
    fullWidth = false,
    disabled: disabledProp = false,
    readOnly = false,
    required = false,
    name,
    id,
    className,
    hotKeys,
    classNames,
    style,
    'aria-label': ariaLabel,
    'aria-labelledby': ariaLabelledBy,
    'aria-describedby': ariaDescribedBy,
    ...props
  }: PlSelectProps<boolean | undefined>,
  ref: React.ForwardedRef<HTMLButtonElement>
) {
  const defaults = useDefaults();
  const disabled = useDisabled(disabledProp);
  const size = sizeProp ?? defaults.size ?? 'md';
  const color = colorProp ?? defaults.color ?? 'primary';
  const density = densityProp ?? defaults.density ?? 'default';
  const labelPlacement = labelPlacementProp ?? defaults.labelPlacement ?? 'top';
  const { notched, float } = resolveNotch(labelPlacement, label, hasContent(startIcon));

  const hasError = hasContent(error);
  const isInvalid = invalid ?? hasError;
  // Invalid re-points the whole slot family at `danger`, so the edge, the ring
  // and the message all turn over together.
  const family: PlassColor = isInvalid ? 'danger' : color;
  const lit = !disabled && !readOnly;
  const isMultiple = multiple === true;
  const indicator = resolveIndicator(indicatorProp, isMultiple);
  const closeOnSelect = closeOnSelectProp ?? !isMultiple;

  // Base UI's own close, for a `multiple` select that closes after each
  // press: Base UI keeps that list open, and asks for nothing to be refused.
  const actions = React.useRef<BaseUISelect.Root.Actions | null>(null);

  // With `multiple`, Base UI is handed an array whatever the caller wrote:
  // `null` is the empty set, and `undefined` is still "not controlled".
  const baseValue = isMultiple && value !== undefined ? toArray(value) : value;
  const baseDefaultValue = isMultiple ? toArray(defaultValue) : defaultValue;

  // What each value is called in the trigger. A map rather than a `find`,
  // because a `multiple` trigger asks once for every chosen value.
  const labelOf = React.useMemo(
    () => new Map(items.map((item) => [item.value, item.label ?? String(item.value)])),
    [items]
  );

  // A `multiple` trigger's words: the chosen labels in the order they were
  // chosen, a comma between each two. A value no option holds is kept in
  // the value and left out of the words, and a label that is an element is
  // drawn as it is. Nothing chosen is the placeholder, which Base UI marks
  // `data-placeholder` as it does a single select's.
  const chosenLabels = (current: unknown) => {
    const chosen = toArray(current);

    if (chosen.length === 0) {
      return placeholder;
    }

    return chosen
      .filter((item) => labelOf.has(item))
      .map((item, index) => (
        <React.Fragment key={index}>
          {index > 0 ? ', ' : null}
          {labelOf.get(item)}
        </React.Fragment>
      ));
  };

  // Base UI reads this to render the chosen option's *label* in the trigger
  // rather than its raw value, which is the only way `<Select.Value>` can show
  // "Seoul" for `value="kr-11"` before the popup has ever been mounted.
  const baseItems = React.useMemo(
    () => items.map((item) => ({ label: item.label ?? String(item.value), value: item.value })),
    [items]
  );

  // The popup's own state, which the component would otherwise not need to
  // hold. Base UI's `readOnly` means "nothing in the popup can be chosen" and
  // lets it open anyway; every other picker in this library promises that a
  // read-only control's popup **does not open**, and a select that opened
  // beside a date picker that did not would be the form that looks assembled
  // rather than designed. Held rather than passed as `readOnly ? false :
  // undefined`, so a field that is unlocked while it is on screen does not
  // switch between controlled and uncontrolled under Base UI.
  //
  // A caller who passes `open` holds it instead, and a read-only select stays
  // shut whatever it says, as it does under its own state.
  const [uncontrolledOpen, setUncontrolledOpen] = React.useState(defaultOpen);

  // Locking a field that is open shuts the popup through the `open` prop
  // below, and Base UI does not report a close it did not decide on. Forget it
  // here as well, or the state says open for as long as the lock lasts, and
  // tell a caller who is following the list that it went.
  //
  // Told only as the lock arrives. A select put on screen read-only has
  // nothing to close, and following `held` here would report a close for
  // every render a caller's `open` stays on under the lock.
  const held = openProp ?? uncontrolledOpen;
  const wasReadOnly = React.useRef(readOnly);

  React.useEffect(() => {
    const arrived = readOnly && !wasReadOnly.current;

    wasReadOnly.current = readOnly;

    if (!readOnly) {
      return;
    }

    setUncontrolledOpen(false);

    if (arrived && held) {
      onOpenChange?.(false);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [readOnly]);

  const open = held && !readOnly;

  const setOpen = (next: boolean) => {
    if (openProp === undefined) {
      setUncontrolledOpen(next);
    }

    onOpenChange?.(next);
  };

  // Base UI answers a pointer press on the frame after it, not on the press
  // itself, so the request from a press on a locked field can arrive after the
  // lock has lifted. The press decides, not the frame its request lands in:
  // the `mousedown` it came from is held here and refused whenever it arrives.
  const lockedPress = React.useRef<Event | null>(null);

  // Holds the trigger open at the width of the longest thing it could say, so
  // choosing a shorter option does not shrink the field out from under the
  // pointer that chose it. A `fullWidth` trigger takes its width from its
  // container, so it renders no samples: every label drawn there would be
  // work for nothing.
  //
  // A label that is an element is sampled by its text rather than drawn, and
  // so is a placeholder. Drawn, a list of 250 countries with a flag in each
  // would ask for 250 flags to hold one trigger open; read, it asks for none,
  // and the width is held to the words, which are what is long.
  //
  // A `float` label is sampled too, since it rests where the value is
  // written and at the value's size: a trigger as wide as its longest option
  // would otherwise cut its own name short the moment the name came down.
  // Read as its words here rather than inside the memo, so a label written
  // inline does not rebuild every sample on every render.
  const floatSample = float ? textOf(label) : '';
  const sizerSamples = React.useMemo(
    () =>
      fullWidth
        ? []
        : [...items.map((item) => item.label ?? String(item.value)), placeholder]
            .map(textOf)
            .concat(floatSample)
            .filter((sample) => sample !== ''),
    [fullWidth, items, placeholder, floatSample]
  );

  // One element for both placements, so the label a reader clicks and the
  // label a screen reader reads are the same element wherever it is drawn.
  const labelNode = (
    <Field.Label
      className={cx(
        metaTextClasses[size],
        'font-semibold',
        disabled ? 'text-(--plass-muted-fg)' : 'text-(--plass-fg)',
        classNames?.label
      )}
    >
      {label}
    </Field.Label>
  );

  return (
    <Field.Root
      disabled={disabled}
      invalid={isInvalid}
      className={[
        'flex-col align-top',
        stackGapClasses[size],
        fullWidth ? 'flex w-full' : 'inline-flex',
        className ?? ''
      ]
        .filter(Boolean)
        .join(' ')}
      style={{ ...fieldSlots(family, elevation), ...style }}
      {...props}
    >
      {hasContent(label) && !notched ? labelNode : null}

      <BaseUISelect.Root
        id={id}
        name={name}
        items={baseItems}
        multiple={isMultiple}
        value={baseValue}
        defaultValue={baseDefaultValue}
        onValueChange={(next, details) => {
          onValueChange?.(next);

          // Base UI keeps a `multiple` list open after a press. Closed here
          // through its own close, so the focus goes back to the trigger as
          // it does when a single select closes itself.
          if (isMultiple && closeOnSelect && details.reason === 'item-press') {
            actions.current?.close();
          }
        }}
        actionsRef={actions}
        disabled={disabled}
        readOnly={readOnly}
        required={required}
        open={open}
        // A request made while the field is locked is not a request. Recorded,
        // it would spring the popup open the moment the read-only lifted, and
        // a form that unlocks a section would drop a menu over it at nobody's
        // asking.
        //
        // A single select closes itself on a press, which `closeOnSelect`
        // turns away. Nothing about the list changed, so nothing is
        // recorded either.
        onOpenChange={(next, details) => {
          if (!next && !closeOnSelect && details.reason === 'item-press') {
            details.cancel();
            return;
          }

          // A request to open that is refused changes nothing, so nothing is
          // reported either.
          if (next && (readOnly || details.event === lockedPress.current)) {
            return;
          }

          setOpen(next);
        }}
      >
        <FieldNotch
          notched={notched}
          size={size}
          density={density}
          variant={variant}
          disabled={disabled}
          readOnly={readOnly}
          float={float}
          label={labelNode}
        >
          <BaseUISelect.Trigger
            ref={ref}
            // The thing being named, rather than the stack: a select with no
            // room for a `label` is named here or nowhere. An `aria-label`
            // names it in a visible label's place, and a caller's
            // `aria-labelledby` outranks both.
            {...controlNaming(ariaLabel, ariaLabelledBy)}
            // Base UI adds the ids of the field's own messages to it.
            aria-describedby={ariaDescribedBy}
            // On the trigger rather than on the stack `...props` lands on: a chord
            // is answered by the thing that has the focus, and a wrapper would
            // fire for a key pressed on the label beside it.
            onKeyDown={hotKeyHandler(hotKeys, undefined)}
            onMouseDown={(event) => {
              lockedPress.current = readOnly ? event.nativeEvent : null;
            }}
            onPointerMove={glowPointerMove(lit)}
            style={notched ? notchShellStyle : undefined}
            className={[
              triggerBaseClasses,
              notched ? '' : triggerRingClasses,
              controlHeightClasses[size],
              controlTextLeadingClasses[size],
              radiusClasses[size],
              gapClasses[size],
              paddingXClasses[density][size],
              // An if/else rather than stacked variants: two Tailwind classes of
              // equal specificity resolve by their order in the generated sheet.
              disabled
                ? disabledClasses[variant]
                : readOnly
                  ? `${fieldReadOnlyClasses[variant]} cursor-default`
                  : fieldRestClasses[variant],
              // The interaction light, on the trigger rather than on the
              // popup it opens: a trigger is a field, and what a pointer is
              // over is the box the reader sees. A locked one carries none.
              lit ? 'plass-glow' : '',
              // The hook a resting label reads the select's emptiness
              // through: Base UI marks the trigger `data-placeholder`.
              float ? floatControlClassName : '',
              classNames?.control
            ]
              .filter(Boolean)
              .join(' ')}
          >
            {startIcon ? (
              <span className="flex h-[1lh] shrink-0 items-center text-(--plass-muted-fg)">
                {startIcon}
              </span>
            ) : null}

            {/* The value, and under it every label it could hold. `min-w-0` on the
              column is what keeps the whole thing shrinkable when a narrow
              container asks it to be. */}
            <span className="flex min-w-0 flex-1 flex-col">
              <BaseUISelect.Value
                className={[
                  // A set of labels can be longer than any one of them, and an
                  // ellipsis clips only what is drawn: the words would still
                  // count in the trigger's own width, and the field would
                  // grow with every value chosen. `w-0` takes them out of that
                  // width, and `min-w-full`, which is nothing while the width
                  // is measured and the whole column once it is laid out, fills
                  // the trigger again. The samples below decide the width.
                  isMultiple ? 'w-0 min-w-full' : 'w-full',
                  'truncate text-start',
                  // The placeholder is muted the same way a PlTextField's is, so
                  // an empty select and an empty field read as equally empty.
                  'data-[placeholder]:text-(--plass-muted-fg)',
                  float ? floatPlaceholderClassName : ''
                ].join(' ')}
                placeholder={placeholder}
              >
                {isMultiple ? chosenLabels : undefined}
              </BaseUISelect.Value>
              <WidthSizer samples={sizerSamples} />
            </span>

            <BaseUISelect.Icon
              className={[
                'flex h-[1lh] shrink-0 items-center text-(--plass-muted-fg)',
                // The chevron is the one thing here that may turn: it is a glyph,
                // not a label, and nothing about it resamples.
                '[transition:rotate_var(--plass-duration)_var(--plass-ease)]',
                'motion-reduce:[transition-duration:0ms]',
                'data-[popup-open]:rotate-180'
              ].join(' ')}
            >
              <ChevronIcon />
            </BaseUISelect.Icon>
          </BaseUISelect.Trigger>
        </FieldNotch>

        <BaseUISelect.Portal>
          {/* `plass-portal` is a hook, not a style: a portalled popup leaves the
              subtree its host may have scoped a CSS reset to, and this is what
              such a host can hang the same reset off. */}
          <BaseUISelect.Positioner
            className="plass-portal z-(--plass-z-portal) [outline:none]"
            sideOffset={6}
            alignItemWithTrigger={false}
          >
            <BaseUISelect.Popup
              className={`${popupClasses} ${radiusClasses[size]} ${controlTextLeadingClasses[size]}`}
              style={indicator === 'check' ? surfaceSlots(family, 3) : popupControlSlots(family)}
            >
              {items.map((item) => (
                <BaseUISelect.Item
                  key={String(item.value)}
                  value={item.value}
                  disabled={item.disabled}
                  className={indicator === 'check' ? itemClasses : controlItemClasses}
                >
                  {indicator === 'check' ? (
                    <BaseUISelect.ItemIndicator className="absolute start-1.5 flex size-4 items-center justify-center">
                      <CheckIcon />
                    </BaseUISelect.ItemIndicator>
                  ) : indicator === 'checkbox' ? (
                    <span aria-hidden="true" className={rowBoxClasses}>
                      <span className={rowTickClasses}>
                        <CheckMark />
                      </span>
                    </span>
                  ) : (
                    <span aria-hidden="true" className={rowRingClasses}>
                      <span className={rowDotClasses} />
                    </span>
                  )}
                  <BaseUISelect.ItemText className="truncate">
                    {item.label ?? String(item.value)}
                  </BaseUISelect.ItemText>
                </BaseUISelect.Item>
              ))}
            </BaseUISelect.Popup>
          </BaseUISelect.Positioner>
        </BaseUISelect.Portal>
      </BaseUISelect.Root>

      {description ? (
        <Field.Description className={cx(fieldDescriptionClasses(size), classNames?.description)}>
          {description}
        </Field.Description>
      ) : null}

      {/* Two branches rather than one, because Base UI's own message is what
            the second is for. With a caller's `error` the box is theirs and
            `match` shows it unconditionally; without one it is left to render
            whatever made the field invalid — the browser's constraint message,
            or a `PlForm`'s `errors` entry for this field's `name`. Passing
            `children` in that case would overwrite the message with nothing,
            and a field that goes red with nothing said is one a reader has to
            guess at. */}
      {hasError ? (
        <Field.Error
          match
          className={cx(metaTextClasses[size], 'text-(--p-accent)', classNames?.error)}
        >
          {error}
        </Field.Error>
      ) : (
        <Field.Error
          className={cx(metaTextClasses[size], 'text-(--p-accent)', classNames?.error)}
        />
      )}
    </Field.Root>
  );
}) as <Multiple extends boolean | undefined = false>(
  props: PlSelectProps<Multiple> & React.RefAttributes<HTMLButtonElement>
) => React.ReactElement | null;
