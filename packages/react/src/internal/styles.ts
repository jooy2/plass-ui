/**
 * The pieces every Plass component is built out of.
 *
 * None of this is exported from `src/index.ts` — it is the library talking to
 * itself. It lives here for one reason: a `size` of `md` has to be 40px on a
 * PlButton, a PlTextField, a Select and a Chip, and a table copied into eleven
 * files is a table that will disagree with itself by the twelfth.
 *
 * The two things that cannot move out of a component are its variant classes
 * and its layout — those genuinely differ. Heights, radii, type scale, padding
 * tracks, the glass surface, the transition and the colour slots do not.
 *
 * Tailwind only sees class names written out literally, so everything here is a
 * complete class string rather than something assembled at runtime. `@source
 * '.'` in `styles.css` covers this folder in the repository and in `dist/`.
 */

import type * as React from 'react';
import type {
  PlassColor,
  PlassDensity,
  PlassElevation,
  PlassSize,
  PlassVariant
} from '../types.js';

/* ---------------------------------------------------------------------------
 * Scales
 * ------------------------------------------------------------------------- */

/**
 * Corner radius — a moulded fillet rather than a chamfer or a pill.
 *
 * It grows far more slowly than the height does: 33% of an `xs` control, 29% at
 * `md`, 29% at `xl`. That near-constant radius is what makes two controls of
 * different sizes read as two pieces cast in the same mould, which a radius
 * pinned to a percentage of the height does not.
 */
export const radiusClasses: Record<PlassSize, string> = {
  xs: 'rounded-(--plass-radius-xs)',
  sm: 'rounded-(--plass-radius-sm)',
  md: 'rounded-(--plass-radius-md)',
  lg: 'rounded-(--plass-radius-lg)',
  xl: 'rounded-(--plass-radius-xl)'
};

/**
 * The height of a control, and the one number the whole library lines up on:
 * a PlButton, a PlTextField, a Select and a Chip of the same `size` sit on the same
 * baseline in the same row.
 *
 * The ladder is 8px per step, and it starts higher than a dense desktop toolkit
 * would: `md` is 40px, not 32px. A moulded surface needs room to be one — a
 * gradient, a specular highlight and a hairline inside 32px is three effects
 * fighting over eleven pixels of fill. `xs` exists for a table row and is the
 * one step where the gloss is deliberately faint.
 *
 * `lg` at 48px and `xl` at 56px both clear the 44px mobile touch target.
 *
 * Density never touches these.
 */
export const controlHeightClasses: Record<PlassSize, string> = {
  xs: 'h-6',
  sm: 'h-8',
  md: 'h-10',
  lg: 'h-12',
  xl: 'h-14'
};

/** The same numbers as a width, for a control with nothing to pad against. */
export const controlSquareClasses: Record<PlassSize, string> = {
  xs: 'w-6',
  sm: 'w-8',
  md: 'w-10',
  lg: 'w-12',
  xl: 'w-14'
};

/** A control's label. One line, so the leading comes from `leading-none`. */
export const controlTextClasses: Record<PlassSize, string> = {
  xs: 'text-[0.6875rem]',
  sm: 'text-[0.8125rem]',
  md: 'text-[0.875rem]',
  lg: 'text-[1rem]',
  xl: 'text-[1.125rem]'
};

/**
 * The same type scale with an explicit leading, for the controls that hold text
 * which may wrap — a textarea, a select option, a table cell. The line heights
 * have to agree with `controlHeightClasses` or a one-row control would stop
 * lining up with a single-line one.
 */
export const controlTextLeadingClasses: Record<PlassSize, string> = {
  xs: 'text-[0.6875rem]/[1rem]',
  sm: 'text-[0.8125rem]/[1.125rem]',
  md: 'text-[0.875rem]/[1.25rem]',
  lg: 'text-[1rem]/[1.5rem]',
  xl: 'text-[1.125rem]/[1.75rem]'
};

/** Labels, descriptions and error messages: one step below the control's text. */
export const metaTextClasses: Record<PlassSize, string> = {
  xs: 'text-[0.625rem]',
  sm: 'text-[0.6875rem]',
  md: 'text-[0.75rem]',
  lg: 'text-[0.8125rem]',
  xl: 'text-[0.875rem]'
};

/**
 * The line of help under a field: its `description`.
 *
 * Every field that takes one draws it the same way, on the step below the
 * control and in the muted ink, so it is written once here rather than in each
 * of them. `m-0` is part of it because `Field.Description` renders a `<p>`,
 * which arrives with the UA's block margin and with whatever the host page says
 * about `p` — and the gap between a field's parts is `stackGapClasses`, not a
 * paragraph's margin. A caller's `classNames.description` goes after this.
 */
export function fieldDescriptionClasses(size: PlassSize): string {
  return cx('m-0', metaTextClasses[size], 'text-(--plass-muted-fg)');
}

/**
 * Horizontal padding, and the only thing `density` is allowed to touch. The two
 * tracks are roughly 2:1 so the difference is legible at a glance rather than a
 * two-pixel nudge.
 */
export const paddingXClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: 'px-2.5', sm: 'px-3', md: 'px-4', lg: 'px-6', xl: 'px-7' },
  compact: { xs: 'px-1.5', sm: 'px-2', md: 'px-2.5', lg: 'px-3.5', xl: 'px-4' }
};

/**
 * A standalone glyph's box: 14, 16, 20, 24 and 28px.
 *
 * Its own ladder rather than a step off `controlHeightClasses`, because an icon
 * is not a control — it is content, and it is measured against the text it sits
 * beside rather than against the row it sits in.
 *
 * `iconClasses` is the other half of the same idea and is not this: that one
 * sizes a glyph *inside* a control, in `em`, so it tracks the label it belongs
 * to. This one is for the glyph that is the whole object.
 */
