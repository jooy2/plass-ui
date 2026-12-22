'use client';

import * as React from 'react';
import { useDefaults } from '../../internal/defaults.js';
import { useRender } from '@base-ui/react/use-render';
import { useBottomBarHeight } from '../../internal/bottom-bar.js';
import { checkedLink, opensElsewhere } from '../../internal/link.js';
import { useCommitChange } from '../../internal/commit-change.js';
import {
  controlHeightClasses,
  controlSlots,
  controlSquareClasses,
  cx,
  focusRingClasses,
  glassClasses,
  hasContent,
  iconSizeClasses,
  srOnlyClasses,
  transitionClasses
} from '../../internal/styles.js';
import type {
  PlassDensity,
  PlassElevation,
  PlassPosition,
  PlassSize,
  PlassStyleProps
} from '../../types.js';

/** A destination's value. The same restraint `PlBottomNavigation` puts on its own. */
export type PlFloatingBottomNavigationValue = string | number;

/**
 * What an item inherits from the bar around it.
 *
 * `size`, `color`, `variant` and which destination is current all belong to the
 * *set*. A row of discs where the third one is a size out is not a row.
 */
interface FloatingBarContextValue {
  value: PlFloatingBottomNavigationValue | null;
  change: (value: PlFloatingBottomNavigationValue) => void;
  size: PlassSize;
  disabled: boolean;
}

const FloatingBarContext = /* @__PURE__ */ React.createContext<FloatingBarContextValue>({
  value: null,
  change: () => {},
  size: 'md',
  disabled: false
});

export interface PlFloatingBottomNavigationProps
  extends
    Omit<PlassStyleProps, 'variant'>,
    Omit<React.ComponentPropsWithoutRef<'nav'>, 'color' | 'defaultValue' | 'onChange'> {
  /**
   * What the capsule is made of.
   *
   * `glass` is the default and the whole point: a clear sheet over a blurred
   * backdrop with a hairline around it, floating clear of the page. `solid` is
   * the same sheet at its most opaque, for a bar that sits over photography.
   * `ghost` has no capsule at all — the discs float on their own.
   * @default 'glass'
   */
  variant?: PlassStyleProps['variant'];
  /** The destination the reader is on. Use with `onValueChange` for a controlled bar. */
  value?: PlFloatingBottomNavigationValue | null;
  /** Which starts current, for an uncontrolled bar. */
  defaultValue?: PlFloatingBottomNavigationValue | null;
  onValueChange?: (value: PlFloatingBottomNavigationValue) => void;
  /**
   * How the bar sits in the page's scroll.
   * @default 'fixed'
   */
  position?: PlassPosition;
  /**
   * Keeps the bar clear of the home indicator on a phone, by adding
   * `env(safe-area-inset-bottom)` to the gap under it.
   *
   * A browser gives a page that inset only when its viewport meta tag has
   * `viewport-fit=cover`. Without it, this adds nothing.
   * @default true
   */
  safeArea?: boolean;
  /**
   * Drop shadow depth. `2`, against the `0` a bar attached to the window edge
   * takes.
   *
   * That is not an inconsistency: this bar is defined by **not** being part of
   * the page. Every other sheet in the library rests on the page and earns its
   * separation from the glass edge, so a shadow is opt-in; this one hovers over
   * whatever is underneath it, and a capsule lying flat on the content it is
   * floating over reads as a mistake.
   * @default 2
   */
  elevation?: PlassElevation;
  /** Every destination stops answering. */
  disabled?: boolean;
  /** The name the bar is announced by — "Main", "Sections". */
  label?: string;
  /**
   * Renders something other than a `<nav>`. Rarely what you want here: a row of
   * destinations is navigation.
   */
  render?: useRender.RenderProp;
  /** The `PlFloatingBottomNavigationItem`s. */
  children?: React.ReactNode;
}

export interface PlFloatingBottomNavigationItemProps extends Omit<
  React.ComponentPropsWithoutRef<'button'>,
  'value' | 'color'
