/**
 * The glyphs more than one component draws.
 *
 * A component that needs a shape nobody else needs draws it in its own file.
 * What lands here is what two components would otherwise each have a copy of —
 * and the reason that matters is not the duplication, it is that two copies
 * drift: a spinner in a PlButton and a spinner in a PlTextField have to be the same
 * object in motion, or a form that is saving looks like two things loading.
 *
 * Every one of them is `block`. An `<svg>` is inline by default and stands on
 * the text baseline with the descender gap under it, so a glyph in a plain
 * `<span>` — a swatch's tick, a sort arrow — would sit a pixel or three off the
 * centre of whatever holds it. Inside a flex row it is blockified anyway;
 * saying it on the glyph is what keeps it right in the places that are not
 * one, without a page reset to do it for them.
 */

import * as React from 'react';
import type { PlassColor } from '../types.js';

/**
 * The one thing in the library that moves on its own, and the only place that
 * is allowed: an indeterminate indicator that does not move is a decoration.
 *
 * Sized in `em` by `iconClasses`, like every other glyph inside a control, so
 * it tracks the label rather than carrying a size of its own.
 */
export function Spinner(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block animate-spin">
      <circle cx="8" cy="8" r="6.5" stroke="currentColor" strokeOpacity="0.25" strokeWidth="2" />
      <path
        d="M14.5 8A6.5 6.5 0 0 0 8 1.5"
        stroke="currentColor"
        strokeWidth="2"
        strokeLinecap="round"
      />
    </svg>
  );
}

/**
 * The disclosure chevron, drawn pointing **down**.
 *
 * One drawing for every direction: a PlAccordion's header, a PlSelect's
 * trigger, a PlPagination's stepper all want the same wedge turned a different
 * way. Turning it is the one allowance the no-transform rule makes — the rule
 * is about a control resampling its own label under the pointer, and a glyph
 * has no text in it to resample.
 */
export function ChevronIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="m4.5 6.5 3.5 3.5 3.5-3.5"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/**
 * The arrow, drawn pointing **right**.
 *
 * One of the two marks a trail can put between its steps, and the one that says
 * "and then" out loud. It is turned back under RTL by whoever draws it rather
 * than being redrawn, the same allowance the chevron takes.
 */
export function ArrowRightIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="M3 8h10m-3.5-3.5L13 8l-3.5 3.5"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/** Three dots: the middle of something that has been folded away. */
export function EllipsisIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <circle cx="3.5" cy="8" r="1.15" fill="currentColor" />
      <circle cx="8" cy="8" r="1.15" fill="currentColor" />
      <circle cx="12.5" cy="8" r="1.15" fill="currentColor" />
    </svg>
  );
}

/**
 * The tick inside a filled box: a `PlCheckbox`, and the box a `PlSelect` row
 * draws with `indicator="checkbox"`. One drawing, so the two cannot drift.
 *
 * `pathLength="1"` makes the stroke one unit long whatever its geometry, so a
 * `stroke-dashoffset` from 1 to 0 draws it on along its length. The caller owns
 * that offset; this only draws the path.
 */
export function CheckMark(): React.ReactElement {
  return (
    <svg viewBox="0 0 12 12" fill="none" aria-hidden="true" className="block size-full">
      <path
        d="M2 6.2 4.6 8.8 10 3.4"
        pathLength={1}
        stroke="currentColor"
        strokeWidth="2"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/** The tick: a chosen option, a ticked menu item, a checked box. */
export function CheckIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="m3.5 8.5 3 3 6-6"
        stroke="currentColor"
        strokeWidth="1.75"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/**
 * The clipboard: one sheet behind another, which is what copying is.
 *
 * `PlCodeBlock`'s bar draws it, and it turns into the tick above once the
 * clipboard has taken the code — the same tick a chosen option wears, because
 * "it worked" is one mark in this library and not two.
 */
export function CopyIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <rect
        x="5.75"
        y="5.75"
        width="7.5"
        height="7.5"
        rx="1.75"
        stroke="currentColor"
        strokeWidth="1.5"
      />
      <path
        d="M10.25 3.6a1.85 1.85 0 0 0-1.5-.85h-4a2 2 0 0 0-2 2v4c0 .62.28 1.17.72 1.54"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
    </svg>
  );
}