export const iconSizeClasses: Record<PlassSize, string> = {
  xs: 'size-3.5',
  sm: 'size-4',
  md: 'size-5',
  lg: 'size-6',
  xl: 'size-7'
};

/**
 * A tick box: the square a PlCheckbox draws and the circle a PlRadioGroup draws.
 *
 * Its own ladder rather than a step off `controlHeightClasses`, because a tick
 * is not a control you can put a label inside — it is an indicator next to one,
 * and it is sized against the text beside it rather than against the row.
 */
export const tickSizeClasses: Record<PlassSize, string> = {
  xs: 'size-3.5',
  sm: 'size-4',
  md: 'size-4.5',
  lg: 'size-5',
  xl: 'size-6'
};

/**
 * And its own radius, well below the control ladder's.
 *
 * `--plass-radius-md` is 12px, which on an 18px box is most of the way to a
 * circle — and a checkbox that is round is a radio button. The intent is the
 * same fillet as everywhere else, measured against a much smaller object.
 */
export const tickRadiusClasses: Record<PlassSize, string> = {
  xs: 'rounded-[0.25rem]',
  sm: 'rounded-[0.3125rem]',
  md: 'rounded-[0.375rem]',
  lg: 'rounded-[0.4375rem]',
  xl: 'rounded-[0.5rem]'
};

/**
 * The dot inside a checked radio.
 *
 * Whole pixels at every step rather than a percentage of the ring around it —
 * and, which is the half that was missing, whole pixels *of margin* as well.
 * A diameter can be an exact 7px and still be centred at x.5, because what
 * decides the offset is `(box − border − border − dot) / 2`: a 7px dot inside
 * an 18px ring with a 1px edge sits 4.5px from each side, and a circle whose
 * four sides are antialiased at half coverage reads as "the dot is not
 * centred" even though the box says it is — and reads as *up and to the left*,
 * because that is the way the paint rounds.
 *
 * So every dot here has the same parity as the ring's content box: 12/6, 14/6,
 * 16/8, 18/8, 22/10. The ratio wanders between 38% and 44% as a result, which
 * is the price, and it is invisible next to the thing it buys.
 *
 * **The dot grows out of the middle rather than appearing at full size**, so
 * the size is a pair: nothing until the option is chosen, and the diameter
 * above once it is. It is the box that grows and not a `scale` — the ring is a
 * fixed-size flex centre, so the two values are laid out around the same point
 * and nothing outside the ring can be moved by either of them. Both classes
 * have to be written out here rather than composed at the call site, because
 * Tailwind only generates a utility it has seen spelled out in a source file.
 */
export const tickDotClasses: Record<PlassSize, string> = {
  xs: 'size-0 data-[checked]:size-1.5',
  sm: 'size-0 data-[checked]:size-1.5',
  md: 'size-0 data-[checked]:size-2',
  lg: 'size-0 data-[checked]:size-2',
  xl: 'size-0 data-[checked]:size-2.5'
};

/**
 * The line box a tick and its label share.
 *
 * Both the tick's wrapper and the label are measured against it: the wrapper is
 * `h-[1lh]` so the box centres on the label's *first* line rather than on the
 * whole block, and that only lines up if the two agree on what a line is. Left
 * to inherit, `1lh` picks up whatever leading the host page happens to set and
 * the tick drifts a pixel or two off the text beside it.
 *
 * It is `controlTextLeadingClasses` and not a ratio of its own, and that is the
 * whole point of it having moved: a ratio produces a fractional line box at
 * every step but one — 14px of text at 1.4 is a 19.6px line — and an 18px tick
 * centred in 19.6px starts at 0.8px, which drags the ring, its edge and the dot
 * inside it off the pixel grid together. The table's line boxes are whole
 * numbers with the same parity as the ticks that sit in them (16/14, 18/16,
 * 20/18, 24/20, 28/24), so every one of those offsets is a whole pixel.
 *
 * The label needs no leading of its own; it inherits this one, which is the
 * only way the two can be guaranteed to agree.
 */
export const tickRowTextClasses = controlTextLeadingClasses;

/**
 * The same two tracks again, as raw lengths.
 *
 * These exist for one element: a table cell. `<td>` and `<th>` are among the
 * very few tags that host stylesheets still style by name — VitePress's
 * `.vp-doc td`, Tailwind Typography's `.prose td`, every CSS framework ever —
 * and all of those are two-class selectors that a one-class utility cannot
 * outrank. A table therefore writes its cell padding inline, where nothing can
 * reach it.
 *
 * Keep these in step with `paddingXClasses`. They are the same numbers: the
 * Tailwind spacing scale is 0.25rem per step.
 */
export const paddingXValues: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: '0.625rem', sm: '0.75rem', md: '1rem', lg: '1.5rem', xl: '1.75rem' },
  compact: { xs: '0.375rem', sm: '0.5rem', md: '0.625rem', lg: '0.875rem', xl: '1rem' }
};

/** Between a control's own parts — an icon and its label. */
export const gapClasses: Record<PlassSize, string> = {
  xs: 'gap-1',
  sm: 'gap-1.5',
  md: 'gap-2',
  lg: 'gap-2.5',
  xl: 'gap-3'
};

/** Between a label, the control under it and the text under that. */
export const stackGapClasses: Record<PlassSize, string> = {
  xs: 'gap-1',
  sm: 'gap-1.5',
  md: 'gap-1.5',
  lg: 'gap-2',
  xl: 'gap-2'
};

/* ---------------------------------------------------------------------------
 * Sheets
 *
 * A control holds one line of text at a fixed height, which is what every
 * ladder above is about. A *sheet* — a Card, an Accordion section, an Alert, a
 * Modal — holds a heading, a paragraph and a footer, and all three of them
 * wrap. That is a different problem, and these tables are its answer.
 *
 * A sheet's subtitle deliberately has no table of its own: it is
 * `metaTextClasses`, the same step below the body that a field's description
 * sits on.
 * ------------------------------------------------------------------------- */

