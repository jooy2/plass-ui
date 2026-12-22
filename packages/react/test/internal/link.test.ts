import { createElement } from 'react';
import { describe, expect, it } from 'vitest';
import { checkedLink, linkHref, safeHref, safeRel } from '../../src/internal/link';

describe('safeRel', () => {
  it('leaves a link that stays in this tab with the rel it was given', () => {
    expect(safeRel(undefined, 'nofollow')).toBe('nofollow');
    expect(safeRel('_self', undefined)).toBeUndefined();
  });

  it('keeps what was asked for and adds the two tokens that protect the opener', () => {
    expect(safeRel('_blank', 'nofollow')).toBe('nofollow noopener noreferrer');
    expect(safeRel('_blank', 'noopener')).toBe('noopener noreferrer');
  });
});

describe('safeHref', () => {
  it('hands back an address a link may go to', () => {
    expect(safeHref('https://example.com/notes')).toBe('https://example.com/notes');
    expect(safeHref('http://example.com')).toBe('http://example.com');
    expect(safeHref('mailto:someone@example.com')).toBe('mailto:someone@example.com');
    expect(safeHref('HTTPS://example.com')).toBe('HTTPS://example.com');
  });

  it('hands back a relative address, which has no scheme to turn down', () => {
    expect(safeHref('/notes')).toBe('/notes');
    expect(safeHref('notes/today')).toBe('notes/today');
    expect(safeHref('#section')).toBe('#section');
    expect(safeHref('//example.com/notes')).toBe('//example.com/notes');
    expect(safeHref('?q=glass')).toBe('?q=glass');
  });

  it('turns down an address that runs code instead of going somewhere', () => {
    expect(safeHref('javascript:alert(1)')).toBeUndefined();
    expect(safeHref('JavaScript:alert(1)')).toBeUndefined();
    expect(safeHref('vbscript:msgbox(1)')).toBeUndefined();
  });

  it('turns it down through the whitespace a browser takes back out', () => {
    expect(safeHref('  javascript:alert(1)')).toBeUndefined();
    expect(safeHref('java\tscript:alert(1)')).toBeUndefined();
    expect(safeHref('java\nscript:alert(1)')).toBeUndefined();
    expect(safeHref('\u0001javascript:alert(1)')).toBeUndefined();
  });

  it('turns down the other schemes a card has no business following', () => {
    expect(safeHref('data:text/html,<script>alert(1)</script>')).toBeUndefined();
    expect(safeHref('file:///etc/hosts')).toBeUndefined();
  });

  it('has nothing to say about an address that was not given', () => {
    expect(safeHref(undefined)).toBeUndefined();
  });
});

describe('linkHref', () => {
  it.each([
    'javascript:alert(1)',
    'javascript:void(0)',
    'JaVaScRiPt:alert(1)',
    '  javascript:alert(1)',
    '\u0001javascript:alert(1)',
    '\tjava\tscript:alert(1)',
    'java\r\nscript:alert(1)',
    'javascript\n:alert(1)'
  ])('takes %j as no address at all', (href) => {
    expect(linkHref(href)).toBeUndefined();
  });

  it.each([
    'https://example.com/notes',
    'mailto:someone@example.com',
    'tel:+15550100',
    'sms:+15550100',
    'myapp://notes/1',
    'blob:https://example.com/1',
    '/notes',
    '#section',
    '',
    // None of these is the scheme: the first two are paths, a space is not taken
    // out of the middle of one, and the last is only named after it.
    '/javascript:alert(1)',
    './javascript:alert(1)',
    'java script:alert(1)',
    'https://example.com/?next=javascript:alert(1)',
    'javascripts:alert(1)'
  ])('hands %j back as it is', (href) => {
    expect(linkHref(href)).toBe(href);
  });

  it('reads what reaches it past the types as React would write it', () => {
    const script = new URL('javascript:alert(1)') as unknown as string;
    const page = new URL('https://example.com') as unknown as string;

    expect(linkHref(script)).toBeUndefined();
    expect(linkHref(page)).toBe(page);
    expect(linkHref(undefined)).toBeUndefined();
    expect(linkHref(null as unknown as string)).toBeNull();
  });
});

describe('checkedLink', () => {
  const bad = 'javascript:alert(1)';

  it('hands a good pair back untouched', () => {
    const element = createElement('a');

    expect(checkedLink('/notes', element)).toEqual({ href: '/notes', render: element });
    expect(checkedLink('/notes', undefined)).toEqual({ href: '/notes', render: undefined });
    expect(checkedLink(undefined, element)).toEqual({ href: undefined, render: element });
  });

  it('drops an element left without an address, which a router throws on', () => {
    expect(checkedLink(bad, createElement('a'))).toEqual({ href: undefined, render: undefined });
    expect(checkedLink(bad, () => createElement('a'))).toEqual({
      href: undefined,
      render: undefined
    });
  });

  it('goes by the address the element brings, which is the one that wins', () => {
    const good = createElement('a', { href: '/en/notes' });

    expect(checkedLink('/notes', createElement('a', { href: bad }))).toEqual({
      href: undefined,
      render: undefined
    });
    expect(checkedLink(bad, good)).toEqual({ href: undefined, render: good });
  });

  it('reads the `to` of a router that names it so', () => {
    const Link = ({ to }: { to: string }) => createElement('a', { href: to });
    const good = createElement(Link, { to: '/notes' });

    expect(checkedLink(undefined, createElement(Link, { to: bad }))).toEqual({
      href: undefined,
      render: undefined
    });
    expect(checkedLink('javascript:void(0)', good)).toEqual({ href: undefined, render: good });
  });
});