/** The angle brackets: the toggle that drops the colouring off a code block. */
export function CodeIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="M5.75 4.5 2.5 8l3.25 3.5m4.5-7L13.5 8l-3.25 3.5"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/**
 * The two steppers' marks.
 *
 * A pair, and they stay one: a minus drawn at a different weight from the plus
 * beside it reads as two toolkits in one control.
 */
export function MinusIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path d="M3.5 8h9" stroke="currentColor" strokeWidth="1.75" strokeLinecap="round" />
    </svg>
  );
}

export function PlusIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path d="M8 3.5v9M3.5 8h9" stroke="currentColor" strokeWidth="1.75" strokeLinecap="round" />
    </svg>
  );
}

/**
 * The ×.
 *
 * One drawing for every dismissal in the library — a file's remove button, an
 * alert's close, a modal's. Two copies of an × drift by half a pixel of stroke
 * weight, and then a page has two kinds of "close" on it.
 */
export function CloseIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="m4.5 4.5 7 7m0-7-7 7"
        stroke="currentColor"
        strokeWidth="1.75"
        strokeLinecap="round"
      />
    </svg>
  );
}

/**
 * The two faces of a button that starts and stops something moving on its own:
 * a triangle for "play", two bars for "stop".
 *
 * Only `PlCarousel` draws them today. They are here rather than in its file
 * because the next thing in the library that plays on its own has to be stopped
 * with the same two marks, or a page has two kinds of "stop" on it.
 *
 * Neither is turned under RTL. They are the marks of a player rather than a
 * direction on the page, and every media control a right-to-left reader has
 * ever used points the triangle the same way.
 *
 * The triangle is filled and stroked with a round join, which is what takes the
 * points off its corners without an arc in the path.
 */
export function PlayIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true">
      <path
        d="M5.5 3.75v8.5L12.5 8Z"
        fill="currentColor"
        stroke="currentColor"
        strokeWidth="1.75"
        strokeLinejoin="round"
      />
    </svg>
  );
}

export function PauseIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true">
      <path
        d="M5.75 4.25v7.5m4.5-7.5v7.5"
        stroke="currentColor"
        strokeWidth="2.25"
        strokeLinecap="round"
      />
    </svg>
  );
}

/** The clock: something that has been started and has not finished. */
export function ClockIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <circle cx="8" cy="8" r="6.25" stroke="currentColor" strokeWidth="1.5" />
      <path
        d="M8 4.5V8l2.4 1.6"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/** The calendar: a page with a binding across the top. The pickers' glyph. */
export function CalendarIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <rect
        x="2.25"
        y="3.25"
        width="11.5"
        height="10.5"
        rx="2"
        stroke="currentColor"
        strokeWidth="1.5"
      />
      <path d="M2.25 6.5h11.5" stroke="currentColor" strokeWidth="1.5" />
      <path
        d="M5.5 1.75v2.5M10.5 1.75v2.5"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
    </svg>
  );
}

/** The chain: a link that stays on this page. */
export function LinkIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="M6.5 9.5a2.75 2.75 0 0 0 4 .25l1.75-1.75a2.75 2.75 0 0 0-3.9-3.9L7.75 5.2"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <path
        d="M9.5 6.5a2.75 2.75 0 0 0-4-.25L3.75 8a2.75 2.75 0 0 0 3.9 3.9l.6-.6"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
    </svg>
  );
}

/** The arrow leaving its box: a link that takes over a new tab. */
export function ExternalLinkIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="M12.75 9.25v2.5a1.5 1.5 0 0 1-1.5 1.5h-7a1.5 1.5 0 0 1-1.5-1.5v-7a1.5 1.5 0 0 1 1.5-1.5h2.5"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <path
        d="M9.5 2.75h3.75V6.5M7.25 8.75l5.75-5.75"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/** The neutral note: a circled `i` without the serif problem an `i` has at 16px. */
function NoteIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <circle cx="8" cy="8" r="6.25" stroke="currentColor" strokeWidth="1.5" />
      <path d="M8 7.25v4" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" />
      <circle cx="8" cy="4.9" r="0.85" fill="currentColor" />
    </svg>
  );
}

/**
 * The filled dot a chosen radio row is marked with.
 *
 * A dot and not a tick, which is the distinction `PlCheckbox` and `PlRadioGroup`
 * make everywhere else: a tick says "and", a dot says "instead of".
 */
export function DotIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true" className="block">
      <circle cx="8" cy="8" r="3.25" />
    </svg>
  );
}

/**
 * A star, filled, in the same 16-unit box every other glyph here uses.
 *
 * `StarIcon` and `StarOutlineIcon` are the same five points traced twice —
 * once painted, once stroked — and they have to be, because `PlRating` lays one
 * over the other and clips the top copy to a fraction of the width. Two stars
 * of two shapes would show as a rim that does not line up with what is inside
 * it.
 */
export function StarIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true" className="block">
      <path d="m8 1.6 1.86 3.9 4.14.56-3.02 2.9.76 4.24L8 11.16 4.26 13.2l.76-4.24L2 6.06l4.14-.56z" />
    </svg>
  );
}

/** The same five points, stroked. See `StarIcon`. */
export function StarOutlineIcon(): React.ReactElement {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
      <path
        d="m8 1.6 1.86 3.9 4.14.56-3.02 2.9.76 4.24L8 11.16 4.26 13.2l.76-4.24L2 6.06l4.14-.56z"
        stroke="currentColor"
        strokeWidth="1.3"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/**
 * One drawing per colour family, and a piece of the design language rather than
 * a convenience.
 *
 * An alert that says "this went wrong" only in red says it only to some
 * readers, so the shape has to carry the meaning too — and that only holds if
 * every component uses the same shape for the same family.
 *
 * `primary` and `secondary` have no severity to draw, so they take the note the
 * informational one uses: three shapes for six families, because the three that
 * mean something are the three worth telling apart.
 *
 * A function and not the table of elements it reads like, because a table is
 * the one shape a bundler cannot take apart: six entries built at module load,
 * kept whole or not at all, and pulled into every component that touches the
 * file. A function declaration is dropped outright by anything that does not
 * call it, which is most of the library.
 */
export function severityIcon(color: PlassColor): React.ReactElement {
  if (color === 'success') {
    return (
      <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
        <circle cx="8" cy="8" r="6.25" stroke="currentColor" strokeWidth="1.5" />
        <path
          d="m5.25 8.25 1.9 1.9 3.6-3.9"
          stroke="currentColor"
          strokeWidth="1.5"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
      </svg>
    );
  }

  if (color === 'warning') {
    return (
      <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
        <path
          d="M7.13 2.6 1.9 11.7a1 1 0 0 0 .87 1.5h10.46a1 1 0 0 0 .87-1.5L8.87 2.6a1 1 0 0 0-1.74 0Z"
          stroke="currentColor"
          strokeWidth="1.5"
          strokeLinejoin="round"
        />
        <path d="M8 6.1v3" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" />
        <circle cx="8" cy="11.2" r="0.85" fill="currentColor" />
      </svg>
    );
  }

  if (color === 'danger') {
    return (
      <svg viewBox="0 0 16 16" fill="none" aria-hidden="true" className="block">
        <circle cx="8" cy="8" r="6.25" stroke="currentColor" strokeWidth="1.5" />
        <path
          d="m5.9 5.9 4.2 4.2m0-4.2-4.2 4.2"
          stroke="currentColor"
          strokeWidth="1.5"
          strokeLinecap="round"
        />
      </svg>
    );
  }

  return <NoteIcon />;
}
