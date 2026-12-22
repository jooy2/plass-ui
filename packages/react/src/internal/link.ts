import * as React from 'react';

/**
 * The one thing a `rel` must not lose.
 *
 * `noopener` is what stops a page opened in a new tab reaching back through
 * `window.opener`; `noreferrer` sits beside it for the browsers that still need
 * the pair. The common reason to write a `rel` by hand is `nofollow` or
 * `sponsored`, which is an SEO decision — and spelled as a plain override it
 * would silently take the protection off a link that still opens elsewhere.
 *
 * So the caller's value is **merged** rather than replaced: whatever was asked
 * for is kept, with the two tokens added if they are not already there, and a
 * link that stays in this tab keeps exactly the `rel` it was given.
 *
 * Here rather than in either component that needs it — `PlTextLink` and
 * `PlNavigationMenu` — because two copies of a security default are two copies
 * that can drift, and the one that drifts is the one nobody reads.
 */
export function safeRel(target: string | undefined, rel: string | undefined): string | undefined {
  if (target === undefined || target === '' || target === '_self') {
    return rel;
  }

  return [...new Set([...(rel ?? '').split(/\s+/).filter(Boolean), 'noopener', 'noreferrer'])].join(
    ' '
  );
}

/**
 * Whether a press on a link opens somewhere other than this tab, which leaves
 * the reader where they are.
 *
 * A key held down asks the browser for a new tab, a new window or a saved copy,
 * and a `target` asks for a tab of its own. A bar that moved its current item
 * on one of those would show a page the reader never went to.
 *
 * Read off the element that was pressed rather than off the props, because a
 * router's own element may bring the `target`. A button has neither meaning, so
 * for one the answer is always no.
 */
export function opensElsewhere(event: React.MouseEvent<HTMLElement>): boolean {
  const link = event.currentTarget;

  if (link.tagName !== 'A') {
    return false;
  }

  const target = link.getAttribute('target');

  return (
    event.metaKey ||
    event.ctrlKey ||
    event.shiftKey ||
    event.altKey ||
    (target !== null && target !== '' && target.toLowerCase() !== '_self')
  );
}

/** The schemes an address may carry to be worth drawing as a link. */
const navigableSchemes = new Set(['http:', 'https:', 'mailto:']);

/**
 * A scheme, as a browser reads one: a letter, then letters, digits and the three
 * punctuation marks, up to the colon. A path whose first segment holds a colon
 * after a `/`, a `?` or a `#` has no scheme at all, and the pattern stops there
 * of its own accord because none of the three is in the character set.
 *
 * The control characters and spaces in front, and the tabs and line breaks
 * anywhere in it, are what a browser drops from an address before it reads it.
 */
const schemePattern = /^[\u0000-\u0020]*([a-z][a-z0-9+.\t\n\r-]*:)/i;

/**
 * The scheme a browser would go by, in lower case and with its colon, or
 * `undefined` for a relative address.
 *
 * Anything is taken, because a `URL` object or a `null` out of an API reaches an
 * `href` past the types, and React writes either one as a string.
 */
function schemeOf(address: unknown): string | undefined {
  return schemePattern
    .exec(String(address))?.[1]
    .replace(/[\t\n\r]/g, '')
    .toLowerCase();
}

/**
 * Whether an address is one this library will point an `href` at.
 *
 * Relative addresses pass, and so do `http`, `https` and `mailto`. Everything
 * else is turned down, which in practice means `javascript:` — an address that
 * runs code instead of going somewhere. React 19 refuses to write one, but the
 * peer range starts at React 18, which only warns and then writes it.
 *
 * The test is done on the address the browser navigates to: a tab written into
 * the middle of a scheme is gone by the time it counts. Only the scheme is read,
 * so the rest is handed back untouched.
 *
 * Here beside `safeRel` for the same reason that one is here: which addresses a
 * component will follow is one decision, and it belongs in one place.
 */
export function safeHref(href: string | undefined): string | undefined {
  const scheme = schemeOf(href);

  return scheme === undefined || navigableSchemes.has(scheme) ? href : undefined;
}

/**
 * Whether an address runs code instead of going somewhere: a `javascript:` one,
 * however it is spelled.
 */
function runsScript(address: unknown): boolean {
  return schemeOf(address) === 'javascript:';
}

/**
 * An address as a link may be given it: the one it was handed, or none at all
 * when that one runs code.
 *
 * React 19 refuses to write a `javascript:` address and React 18, which the peer
 * range starts at, writes it as it stands. Every other scheme passes. `safeHref`
 * is an allow list because a chat message is written by a stranger; the links of
 * a menu or of a sentence are usually the app's own, and `tel:`, `sms:` and the
 * scheme of another app are all places to go.
 */
export function linkHref(href: string | undefined): string | undefined {
  return runsScript(href) ? undefined : href;
}

/**
 * The address an element brings with it: its `href`, or the `to` some routers
 * name it.
 */
function ownAddress(render: unknown): unknown {
  if (!React.isValidElement(render)) {
    return undefined;
  }

  const { href, to } = render.props as { href?: unknown; to?: unknown };

  return href ?? to;
}

/**
 * `linkHref` for a link that takes a `render` beside its `href`.
 *
 * What is read is the address the link would end up with. A router's element
 * carries its own, and that one wins, so it is the one read where there is one.
 * The element is dropped along with a refused address: a router's `Link` with no
 * address throws, and data that is turned down should not take the page with it.
 *
 * A component that goes by what this returns draws what it draws with neither
 * prop: a row with an `onClick` is a button again, and a link that is always an
 * `<a>` has no address.
 */
export function checkedLink<Render>(
  href: string | undefined,
  render: Render | undefined
): { href: string | undefined; render: Render | undefined } {
  if (runsScript(ownAddress(render) ?? href)) {
    return { href: undefined, render: undefined };
  }

  return { href: linkHref(href), render };
}