/**
 * A sheet's own padding, which is not a control's.
 *
 * `paddingXClasses` is the room a label needs beside the edge of the key it is
 * printed on. This is the margin a sheet keeps around whatever it is holding,
 * and it is bigger, because the thing inside is a paragraph rather than a word.
 * Both axes are offered separately: a sheet with hairlines between its sections
 * gives its vertical padding away to them.
 */
export const sheetPaddingXClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: 'px-2.5', sm: 'px-3.5', md: 'px-5', lg: 'px-6', xl: 'px-7' },
  compact: { xs: 'px-2', sm: 'px-2.5', md: 'px-3.5', lg: 'px-4', xl: 'px-5' }
};

export const sheetPaddingYClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: 'py-2.5', sm: 'py-3.5', md: 'py-5', lg: 'py-6', xl: 'py-7' },
  compact: { xs: 'py-2', sm: 'py-2.5', md: 'py-3.5', lg: 'py-4', xl: 'py-5' }
};

/**
 * A sheet's heading: one step above the body, on the same ladder the controls
 * use, so a card's title lines up with the buttons that end up inside it.
 */
export const sheetTitleClasses: Record<PlassSize, string> = {
  xs: 'text-[0.75rem]/[1rem]',
  sm: 'text-[0.8125rem]/[1.125rem]',
  md: 'text-[0.9375rem]/[1.25rem]',
  lg: 'text-[1.0625rem]/[1.5rem]',
  xl: 'text-[1.25rem]/[1.75rem]'
};

/**
 * Body copy: the control type scale with the leading opened up, because a
 * label is one line and a body is a paragraph.
 */
export const sheetBodyClasses: Record<PlassSize, string> = {
  xs: 'text-[0.6875rem]/[1rem]',
  sm: 'text-[0.75rem]/[1.125rem]',
  md: 'text-[0.8125rem]/[1.375rem]',
  lg: 'text-[0.9375rem]/[1.5rem]',
  xl: 'text-[1.0625rem]/[1.75rem]'
};

/** Between a sheet's sections, when there are no hairlines to separate them. */
export const sheetSectionGapClasses: Record<PlassSize, string> = {
  xs: 'gap-1.5',
  sm: 'gap-2',
  md: 'gap-3',
  lg: 'gap-3.5',
  xl: 'gap-4'
};

/**
 * The hairline that scores a sheet into sections — a card's body from its
 * footer, one accordion fold from the next, one table row from the next.
 *
 * `--plass-divider` and **not** the `--plass-glass-line` the sheet's own edge is
 * drawn in, which is what this used to be. The edge line is white light caught
 * on a cut edge, and it reads because what is behind it is the page wash. The
 * same white laid *across* the middle of the sheet has the sheet behind it
 * instead, and a white line on a 62%-white pane over a near-white page is not a
 * line — which is why a light-mode list, card or table had no visible structure
 * at all unless the host page happened to be drawing its own.
 */
export const sheetLineClasses = 'border-t [border-color:var(--plass-divider)]';

/** Title to subtitle. Tight — they are one block of text, not two sections. */
export const sheetHeaderGapClasses: Record<PlassSize, string> = {
  xs: 'gap-0.5',
  sm: 'gap-0.5',
  md: 'gap-1',
  lg: 'gap-1',
  xl: 'gap-1.5'
};

/* ---------------------------------------------------------------------------
 * Surface
 * ------------------------------------------------------------------------- */

/**
 * Glass: a translucent fill over a heavily blurred backdrop.
 *
 * The blur is the whole material. Plass is not trying to let you read what is
 * behind a sheet — it is trying to make the sheet look thick, which is why the
 * radius is 22px and not the 8–10px a frosted-acrylic language would use.
 * Below about 14px the surface stops being glass and becomes a white box with
 * an alpha on it.
 *
 * `-webkit-backdrop-filter` is written alongside the standard property because
 * Safari still needs it, and Tailwind will not add it for an arbitrary value.
 *
 * For a reader who has asked for less transparency `--plass-blur` is `none` and
 * the glass tokens are opaque (`styles.css`), so a surface that pairs these with
 * a `--plass-glass*` fill needs nothing of its own for that reader.
 */
export const glassClasses =
  '[backdrop-filter:var(--plass-blur)] [-webkit-backdrop-filter:var(--plass-blur)]';

/**
 * The house transition.
 *
 * One duration and one curve, applied the same way in both directions — a key
 * going down and a key coming back up are the same spring. `filter` is in the
 * list because that is what hover and press actually move.
 *
 * `background-image` is in it for WebKit, the one engine that eases one
 * gradient into another, which is a solid surface changing family. None of them
 * eases a gradient to or from `none`, and Chromium and Firefox ease no gradient
 * at all, so a fill that comes and goes with a state — a tick, a switch, a
 * chosen day — is not a background but a layer of its own, faded by its
 * opacity: `.plass-fill` in `styles.css`.
 *
 * `opacity` is in it because half the library already writes an opacity as a
 * *state*: `opacity-50` is what disabled looks like everywhere, a `PlBackTop`
 * appears and goes on `opacity-0`, and a `PlImage` uncovers itself the moment
 * the picture decodes. Without it in the list every one of those is a value
 * that changes between two frames, which is the one thing the house transition
 * exists to prevent.
 *
 * There is no `transform` in the list and none should be added to a *control*:
 * scaling a key resamples its label, and text that shimmers under the cursor
 * undoes the restraint everything else is spending effort on. A surface that
 * holds content rather than being pressed — a Card — may lift, and does.
 *
 * Under reduced motion the new colours arrive at once instead of easing in, as
 * the Flutter surfaces do. Nothing waits on the end of one of these, so no
 * duration is kept for a `transitionend` to arrive on.
 */