> {
  /** Identifies the destination. What `onValueChange` reports. */
  value: PlFloatingBottomNavigationValue;
  /** The glyph. It is the whole of what a reader sees. */
  icon?: React.ReactNode;
  /**
   * Renders the item as a link rather than as a button. A `javascript:` address
   * counts as none.
   */
  href?: string;
  /**
   * Renders the disc's link as something other than an `<a>`: the `Link` a
   * router brings. Base UI's own escape hatch, as on `PlTextLink`.
   *
   * Giving one makes the disc a link, as an `href` does, and an `href` on the
   * element wins over the disc's own. A disabled disc is drawn on a plain `<a>`
   * with no address instead, since the element's own `href` would keep it
   * going somewhere.
   */
  render?: useRender.RenderProp;
  /** Unavailable, but still part of the set. */
  disabled?: boolean;
  /**
   * The destination's name.
   *
   * **Never drawn, always read.** A row of glyphs with no names is a row of
   * unnamed buttons, which is the defect this prop exists to make impossible.
   */
  children?: React.ReactNode;
}

/** How far off the floor the capsule sits, on the size ladder. */
const floatGapClasses: Record<PlassSize, string> = {
  xs: 'pb-2',
  sm: 'pb-3',
  md: 'pb-4',
  lg: 'pb-5',
  xl: 'pb-6'
};

/** The same, with the home indicator added underneath it. */
const floatGapSafeClasses: Record<PlassSize, string> = {
  xs: 'pb-[calc(env(safe-area-inset-bottom)+0.5rem)]',
  sm: 'pb-[calc(env(safe-area-inset-bottom)+0.75rem)]',
  md: 'pb-[calc(env(safe-area-inset-bottom)+1rem)]',
  lg: 'pb-[calc(env(safe-area-inset-bottom)+1.25rem)]',
  xl: 'pb-[calc(env(safe-area-inset-bottom)+1.5rem)]'
};

/** The air inside the capsule, around the discs. */
const capsulePaddingClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: 'p-1', sm: 'p-1', md: 'p-1.5', lg: 'p-2', xl: 'p-2.5' },
  compact: { xs: 'p-0.5', sm: 'p-0.5', md: 'p-1', lg: 'p-1', xl: 'p-1.5' }
};

/** Between two discs. */
const discGapClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: 'gap-1', sm: 'gap-1', md: 'gap-1.5', lg: 'gap-2', xl: 'gap-2.5' },
  compact: { xs: 'gap-0.5', sm: 'gap-0.5', md: 'gap-1', lg: 'gap-1', xl: 'gap-1.5' }
};

const positionClasses: Record<PlassPosition, string> = {
  static: '',
  sticky: 'sticky bottom-0 z-20',
  fixed: 'fixed inset-x-0 bottom-0 z-30'
};

/**
 * The capsule.
 *
 * `rounded-full` is one of the very few places the library allows a pill, and it
 * is allowed for the reason a `PlSegmentedButton`'s groove is: this is not a
 * sheet lying on the page, it is an object floating clear of one. The house
 * fillet is about a sheet with its corners cut, and a sheet that is not on
 * anything has no corners to cut.
 */
const capsuleClasses: Record<'solid' | 'glass' | 'ghost', string> = {
  solid: /* @__PURE__ */ [
    glassClasses,
    'bg-(--plass-glass-press)',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]'
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'border bg-(--plass-glass)',
    '[border-color:var(--plass-glass-line)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]'
  ].join(' '),
  ghost: ''
};

/**
 * The key that slides.
 *
 * Always the family's own gradient with that family's tinted shadow under it,
 * whatever the capsule is made of — a key of tinted glass riding in a clear
 * sheet is the design language's own sentence, and `variant` is a statement
 * about the *capsule*. A `ghost` bar is a row of discs with no sheet behind
 * them; the one that is current is still the one that is current.
 *
 * `left`, `top`, `width` and `height` rather than a `translate`: the key is
 * measured off the disc it belongs under, and moving it by its own box is what
 * keeps every glyph in the row unresampled while it travels. `left` and not
 * `inset-inline-start`, because `offsetLeft` is a distance from the left edge
 * and stays one under RTL — pairing a physical measurement with a logical
 * property is what would break the direction.
 *
 * `data-quiet` is the current destination being unavailable, which is the one
 * state the key cannot read off its own props: the light goes out on the key
 * the same way it goes out on the disc over it, or a disabled destination is a
 * dimmed glyph on a fully lit gradient.
 */
