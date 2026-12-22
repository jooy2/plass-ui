'use client';

import * as React from 'react';
import { useDefaults } from '../../internal/defaults.js';
import { useRender } from '@base-ui/react/use-render';
import { checkedLink } from '../../internal/link.js';
import {
  focusRingClasses,
  gapClasses,
  glassClasses,
  hasContent,
  iconClasses,
  metaTextClasses,
  paddingXClasses,
  radiusClasses,
  sheetBodyClasses,
  surfaceSlots,
  transitionClasses
} from '../../internal/styles.js';
import type {
  PlassDensity,
  PlassElevation,
  PlassSize,
  PlassStyleProps,
  PlassVariant
} from '../../types.js';

/**
 * What a `PlListItem` inherits from the `PlList` around it.
 *
 * A row is meaningless on its own — it is a row *of* something — so `size`,
 * `density` and whether the rows are separated by hairlines belong to the list,
 * not to the member. Passing them on every item would be three chances per row
 * to get one of them wrong, and the failure is silent: a list where item four is
 * a size bigger than the rest.
 *
 * A context rather than `React.Children.map` with `cloneElement`: the moment a
 * caller `.map()`s their data or wraps a row in something of their own, cloning
 * stops reaching the item.
 */
interface ListContextValue {
  size: PlassSize;
  density: PlassDensity;
  dividers: boolean;
}

const ListContext = /* @__PURE__ */ React.createContext<ListContextValue>({
  size: 'md',
  density: 'default',
  dividers: false
});

export interface PlListProps
  extends PlassStyleProps, Omit<React.ComponentPropsWithoutRef<'ul'>, 'color'> {
  /** @default 'glass' */
  variant?: PlassStyleProps['variant'];
  /**
   * Drop shadow depth. `0` is the default — a list is a sheet lying flat, not a
   * key resting on one.
   * @default 0
   */
  elevation?: PlassElevation;
  /**
   * Separates the rows with a hairline instead of with space.
   *
   * It changes more than it sounds like: with dividers the rules have to reach
   * both edges of the sheet, so the list gives up its inner padding and the rows
   * give up their rounded corners. A row cannot be a floating tile and a ruled
   * line at the same time.
   * @default false
   */
  dividers?: boolean;
  /**
   * Renders something other than a `<ul>` — `render={<ol />}` for a list where
   * the order is the point. Base UI's own escape hatch.
   */
  render?: useRender.RenderProp;
  children?: React.ReactNode;
}

export interface PlListItemProps extends Omit<
  React.ComponentPropsWithoutRef<'li'>,
  'color' | 'onClick'
> {
  /**
   * Passing it is what turns the row into a real `<button>`. It lands on that
   * button rather than on the `<li>`, which is why the type is loosened from the
   * list item the shell actually is.
   */
  onClick?: React.MouseEventHandler<HTMLElement>;
  /** Content before the label — an icon, an avatar, a status dot. */
  startIcon?: React.ReactNode;
  /** Content after the label, inside the pressable area. */
  endIcon?: React.ReactNode;
  /** A second line under the label, one step down the type scale and muted. */
  description?: React.ReactNode;
  /**
   * A control pinned to the end of the row — a switch, a menu button.
   *
   * Deliberately outside the pressable area: a row that both navigates and holds
   * a toggle has two things to press, and nesting one button inside another is
   * markup the browser rewrites on parse.
   */
  action?: React.ReactNode;
  /**
   * Renders the row as a link. Mutually exclusive with `onClick` in practice.
   * A `javascript:` address counts as none.
   */
  href?: string;
  /** Marks the row as the chosen one — the open page, the current filter. */
  selected?: boolean;
  /** Unavailable. The light goes out, the same way it does everywhere else. */
  disabled?: boolean;
  /**
   * Renders the row's link as something other than an `<a>`: the `Link` a
   * router brings. Base UI's own escape hatch, as on `PlTextLink`.
   *
   * Giving one makes the row a link, as an `href` does, and an `href` on the
   * element wins over the row's own. A disabled row goes nowhere, so it does
   * not use it.
   */
  render?: useRender.RenderProp;
  /** The label. */
  children?: React.ReactNode;
}

/**
 * The three materials, said the way a *container* says them — the sheet is never
 * dyed, exactly as on a `PlCard`. A list holds other people's content, and that
 * content arrives with its own colours.
 *
 * `ghost` is the one to reach for inside a card: the card is already a sheet,
 * and a second bordered rectangle inside it is a second rectangle.
 */