export const transitionClasses = /* @__PURE__ */ [
  '[transition-property:background-color,background-image,border-color,box-shadow,color,filter,opacity]',
  '[transition-duration:var(--plass-duration)]',
  '[transition-timing-function:var(--plass-ease)]',
  'motion-reduce:[transition-duration:0ms]'
].join(' ');

/**
 * The focus ring, written as the `outline` shorthand rather than Tailwind's
 * `outline-2` + colour pair: the utilities route the style through
 * `--tw-outline-style`, which any `outline-none` on the element (ours or a
 * consumer's) would zero out.
 *
 * An `outline` and not a `ring`, which is the other way this could be drawn:
 * Tailwind's `ring-*` is a `box-shadow`, and every Plass surface already spends
 * its `box-shadow` on the elevation, the tinted glow and the gloss line. A ring
 * would have to be spliced into that chain in each of the three variants, and
 * the first one that forgot would silently lose its focus ring.
 *
 * **It is flush.** The offset used to be 2px, and a 2px gap is the one thing a
 * ring must not have on a control that already draws an edge of its own: a
 * field, a select, a tick, a switch. The eye reads the field's hairline, then a
 * band of page, then the ring — three concentric rectangles where there is one
 * object, and the control looks as though it has come loose from the ring
 * around it. At offset 0 the outline sits directly on the outside of the edge
 * and the edge simply thickens and takes the family's colour, which is what
 * "this one is focused" should look like.
 *
 * Nothing is lost on a control with no edge either: the outline is still drawn
 * entirely *outside* the border box, so on a filled key it is a rim against the
 * page rather than a band over the fill.
 */
export const focusRingClasses =
  'focus-visible:[outline:2px_solid_var(--p-ring)] focus-visible:[outline-offset:0px]';

/** The same ring, drawn by whichever descendant actually takes focus. */
export const focusWithinRingClasses =
  'has-[:focus-visible]:[outline:2px_solid_var(--p-ring)] has-[:focus-visible]:[outline-offset:0px]';

/**
 * The same ring again, turned inward.
 *
 * For an element that is *inside* something that clips — a segment in a
 * groove, a tab on a rail, a row in a sheet with rounded corners, an accordion
 * header in a scored pane. A ring drawn outside those is a ring with its top or
 * its bottom sliced off by the container's own overflow, so it is drawn just
 * inside the edge instead. Same width, same colour, same absence of a gap.
 */
export const focusRingInsetClasses =
  'focus-visible:[outline:2px_solid_var(--p-ring)] focus-visible:[outline-offset:-2px]';

/**
 * Where a control drawn smaller than 24px is pressed from.
 *
 * WCAG 2.5.8 asks for a target at least 24px square. The `::before` is that
 * square, centred on the control whatever size the control is, and placed out
 * of the flow so nothing around it moves. On a control that is already larger
 * the inset turns positive and the square sits inside it, where it changes
 * nothing.
 */
export const targetClasses = 'relative before:absolute before:inset-[calc(50%-12px)]';

/**
 * The safe area on the inline edge a pinned control is against, as
 * `--p-safe-inline`.
 *
 * `env()` has only physical names, so which of `left` and `right` is the start
 * is the direction's question, and a style attribute cannot ask it. The `rtl:`
 * variant can, so the class picks the side and the inline inset reads it, with
 * `0px` behind the slot for a class that was never generated. A floating action
 * button and a floating back-to-top button both stand off it, and a landscape
 * cutout would cover either one otherwise.
 */
export const safeInlineClasses: Record<'Start' | 'End', string> = {
  Start:
    '[--p-safe-inline:env(safe-area-inset-left,0px)] rtl:[--p-safe-inline:env(safe-area-inset-right,0px)]',
  End: '[--p-safe-inline:env(safe-area-inset-right,0px)] rtl:[--p-safe-inline:env(safe-area-inset-left,0px)]'
};

/** `sheetPaddingYClasses`, as the slot `safeSheetClasses` adds to. */
export const sheetInsetYClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: {
    xs: '[--p-inset-y:--spacing(2.5)]',
    sm: '[--p-inset-y:--spacing(3.5)]',
    md: '[--p-inset-y:--spacing(5)]',
    lg: '[--p-inset-y:--spacing(6)]',
    xl: '[--p-inset-y:--spacing(7)]'
  },
  compact: {
    xs: '[--p-inset-y:--spacing(2)]',
    sm: '[--p-inset-y:--spacing(2.5)]',
    md: '[--p-inset-y:--spacing(3.5)]',
    lg: '[--p-inset-y:--spacing(4)]',
    xl: '[--p-inset-y:--spacing(5)]'
  }
};

/**
 * The × that takes something off a chip.
 *
 * Here rather than in `PlChip` because a `PlCombobox` draws the same affordance
 * on the chips *it* puts in its field, and it cannot reach into the component to
 * borrow one — Base UI owns that button so the primitive can wire it up. Two
 * copies of this would be two ×s that stop matching.
 *
 * Kept quiet until it is wanted: the glyph sits at 70% until the pointer or the
 * keyboard arrives.
 *
 * Drawn at the size of the label, and pressed from a 24px square, the minimum
 * target size of WCAG 2.5.8, through `targetClasses`. It comes after the label
 * or the trigger in the markup and is positioned, so where the square reaches
 * over one of them the × has the press, and the neighbour keeps everything
 * outside the square.
 *
 * `p-0` because a browser pads a button on every side, and
 * `plass-ui/styles.css` does not reset that padding: WebKit's is a pixel deeper
 * below than above, which would sit the × half a pixel high.
 */
export const chipRemoveClasses = /* @__PURE__ */ [
  targetClasses,
  'ms-0.5 inline-flex shrink-0 items-center justify-center rounded-full p-0',
  'size-[1.15em] cursor-pointer opacity-70',
  '[transition:opacity_var(--plass-duration)_var(--plass-ease)]',
  'motion-reduce:[transition-duration:0ms]',
  'hover:opacity-100 focus-visible:opacity-100',
  focusRingClasses,
  'disabled:cursor-not-allowed'
].join(' ');