const keyClasses = /* @__PURE__ */ [
  'pointer-events-none absolute rounded-full',
  'top-(--p-disc-y) left-(--p-disc-x) h-(--p-disc-h) w-(--p-disc-w)',
  '[background-image:var(--p-fill)]',
  '[box-shadow:var(--plass-shadow-1),var(--p-lift)]',
  // A ring rather than a fill in forced-colours mode: the glyph over it is
  // painted in the page's text colour, which a highlight would swallow.
  'forced-colors:border-2 forced-colors:[border-color:Highlight]',
  'data-[quiet]:opacity-50 data-[quiet]:saturate-[0.35]',
  '[transition-property:left,top,width,height,opacity,filter]',
  '[transition-timing-function:var(--plass-ease)]',
  // Nothing until the first measurement has landed, and nothing under reduced
  // motion; the house duration from then on.
  '[transition-duration:0ms] motion-safe:data-[ready]:[transition-duration:var(--plass-duration)]'
].join(' ');

/**
 * A row of round destinations floating clear of the bottom edge of the window.
 *
 * The other half of `PlBottomNavigation`, and a different object rather than a
 * variant of one: that bar is **attached** to the edge of the window — full
 * width, a hairline against the content, its sheet running under the home
 * indicator — and this one is **not part of the page at all**. Everything that
 * follows comes from that one difference: the capsule, the gap under it, the
 * shadow it defaults to, and the pill corners it is allowed.
 *
 * Every destination is a disc with a glyph in it and no name drawn, which is
 * what keeps a row of five inside the width of a phone. The name is still
 * required and still read out — a row of glyphs with no accessible names is the
 * defect `PlIconButton`'s `label` exists to make impossible, and it would be
 * exactly as easy to ship here.
 *
 * The current destination is a key of **tinted glass** riding in the clear
 * sheet, which is the design language's own sentence with nothing added to it.
 * The key is **one element that travels**, measured off whichever disc is
 * current and animated the way a `PlSegmentedButton`'s tile is — not a fill
 * that appears on one disc while it disappears from another. Two discs
 * cross-fading is two objects; a bar with a key in it has one, and where it
 * goes is the whole of what the component has to say.
 *
 * Nothing is transformed: the key is an empty box, and no glyph is resampled
 * while it travels. That is what lets the house no-transform rule survive a
 * component whose entire point is that something moves.
 *
 * It reads `controlSlots` and not the `surfaceSlots` every other container
 * takes, which is the one place this bar is not a container: the slots a
 * container is given are deliberately undyed — no `--p-fill`, no `--p-on-solid`
 * and no `--p-lift` — and the key is made of all three. Asking a container's
 * slot set for a control's colours is asking for `var(--p-fill)` to resolve to
 * nothing, which is a `background-image` the browser drops on the floor and a
 * current destination that looks exactly like the four beside it.
 */
export const PlFloatingBottomNavigation = /* @__PURE__ */ React.forwardRef<
  HTMLElement,
  PlFloatingBottomNavigationProps