const variantClasses: Record<PlassVariant, string> = {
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
 * A row's vertical padding. Its own ladder rather than a sheet's, because a row
 * is a line of text in a stack of them and a sheet is a container: the same `md`
 * that gives a card 20px of air would give a list of eight rows the height of a
 * page.
 */
const rowPaddingYClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: 'py-1', sm: 'py-1.5', md: 'py-2', lg: 'py-2.5', xl: 'py-3' },
  compact: { xs: 'py-0.5', sm: 'py-0.5', md: 'py-1', lg: 'py-1.5', xl: 'py-2' }
};

/**
 * A row's horizontal padding: a control's, not a sheet's. The words in a row are
 * a label on a line rather than a paragraph inside a container, and a sheet's
 * inset would push every row's text a third of the way across a narrow list.
 */
const rowPaddingXClasses = paddingXClasses;

/**
 * A row sits one step down the radius ladder from the sheet it is inside — a
 * tile cut out of a sheet cannot have the same corner as the sheet, or the two
 * curves fight along the edge.
 */
const rowRadiusClasses: Record<PlassSize, string> = {
  xs: radiusClasses.xs,
  sm: radiusClasses.xs,
  md: radiusClasses.sm,
  lg: radiusClasses.sm,
  xl: radiusClasses.md
};

/**
 * The rule between two rows, and the rule that makes the sheet give up its
 * padding: `>li+li` rather than a class on each item, so it holds however the
 * caller composed the rows — through a `.map()`, through fragments, through a
 * component of their own that renders a `PlListItem`.
 *
 * `--plass-divider` and not the sheet's white hairline, for the reason a
 * checkbox's edge takes a neutral one: white light on a translucent pane is
 * invisible the moment the list is set on something opaque. It is the same ink
 * a PlCard is scored with and a PlTable rules its rows in, so a list on a card
 * inside a table cell is one family of lines rather than three.
 */
const dividerClasses = '[&>li+li]:border-t [&>li+li]:[border-color:var(--plass-divider)]';

/**
 * A stack of rows.
 *
 * The list is a sheet and the rows are what is on it, which is the whole reason
 * the two are separate components: `size` and `density` are properties of the
 * stack, not of any one line in it, and a context is what carries them down.
 *
 * There is no Base UI primitive under this on purpose. A list is not a composite
 * widget — it has no roving focus, no selection model, no keyboard contract of
 * its own. Reaching for a menu or a listbox primitive to get one would hand
 * every consumer's plain list of links the semantics of a menu, which is the
 * most common way a component library breaks a screen reader.
 */