/** Icons track their label rather than carrying a size of their own. */
export const iconClasses = '[&_svg]:pointer-events-none [&_svg]:size-[1.2em] [&_svg]:shrink-0';

/**
 * A picture handed over as the whole of a slot: a PlCarousel's slide, the logo
 * standing in for a PlAvatar.
 *
 * Both are documented as taking a bare `<img>`, and a bare `<img>` is inline and
 * as large as its file: a slide would hang a descender gap under the photograph
 * and a logo would overflow the circle. This lays it out the way a page reset
 * lays out every picture — a block no wider than its box, with its height
 * following its width — for these slots only, now that `plass-ui/styles.css`
 * leaves the page's own pictures where the page put them.
 *
 * Inside `:where()`, so at specificity 0 like the reset it replaces: a class the
 * caller put on the picture still wins, and `h-16 object-cover` on a slide keeps
 * its height rather than being handed `auto` back. Written one selector per
 * class, as `PlAspectRatio`'s are, rather than as a comma list in one variant.
 */
export const pictureSlotClasses = /* @__PURE__ */ [
  '[:where(&>img)]:block',
  '[:where(&>img)]:max-w-full',
  '[:where(&>img)]:h-auto',
  '[:where(&>video)]:block',
  '[:where(&>video)]:max-w-full',
  '[:where(&>video)]:h-auto'
].join(' ');

/**
 * Text for a screen reader and nobody else.
 *
 * Not `hidden`, not `display:none` and not `opacity:0` — the first two take the
 * text off the accessibility tree along with the screen, and the third leaves a
 * clickable ghost the size of the words. A 1px clipped box is the one form that
 * is invisible to a sighted reader and present to every other kind.
 *
 * The text effects put their line in one of these and draw what a sighted
 * reader sees as generated content beside it, so this copy is the only text
 * there is: the one a crawler indexes and the one a selection copies.
 */
export const srOnlyClasses =
  'absolute size-px overflow-hidden whitespace-nowrap [clip-path:inset(50%)]';

/**
 * The drawn copy of a text effect whose line changes while it runs, holding the
 * room of the line it arrives at.
 *
 * Two pieces of generated content in one grid cell: `data-text`, the frame
 * being drawn, and `data-sample`, the finished line, laid out and not drawn.
 * The cell is as wide as the wider of the two, so the box has the finished
 * line's width from the first paint, and a frame that is narrower — a count
 * still short of its figure — no longer moves the text around it as it grows.
 * The frame is the first of the two, so it is the one the grid takes its
 * baseline from, and it sits on the line of the text around it.
 */
export const drawnCopyClasses = /* @__PURE__ */ [
  'inline-grid',
  'before:[grid-area:1/1]',
  'before:content-[attr(data-text)]',
  'after:invisible',
  'after:[grid-area:1/1]',
  'after:content-[attr(data-sample)]'
].join(' ');

/* ---------------------------------------------------------------------------
 * Colour slots
 *
 * These are inline styles rather than Tailwind arbitrary properties on purpose:
 * Tailwind only sees class names that appear literally in the source, so the
 * alternative is one hardcoded `[--p-fill:var(--plass-primary-fill)]` per
 * family per component. Generating the slots keeps adding a colour family down
 * to one entry in `PlassColor` plus its tokens in `styles.css`.
 * ------------------------------------------------------------------------- */

/**
 * The tinted lift — the shadow a control casts in its own colour, and the
 * single loudest thing in the design language.
 *
 * It is deliberately **not** part of the elevation ladder, and it does not
 * scale with `elevation`. Elevation says how far a surface is off the page;
 * this says what the surface is made of, and a `danger` button one step higher
 * is not a redder piece of glass. The two are composed in the same `box-shadow`
 * and each one moves on its own.
 *
 * It reads `--p-tint` and not `--p-glow`: the tint is the family colour bleeding
 * into a shadow *under* the control, the glow is the light that arrives *on* it
 * with the pointer. Two different lights, two different slots.
 */
const lift = '0 6px 16px -4px var(--p-tint)';
const liftHover = '0 10px 24px -6px var(--p-tint)';
/* Pressed, the control is against the sheet and its tint has nowhere to fall. */
const liftPress = '0 2px 6px -2px var(--p-tint)';

/**
 * Every slot a control reads.
 *
 * The three elevation slots are resolved here rather than in CSS because
 * hovering adds a level and pressing removes one, and doing that arithmetic in
 * a stylesheet would mean four ladders instead of one.
 *
 * `variant` is taken for one reason: the two interaction-light slots switch
 * with it. Light thrown onto a filled surface is white; onto a tinted or a bare
 * one it has to be the family's own soft tint, or there is nothing for it to
 * show up against.
 */
export function controlSlots(
  color: PlassColor,
  elevation: PlassElevation,
  variant: PlassVariant
): React.CSSProperties {
  const onFill = variant === 'solid';

  return {
    '--p-fill': `var(--plass-${color}-fill)`,
    '--p-on-solid': `var(--plass-${color}-on-solid)`,
    '--p-accent': `var(--plass-${color}-accent)`,
    '--p-tint': `var(--plass-${color}-tint)`,
    '--p-soft': `var(--plass-${color}-soft)`,
    '--p-soft-hover': `var(--plass-${color}-soft-hover)`,
    '--p-soft-press': `var(--plass-${color}-soft-press)`,
    '--p-line': `var(--plass-${color}-line)`,
    '--p-line-hover': `var(--plass-${color}-line-hover)`,
    '--p-ring': `var(--plass-${color}-ring)`,
    '--p-glow': onFill ? 'var(--plass-glow-on-fill)' : `var(--plass-${color}-soft)`,
    '--p-flash': onFill ? 'var(--plass-flash-on-fill)' : `var(--plass-${color}-soft-hover)`,
    '--p-elev': `var(--plass-shadow-${elevation})`,
    '--p-elev-hover': `var(--plass-shadow-${Math.min(elevation + 1, 4)})`,
    '--p-elev-press': `var(--plass-shadow-${Math.max(elevation - 1, 0)})`,
    '--p-lift': lift,
    '--p-lift-hover': liftHover,
    '--p-lift-press': liftPress
  } as React.CSSProperties;
}