>(function PlFloatingBottomNavigation(
  {
    variant = 'glass',
    size: sizeProp,
    color: colorProp,
    density: densityProp,
    elevation = 2,
    value: valueProp,
    defaultValue = null,
    onValueChange,
    position = 'fixed',
    safeArea = true,
    disabled = false,
    label,
    render,
    className,
    style,
    children,
    ...props
  },
  ref
) {
  const defaults = useDefaults();
  const size = sizeProp ?? defaults.size ?? 'md';
  const color = colorProp ?? defaults.color ?? 'primary';
  const density = densityProp ?? defaults.density ?? 'default';

  const [uncontrolled, setUncontrolled] = React.useState<PlFloatingBottomNavigationValue | null>(
    defaultValue
  );
  const controlled = valueProp !== undefined;
  const value = controlled ? valueProp : uncontrolled;

  const capsuleRef = React.useRef<HTMLDivElement>(null);
  const keyRef = React.useRef<HTMLSpanElement>(null);

  /** The frame that turns the key's transition back on, while one is pending. */
  const readyFrameRef = React.useRef(0);

  /**
   * Writes the current disc's box onto the key as four custom properties.
   *
   * Written straight to the element rather than held in state, exactly as
   * `PlSegmentedButton` writes its tile: a `setState` here would re-render
   * every disc on every resize, and nothing in the tree depends on the numbers
   * except four CSS declarations.
   *
   * `animate` is what separates the two callers. A change of destination is the
   * thing this exists to animate; a resize is the capsule moving under a key
   * that was already in the right place, and animating that is a key that lags
   * behind the window being dragged.
   */
  const measure = React.useCallback((animate: boolean) => {
    const capsule = capsuleRef.current;
    const disc = keyRef.current;

    if (!capsule || !disc) {
      return;
    }

    const current = capsule.querySelector<HTMLElement>('[data-disc][data-current]');

    // A value that names no destination has no disc for the key to sit under,
    // and a key left under the last one would mark a destination nothing says
    // is current. It is hidden, and it appears in place when one is current
    // again rather than flying in from where it was.
    if (!current) {
      cancelAnimationFrame(readyFrameRef.current);
      disc.hidden = true;
      disc.removeAttribute('data-ready');

      return;
    }

    // Every read before the first write, so the measurement costs the one
    // layout the commit or the resize already owes and not one per number.
    //
    // `offsetLeft`/`offsetTop` are measured from the offsetParent's padding
    // edge, and `left`/`top` on an absolutely positioned child resolve against
    // the same box — so the capsule's own padding is already accounted for and
    // must not be subtracted again.
    const x = current.offsetLeft;
    const y = current.offsetTop;
    const width = current.offsetWidth;
    const height = current.offsetHeight;

    // A key that has only just mounted has nowhere to travel *from*, so its
    // first placement is instant however it was asked for — that is what makes
    // the first destination appear under its disc rather than fly in from the
    // left edge of the capsule.
    const instant = !animate || !disc.hasAttribute('data-ready');

    if (instant) {
      cancelAnimationFrame(readyFrameRef.current);
      disc.removeAttribute('data-ready');
    }

    disc.hidden = false;
    disc.style.setProperty('--p-disc-x', `${x}px`);
    disc.style.setProperty('--p-disc-y', `${y}px`);
    disc.style.setProperty('--p-disc-w', `${width}px`);
    disc.style.setProperty('--p-disc-h', `${height}px`);

    // Read off the disc rather than off a prop, because the bar does not know
    // which of its children is unavailable — the items are `children` and the
    // disabled one is whichever of them said so. The same query that measures
    // the box answers it, so there is no second pass.
    disc.toggleAttribute('data-quiet', current.hasAttribute('data-disabled'));

    if (instant) {
      // The duration goes back on in the next frame rather than now, so the
      // browser draws this move at 0ms first and the transition has nothing
      // left to animate. Reading a layout property here would commit the move
      // at once, at the cost of a second layout in the middle of a commit.
      //
      // One frame is enough from either caller. A resize is reported after
      // this frame's callbacks have run, so the next frame's come after this
      // one is drawn. A commit finds the key not ready when it has only just
      // been mounted or shown again, and no browser eases a box out of the
      // `auto` or the `display: none` it was a moment before, or when a resize
      // has just placed it, and then it was drawn in place a frame ago.
      readyFrameRef.current = requestAnimationFrame(() => {
        disc.setAttribute('data-ready', '');
      });
    }
  }, []);

  React.useEffect(() => () => cancelAnimationFrame(readyFrameRef.current), []);

  // Before the browser paints, or the key is visibly at nothing for a frame.
  // Not on every render a parent does, which hands the bar new `children` each
  // time: only on a commit that changed the destination, a prop the discs are
  // sized by, or the discs themselves, a disc made unavailable among them. See
  // `internal/commit-change.ts`.
  useCommitChange(
    capsuleRef,
    [value, variant, size, density, disabled],
    () => measure(true),
    keyRef
  );

  React.useEffect(() => {
    const capsule = capsuleRef.current;

    if (!capsule || typeof ResizeObserver === 'undefined') {
      return;
    }

    const observer = new ResizeObserver(() => measure(false));

    observer.observe(capsule);

    return () => observer.disconnect();
  }, [measure]);

  const change = React.useCallback(
    (next: PlFloatingBottomNavigationValue) => {
      if (!controlled) {
        setUncontrolled(next);
      }

      onValueChange?.(next);
    },
    [controlled, onValueChange]
  );

  const context = React.useMemo(
    () => ({ value: value ?? null, change, size, disabled }),
    [value, change, size, disabled]
  );

  // The whole strip, the gap under the capsule and the home indicator
  // included: all of it is over the end of the page. See
  // `internal/bottom-bar.ts`.
  const barRef = React.useRef<HTMLElement | null>(null);

  useBottomBarHeight(barRef, position === 'fixed');

  const classNames = cx(
    'flex w-full justify-center px-4',
    // The strip the capsule is centred in spans the window, and a transparent
    // band across the bottom of a page that swallowed presses would be a band
    // nobody could scroll through. Only the capsule takes them back.
    position === 'static' ? '' : 'pointer-events-none',
    safeArea ? floatGapSafeClasses[size] : floatGapClasses[size],
    positionClasses[position],
    className
  );

  return useRender({
    render: render ?? <nav />,
    ref: [ref, barRef],
    props: {
      'aria-label': label,
      className: classNames,
      // `controlSlots` and not `surfaceSlots`: the capsule is undyed like every
      // other container, but the key riding in it is a control's surface and is
      // made of three slots a container's set does not carry.
      style: { ...controlSlots(color, elevation, 'solid'), ...style },
      children: (
        <FloatingBarContext.Provider value={context}>
          <div
            ref={capsuleRef}
            className={cx(
              // `relative` is load-bearing twice over: it is what makes the
              // capsule the discs' offsetParent, and what the key is positioned
              // in.
              'pointer-events-auto relative inline-flex items-center rounded-full',
              capsuleClasses[variant],
              capsulePaddingClasses[density][size],
              discGapClasses[density][size],
              transitionClasses
            )}
          >
            {/* Rendered only once a destination is current. A bar with none has
                no key to slide, and mounting it on the first choice is what
                makes that choice appear in place rather than fly in. */}
            {value !== null && value !== undefined ? (
              <span ref={keyRef} aria-hidden="true" className={keyClasses} />
            ) : null}

            {children}
          </div>
        </FloatingBarContext.Provider>
      ),
      ...props
    }
  });
});