export const PlList = /* @__PURE__ */ React.forwardRef<HTMLUListElement, PlListProps>(
  function PlList(
    {
      variant = 'glass',
      size: sizeProp,
      color: colorProp,
      density: densityProp,
      elevation = 0,
      dividers = false,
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

    const context = React.useMemo(() => ({ size, density, dividers }), [size, density, dividers]);

    const classNames = [
      // `m-0 list-none` for a caller who renders the stack as the `<ul>` or
      // `<ol>` it reads as: a UA indents both and puts a marker on every row.
      'm-0 flex list-none flex-col',
      radiusClasses[size],
      variantClasses[variant],
      transitionClasses,
      // Without dividers the rows are tiles and the sheet keeps a hair of padding
      // so a hovered row does not run into the edge. With them the rules have to
      // reach the edge, so the padding goes and the rows square off.
      dividers ? `overflow-hidden p-0 ${dividerClasses}` : 'p-1',
      className ?? ''
    ]
      .filter(Boolean)
      .join(' ');

    const element = useRender({
      render,
      ref,
      props: {
        // Tailwind's reset takes the bullets off every `<ul>`, and Safari takes
        // the list semantics off with them. Saying `role="list"` out loud is the
        // one-line fix, and it costs nothing when the reset is not there.
        role: 'list',
        className: classNames,
        style: { ...surfaceSlots(color, elevation), ...style },
        children,
        ...props
      }
    });

    return <ListContext.Provider value={context}>{element}</ListContext.Provider>;
  }
);

/**
 * One row.
 *
 * The shell is always an `<li>`. What changes is what is inside it: a plain run
 * of content, or — when `onClick`, `href` or `render` is given — a real
 * `<button>` or `<a>` wrapping that content, with `action` sitting outside it
 * as a separate control. This is the same shape a `PlChip` uses, for the same
 * two reasons: a `<span>` carrying a click handler is invisible to a keyboard,
 * and a `<button>` inside a `<button>` is markup the browser silently un-nests.
 * A disabled row keeps its element: the `<a>` loses its address and the
 * `<button>` takes `disabled`.
 */
export const PlListItem = /* @__PURE__ */ React.forwardRef<HTMLLIElement, PlListItemProps>(
  function PlListItem(
    {
      startIcon,
      endIcon,
      description,
      action,
      href: hrefProp,
      selected = false,
      disabled = false,
      render: renderProp,
      className,
      children,
      onClick,
      ...props
    },
    ref
  ) {
    const { size, density, dividers } = React.useContext(ListContext);
    const { href, render } = checkedLink(hrefProp, renderProp);
    const linked = Boolean(href || render);
    const interactive = (linked || Boolean(onClick)) && !disabled;

    const padX = rowPaddingXClasses[density][size];
    const padY = rowPaddingYClasses[density][size];

    const bodyClassNames = [
      'flex min-w-0 flex-1 items-center text-start',
      padX,
      padY,
      gapClasses[size],
      sheetBodyClasses[size],
      transitionClasses,
      iconClasses,
      // Squared off when the rows are ruled, for the reason `dividerClasses`
      // exists: a tile and a line are two different ideas about what a row is.
      dividers ? '' : rowRadiusClasses[size],
      // An if/else rather than stacked variants: two Tailwind classes of equal
      // specificity resolve by their order in the generated stylesheet.
      disabled
        ? 'cursor-not-allowed opacity-50 saturate-[0.35]'
        : selected
          ? 'bg-(--p-soft-press) font-medium text-(--p-accent)'
          : '',
      interactive ? `cursor-pointer ${focusRingClasses}` : '',
      // Hover deepens the same tint `selected` already uses, one step down, so a
      // hovered row and the chosen row are the same idea at two strengths.
      interactive && !selected ? 'hover:bg-(--p-soft)' : '',
      interactive && selected ? 'hover:bg-(--p-soft-press)' : ''
    ]
      .filter(Boolean)
      .join(' ');

    const body = (
      <>
        {hasContent(startIcon) ? (
          <span className="flex h-[1lh] shrink-0 items-center text-(--plass-muted-fg)">
            {startIcon}
          </span>
        ) : null}

        <span className="flex min-w-0 flex-1 flex-col">
          {hasContent(children) ? <span className="truncate">{children}</span> : null}
          {hasContent(description) ? (
            <span className={`truncate text-(--plass-muted-fg) ${metaTextClasses[size]}`}>
              {description}
            </span>
          ) : null}
        </span>

        {hasContent(endIcon) ? (
          <span className="flex h-[1lh] shrink-0 items-center text-(--plass-muted-fg)">
            {endIcon}
          </span>
        ) : null}
      </>
    );

    // Called on every render and switched off where the row is not a link, so
    // a row that gains or loses its link keeps the same hooks.
    const link = useRender({
      // An unavailable row has nowhere to go. A router's element would bring
      // its own `href`, which wins the merge, so it is left out here.
      // eslint-disable-next-line jsx-a11y/anchor-has-content, jsx-a11y/anchor-is-valid -- useRender gives the anchor the component's children and the caller's `href`
      render: disabled ? <a /> : (render ?? <a />),
      enabled: linked,
      props: {
        href: disabled ? undefined : href,
        // An `<a>` with no `href` has no role, so the link it still is would be
        // read out as plain text and its `aria-disabled` not at all. Said out
        // loud, it is announced as a link that is unavailable, as a disabled
        // `PlBottomNavigationItem` link is, and it stays out of the Tab order.
        role: disabled ? 'link' : undefined,
        'aria-disabled': disabled || undefined,
        className: bodyClassNames,
        // `aria-current="page"` on a link and `"true"` on a button: the first is
        // "this is the page you are on", the second is "this is the chosen one
        // of these". `aria-pressed` would be a third thing — a toggle — and a
        // selected row is not a toggle. A disabled row is drawn unselected, so
        // it says nothing.
        'aria-current': selected && !disabled ? 'page' : undefined,
        onClick: disabled ? undefined : onClick,
        children: body
      }
    });

    return (
      <li
        ref={ref}
        className={['flex w-full items-center', className ?? ''].filter(Boolean).join(' ')}
        {...props}
      >
        {link ? (
          link
        ) : onClick ? (
          // Still a button while it is disabled, as a disabled `PlChip` is, so
          // it is announced as a button that cannot be pressed, and Tab passes
          // over it. Drawn unselected, it says nothing about being chosen.
          <button
            type="button"
            className={bodyClassNames}
            disabled={disabled}
            aria-current={selected && !disabled ? true : undefined}
            onClick={onClick}
          >
            {body}
          </button>
        ) : (
          // A disabled row with nothing to press is plain text. It keeps
          // `aria-disabled`, which a screen reader does not say on an element
          // with no role, as the mark a stylesheet or a test reads, as a
          // `PlChip` that cannot be pressed does.
          <div className={bodyClassNames} aria-disabled={disabled || undefined}>
            {body}
          </div>
        )}

        {hasContent(action) ? (
          <div className={`flex shrink-0 items-center ${padX}`}>{action}</div>
        ) : null}
      </li>
    );
  }
);