/**
 * The same slots for a surface that **holds** content rather than being
 * pressed: a Box, a Card, a PlTextField's shell, a popup.
 *
 * There is no `--p-fill` and no `--p-lift` here, and that is the point. A
 * container's sheet is the undyed glass, because what it holds arrives with its
 * own colours and tinting the sheet under them puts every one on a background
 * it was not chosen against. The family shows up in the hairline, the focus
 * ring and the caret, and the glass stays clear.
 *
 * The two interaction-light slots **are** here, and they are not an exception
 * to that. A dye is what a surface is; the light is where the pointer is, and a
 * field answering a pointer is as true a claim as a key answering one. They
 * take the family's own tint in all three variants rather than switching on the
 * variant as `controlSlots` does, because none of these three is a coloured
 * fill: a `solid` field is the well, which is the glass at its most opaque, and
 * white light on it is white light on a near-white sheet.
 *
 * Declaring them costs a surface that never lights up two custom properties and
 * nothing else — both layers are `opacity: 0` until `.plass-glow` is on the
 * element, and a surface without that class has no layers at all.
 */
export function surfaceSlots(color: PlassColor, elevation: PlassElevation): React.CSSProperties {
  return {
    '--p-accent': `var(--plass-${color}-accent)`,
    '--p-soft': `var(--plass-${color}-soft)`,
    '--p-soft-hover': `var(--plass-${color}-soft-hover)`,
    '--p-soft-press': `var(--plass-${color}-soft-press)`,
    '--p-line': `var(--plass-${color}-line)`,
    '--p-line-hover': `var(--plass-${color}-line-hover)`,
    '--p-ring': `var(--plass-${color}-ring)`,
    '--p-glow': `var(--plass-${color}-soft)`,
    '--p-flash': `var(--plass-${color}-soft-hover)`,
    '--p-elev': `var(--plass-shadow-${elevation})`,
    '--p-elev-hover': `var(--plass-shadow-${Math.min(elevation + 1, 4)})`,
    '--p-elev-press': `var(--plass-shadow-${Math.max(elevation - 1, 0)})`
  } as React.CSSProperties;
}

/**
 * The same slots again for a **field's** shell, with the interaction light
 * turned down.
 *
 * A field is the one lit surface in the library that is not finished with the
 * moment it has been pressed. A key takes a bloom for as long as the pointer is
 * crossing it and then the reader has moved on; a field is clicked once and then
 * written in, and for that minute the light sits under the words being typed and
 * follows a pointer that is no longer being moved. At a key's strength it reads
 * as a stain on the sentence rather than as the surface answering.
 *
 * So both layers are mixed down to `--plass-glow-field-strength` of the family's
 * tint — the colour is dimmed rather than the layer's opacity, because opacity
 * is what `.plass-glow` animates between its two states and what
 * `[data-quiet]` takes over while the field is being typed into.
 *
 * Everything else is `surfaceSlots`. A field's sheet is still undyed glass, and
 * the family still reaches it through the hairline, the ring and the caret.
 */
export function fieldSlots(color: PlassColor, elevation: PlassElevation): React.CSSProperties {
  return {
    ...surfaceSlots(color, elevation),
    '--p-glow': `color-mix(in oklab, var(--plass-${color}-soft) var(--plass-glow-field-strength), transparent)`,
    '--p-flash': `color-mix(in oklab, var(--plass-${color}-soft-hover) var(--plass-glow-field-strength), transparent)`
  } as React.CSSProperties;
}

/* ---------------------------------------------------------------------------
 * Shared state treatments
 * ------------------------------------------------------------------------- */

/**
 * The edge a surface that is only a fill gets back in forced-colours mode.
 *
 * Windows' contrast themes drop every background image and box shadow, so a
 * `solid` button — a gradient with no border — is left as a label floating on
 * the page, and a `solid` field as a caret with no box around it. A border in a
 * system colour gives both their shape back. Nothing changes outside that mode.
 */
export const forcedEdgeClasses = 'forced-colors:border forced-colors:[border-color:ButtonText]';

/**
 * The same for a surface that is not a button — a field, a progress bar's
 * track, a slider's rail, a badge, a message — in the colour the system draws
 * text on the page.
 */
export const forcedFieldEdgeClasses =
  'forced-colors:border forced-colors:[border-color:CanvasText]';

/**
 * A state that is shown by a fill, in forced-colours mode.
 *
 * The system drops the gradient and repaints the background in the page's own
 * colour, so a ticked box, a chosen segment, a pressed toggle and the filled
 * part of a progress bar would look exactly like the empty ones. A system colour
 * written by the page is kept in that mode, so these paint the state in the pair
 * the system uses for a selection, `Highlight` behind `HighlightText`.
 *
 * Never `forced-color-adjust: none` for this. It would keep the colours, and it
 * would also keep the gradient over them and the tinted shadow under them.
 */
export const forcedFillClasses =
  'forced-colors:[background-color:Highlight] forced-colors:[border-color:Highlight] forced-colors:[color:HighlightText]';

/** The same, on a control Base UI marks `data-checked`. */
export const forcedCheckedClasses = /* @__PURE__ */ [
  'forced-colors:data-[checked]:[background-color:Highlight]',
  'forced-colors:data-[checked]:[border-color:Highlight]',
  'forced-colors:data-[checked]:[color:HighlightText]'
].join(' ');