/**
 * One destination, as a disc.
 *
 * It has no `size`, no `color` and no `variant` of its own: all three belong to
 * the bar, which is the only place they can be set once and mean the same thing
 * for every disc.
 */
export const PlFloatingBottomNavigationItem = /* @__PURE__ */ React.forwardRef<
  HTMLElement,
  PlFloatingBottomNavigationItemProps
>(function PlFloatingBottomNavigationItem(
  {
    value,
    icon,
    href: hrefProp,
    render: renderProp,
    disabled: disabledProp = false,
    className,
    children,
    onClick,
    ...props
  },
  ref
) {
  const bar = React.useContext(FloatingBarContext);
  const disabled = disabledProp || bar.disabled;
  const selected = bar.value !== null && bar.value === value;
  const { href, render } = checkedLink(hrefProp, renderProp);

  const classNames = cx(
    // `z-10` and a stacking context of its own: the key is painted behind the
    // discs, and without this it would cover the glyph it is under. `p-0`
    // because a browser pads a button on every side, and `plass-ui/styles.css`
    // does not reset that padding: WebKit's is a pixel deeper below than
    // above, which would sit the glyph half a pixel high. A link has none to
    // take, and a caller's `p-*` still outranks it.
    'relative z-10 inline-flex shrink-0 items-center justify-center rounded-full p-0',
    controlHeightClasses[bar.size],
    controlSquareClasses[bar.size],
    '[-webkit-tap-highlight-color:transparent] [touch-action:manipulation]',
    transitionClasses,
    // Offset rather than inset: a disc inside a capsule that is only padding has
    // room around it, and a flush ring on a circle is the circle's own edge
    // thickening — which is the one shape where that reads as a border rather
    // than as focus.
    focusRingClasses,
    disabled
      ? 'cursor-not-allowed opacity-50 saturate-[0.35] text-(--plass-muted-fg)'
      : selected
        ? // No surface of its own. What is under the glyph is the key, which
          // belongs to the bar and is the one thing in the row that travels;
          // a disc that drew its own fill would be a second key appearing
          // wherever the first one had just left.
          'cursor-pointer text-(--p-on-solid)'
        : 'cursor-pointer text-(--plass-muted-fg) hover:text-(--plass-fg) hover:bg-(--plass-glass-hover)',
    className
  );

  const body = (
    <>
      {hasContent(icon) ? (
        <span
          className={cx('flex shrink-0 items-center justify-center', iconSizeClasses[bar.size])}
        >
          {icon}
        </span>
      ) : null}

      {/*
        Never drawn, always read. A disc with a glyph in it has no accessible
        name at all, and this is the only thing standing between the component
        and a row of unnamed buttons.
      */}
      {hasContent(children) ? <span className={srOnlyClasses}>{children}</span> : null}
    </>
  );

  /**
   * The hooks the key is measured from.
   *
   * Attributes rather than a ref per disc, for the reason a `PlSegment` carries
   * `data-segment`: a ref array would mean keeping it in step with however the
   * caller composed the items — through a `.map()`, through a fragment, through
   * a component of their own — and an attribute is the version of that which
   * cannot fall out of step.
   */
  const discAttributes = {
    'data-disc': '',
    'data-current': selected ? '' : undefined,
    'data-disabled': disabled ? '' : undefined
  };

  const press = (event: React.MouseEvent<HTMLElement>) => {
    if (disabled) {
      event.preventDefault();
      return;
    }

    // A page opened in another tab is not the one this bar is on.
    if (!opensElsewhere(event)) {
      bar.change(value);
    }

    onClick?.(event as React.MouseEvent<HTMLButtonElement>);
  };

  // Called on every render and switched off for a button, so a disc that
  // gains or loses its link keeps the same hooks.
  const link = useRender({
    // An unavailable destination has nowhere to go. A router's element would
    // bring its own `href`, which wins the merge, so it is left out here.
    // eslint-disable-next-line jsx-a11y/anchor-has-content, jsx-a11y/anchor-is-valid -- useRender gives the anchor the component's children and the caller's `href`
    render: disabled ? <a /> : (render ?? <a />),
    enabled: Boolean(href || render),
    ref: ref as React.Ref<HTMLAnchorElement>,
    props: {
      href: disabled ? undefined : href,
      // An `<a>` with no `href` has no role, so the link it still is would be
      // read out as plain text and its `aria-disabled` not at all. Said out
      // loud, it is announced as a link that is unavailable, as a disabled
      // `PlNavigationMenuItem` link is, and it stays out of the Tab order.
      role: disabled ? 'link' : undefined,
      'aria-current': selected ? 'page' : undefined,
      'aria-disabled': disabled || undefined,
      ...discAttributes,
      className: classNames,
      onClick: press,
      ...props,
      children: body
    }
  });

  if (link) {
    return link;
  }

  return (
    <button
      ref={ref as React.Ref<HTMLButtonElement>}
      type="button"
      disabled={disabled}
      aria-current={selected ? 'page' : undefined}
      {...discAttributes}
      className={classNames}
      onClick={press}
      {...props}
    >
      {body}
    </button>
  );
});