/**
 * The same, on a control Base UI marks `data-pressed`.
 *
 * The attribute is what keeps the fill under the pointer. A pressed toggle's own
 * `hover:` and `active:` washes are a class and a pseudo-class, which outrank
 * `forcedFillClasses`' single class, and a wash that is not a system colour is
 * repainted in the page's colour. Written as a class and an attribute, the fill
 * ties with them and comes after them in the stylesheet.
 */
export const forcedPressedClasses = /* @__PURE__ */ [
  'forced-colors:data-[pressed]:[background-color:Highlight]',
  'forced-colors:data-[pressed]:[border-color:Highlight]',
  'forced-colors:data-[pressed]:[color:HighlightText]'
].join(' ');

/**
 * The label over a highlight that is a separate element — the tile under a
 * chosen segment — which has to be written in the colour drawn on a highlight,
 * or it is the page's text on the system's selection colour.
 */
export const forcedCheckedTextClasses = 'forced-colors:data-[checked]:[color:HighlightText]';

/**
 * The row of a list or a menu that the pointer and the arrow keys have reached,
 * in forced-colours mode. Its tint is the only thing that marks it, and the rows
 * draw no focus ring because the tint is the focus indicator, so without this a
 * keyboard reader in a contrast theme cannot see which row Enter would choose.
 *
 * The colour is written on everything inside the row as well: a description or
 * a shortcut that sets a muted colour of its own is otherwise put back to the
 * page's text colour, which is unreadable on the highlight.
 */
export const forcedHighlightedClasses = /* @__PURE__ */ [
  'forced-colors:data-[highlighted]:[background-color:Highlight]',
  'forced-colors:data-[highlighted]:[color:HighlightText]',
  'forced-colors:data-[highlighted]:**:[color:HighlightText]'
].join(' ');

/** A checked control that is disabled, in the system's colour for unavailable. */
export const forcedDisabledCheckedClasses = /* @__PURE__ */ [
  'forced-colors:border forced-colors:[border-color:GrayText]',
  'forced-colors:data-[checked]:[background-color:GrayText]',
  'forced-colors:data-[checked]:[color:Canvas]'
].join(' ');

/** The fade of a disabled control: most of the saturation gone, and half the opacity. */
const disabledFadeClasses = 'opacity-50 saturate-[0.35]';

/**
 * `disabledClasses` without the fade, for a control disabled together with a
 * surface around it that is already drawn at that fade, such as a chip in a
 * disabled `PlCombobox`. It keeps the look of a disabled control, and a fade of
 * its own would draw it at a quarter.
 */
export const disabledLookClasses: Record<PlassVariant, string> = {
  solid: /* @__PURE__ */ [
    'cursor-not-allowed text-(--p-on-solid) [background-image:var(--p-fill)] shadow-none',
    'forced-colors:border forced-colors:[border-color:GrayText]'
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'cursor-not-allowed border text-(--plass-fg) bg-(--plass-glass)',
    '[border-color:var(--plass-border)] shadow-none'
  ].join(' '),
  ghost: 'cursor-not-allowed bg-transparent text-(--p-accent)'
};

/**
 * Disabled is **the light going out.** The key keeps its shape, its colour and
 * its place in the layout, and stops catching any light: no gloss, no tinted
 * lift, no shadow, most of the saturation gone and half the opacity with it.
 *
 * Opacity is doing real work here rather than standing in for a decision, which
 * is the usual complaint against it. On a page made of translucent sheets, a
 * surface that has gone part-transparent is a surface the page is showing
 * *through* — it has stopped being an object. That reads as unavailable in a
 * way a grey swatch does not, and it is the one state in the library that uses
 * the axis.
 */
export const disabledClasses: Record<PlassVariant, string> = {
  solid: `${disabledLookClasses.solid} ${disabledFadeClasses}`,
  glass: `${disabledLookClasses.glass} ${disabledFadeClasses}`,
  ghost: `${disabledLookClasses.ghost} ${disabledFadeClasses}`
};

/**
 * Read-only keeps the colour and the edge, goes flat and drains most of the
 * saturation — a label that happens to be control-shaped. It is not dimmed:
 * the value is still there to be read and copied, which is the whole difference
 * from `disabled`.
 *
 * The cursor is left to the component. A read-only button stops being something
 * you click; a read-only field is still something you select text out of.
 */
export const readOnlyFilterClasses = 'saturate-[0.55]';

/**
 * The sheet a **container** is drawn on — a PlCard, a PlAccordion, a PlTable, a
 * PlModal's panel. Everything that holds other people's content rather than
 * being pressed.
 *
 * The three variants say what they say everywhere else, read as a *material*
 * rather than as an appearance, and the ladder between them is opacity:
 *
 * - `solid` — the clear glass at its most opaque. The sheet you cannot see the
 *   page through, for a panel that has to sit forward of everything around it.
 *   No border, because a slab that dense has no edge left to catch light on.
 * - `glass` — the canonical Plass sheet, and the default on every container:
 *   translucent, blurred, a white hairline round it and the light lying along
 *   its top edge.
 * - `ghost` — no sheet at all. For a container inside a container, where a
 *   second bordered rectangle is a second rectangle.
 *
 * None of the three is dyed, and there is no `--p-fill` in `surfaceSlots` to
 * dye them with. What a container holds arrives with its own colours; the
 * family reaches the hairline, the focus ring and the caret and stops.
 */
export const sheetRestClasses: Record<PlassVariant, string> = {
  solid: /* @__PURE__ */ [
    glassClasses,
    'text-(--plass-fg) bg-(--plass-glass-press)',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]'
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'border text-(--plass-fg) bg-(--plass-glass)',
    '[border-color:var(--plass-glass-line)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]'
  ].join(' '),
  ghost: 'text-(--plass-fg) bg-transparent'
};

/**
 * The material of a **mark**: a surface that is the thing being coloured and
 * is never pressed — a PlAvatar, a PlBadge, a PlAppLogo's plate. The Flutter
 * build's `markSurface` is the same answer.
 *
 * It sits between a control and a sheet. The sheet takes the tint the way a
 * control's does, because a portrait of one person and a product's icon are
 * each about the thing they are coloured for, and unlike a PlCard's. But there
 * is no pointer to answer, so there is no hover ladder, and the glass edge is
 * the neutral `--plass-border` rather than the sheet's white
 * `--plass-glass-line`: a mark is very often laid on something opaque, a
 * header or a card, where white light on a cut edge draws no edge at all.
 *
 * `solid` carries no gloss line, for the reason a filled PlButton carries none:
 * the gradient is the form. `ghost` keeps a wash at rest rather than being
 * bare, which is the difference between a mark and a control: a ghost button
 * has nothing until the pointer arrives, and a ghost mark with nothing under it
 * is a glyph floating on the page.
 */
export const markRestClasses: Record<PlassVariant, string> = {
  solid: /* @__PURE__ */ [
    'text-(--p-on-solid) [background-image:var(--p-fill)]',
    '[box-shadow:var(--p-elev),var(--p-lift)]',
    forcedFieldEdgeClasses
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'border text-(--p-accent) bg-(--plass-glass)',
    '[border-color:var(--plass-border)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]'
  ].join(' '),
  ghost: 'text-(--p-accent) bg-(--p-soft-press) [box-shadow:var(--p-elev)]'
};

/**
 * The edge of a field that is invalid: the danger colour, at rest, whatever the
 * variant. A field that is wrong says so before the pointer reaches it.
 *
 * Read off the `data-invalid` Base UI puts on `Field.Root`, which is there for
 * the `invalid` prop and for a `PlForm` error alike. An outline rather than a
 * border, laid over where the border is, because a `solid` well and a `ghost`
 * field have no border to colour and gaining one would move their text. The
 * focus ring is an outline too, at a higher specificity, so it takes over.
 */
const fieldInvalidClasses =
  'in-data-invalid:[outline:1px_solid_var(--plass-danger-accent)] in-data-invalid:[outline-offset:-1px]';

/**
 * The shell a field-shaped control is drawn on — a PlTextField's box and a
 * Select's trigger, which have to be indistinguishable or a form looks like two
 * different forms stacked on each other.
 *
 * The three variants say what they say everywhere else, with one deliberate
 * difference: `solid` is not a moulded key. What a field holds is user data,
 * and a caret, a text selection and a placeholder all have to stay legible on
 * top of it, which they are not on a gradient fill. So a `solid` field is the
 * **well** — the glass at its most opaque with an inset shadow falling into it,
 * the one shadow in the library that points downward — and the colour family
 * shows up in the hairline, the ring and the caret instead.
 *
 * The edge is `--plass-border` and not the sheet's own `--plass-glass-line`,
 * which is the same correction a PlCheckbox's tick, a PlRadio's ring and a
 * PlTabs rail already carry, made for the third time and for the last: white
 * light on a cut edge is a claim about the page wash behind the pane, and a
 * field is very often *not* on the page — it is on a card, and a white hairline
 * round a 76%-white box on a white card is a field a reader cannot see the
 * shape of. A neutral hairline reads on both, and it means every edge on a form
 * — the tick beside the field, the switch under it, the rail over it — is one
 * line rather than two kinds of line that only agree on one background.
 */
export const fieldRestClasses: Record<PlassVariant, string> = {
  solid: /* @__PURE__ */ [
    glassClasses,
    'text-(--plass-fg) bg-(--plass-glass-press)',
    '[box-shadow:var(--p-elev),var(--plass-well)]',
    forcedFieldEdgeClasses,
    fieldInvalidClasses,
    'hover:bg-(--plass-glass-hover)',
    'focus-within:bg-(--plass-glass-press)'
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'border text-(--plass-fg) bg-(--plass-glass-hover)',
    '[border-color:var(--plass-border)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]',
    fieldInvalidClasses,
    'hover:bg-(--plass-glass-press) hover:[border-color:var(--p-line)]',
    'focus-within:bg-(--plass-glass-press) focus-within:[border-color:var(--p-line-hover)]'
  ].join(' '),
  // No surface until it is wanted — the field in a table cell that only looks
  // like a field once you go near it.
  ghost: /* @__PURE__ */ [
    'text-(--plass-fg) bg-transparent',
    fieldInvalidClasses,
    'hover:bg-(--p-soft)',
    'focus-within:bg-(--p-soft-hover)'
  ].join(' ')
};

/** The same three, held still. */
export const fieldReadOnlyClasses: Record<PlassVariant, string> = {
  solid: /* @__PURE__ */ [
    glassClasses,
    'text-(--plass-fg) bg-(--plass-glass-press)',
    forcedFieldEdgeClasses,
    `[box-shadow:var(--plass-well)] ${readOnlyFilterClasses}`
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'border text-(--plass-fg) bg-(--plass-glass-hover)',
    '[border-color:var(--plass-border)]',
    `[box-shadow:var(--plass-gloss-glass)] ${readOnlyFilterClasses}`
  ].join(' '),
  ghost: `text-(--plass-fg) bg-transparent ${readOnlyFilterClasses}`
};

/**
 * A length a caller may have written as a bare number.
 *
 * Turns `2` into `2px` and leaves `'0.5rem'` alone, which is the one conversion
 * every prop that accepts a CSS length needs — a divider's thickness, a page
 * layout's height, a sidebar's width. Here rather than in each of them because
 * three copies of two lines are three copies that can disagree about `0`.
 */
export function toLength(value: number | string | undefined): string | undefined {
  return typeof value === 'number' ? `${value}px` : value;
}

/** `false`, `null`, `undefined` and `''` all mean "this slot is not filled". */
export function hasContent(node: React.ReactNode): boolean {
  return node !== undefined && node !== null && node !== false && node !== '';
}

/** Joins class name fragments, dropping the empty ones. */
export function cx(...parts: Array<string | false | null | undefined>): string {
  return parts.filter(Boolean).join(' ');
}
