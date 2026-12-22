/**
 * What stands clear of a home indicator and a camera cutout on a sheet that is
 * flush against the window, and on one that floats in it.
 *
 * `env(safe-area-inset-*)` is nothing on a desktop, so the insets are set over
 * the protocol, the way `back-top.test.tsx` sets them, with a different number
 * on every edge.
 */
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { cdp, server } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { PlDrawer, PlModal, PlToastProvider } from 'plass-ui';
import standaloneCss from '../../src/standalone.css?inline';

let sheet: HTMLStyleElement;

beforeAll(() => {
  sheet = document.createElement('style');
  sheet.textContent = standaloneCss;
  document.head.append(sheet);
});

afterAll(() => {
  sheet.remove();
});

const INSETS = { top: 20, left: 40, bottom: 30, right: 10 };
const NONE = { top: 0, left: 0, bottom: 0, right: 0 };

const setSafeArea = (insets: typeof INSETS) =>
  cdp().send('Emulation.setSafeAreaInsetsOverride', { insets });

/** Top, right, bottom and left, in the order CSS writes them. */
function padding(element: Element) {
  const style = getComputedStyle(element);

  return [style.paddingTop, style.paddingRight, style.paddingBottom, style.paddingLeft].map(
    parseFloat
  );
}

const dialog = async () => {
  await expect.poll(() => document.querySelector('[role="dialog"]')).not.toBeNull();

  return document.querySelector('[role="dialog"]')!;
};

describe('on an edge-to-edge screen', () => {
  // The protocol call is Chromium's.
  const emulated = it.runIf(server.browser === 'chromium');

  afterEach(async () => {
    if (server.browser === 'chromium') {
      await setSafeArea(NONE);
    }
  });

  for (const [side, added] of [
    ['left', [20, 0, 30, 40]],
    ['right', [20, 10, 30, 0]],
    ['top', [20, 10, 0, 40]],
    ['bottom', [0, 10, 30, 40]]
  ] as const) {
    emulated(`a drawer on the ${side} clears the three edges it is flush against`, async () => {
      await render(
        <PlDrawer side={side} defaultOpen title="Menu">
          Body
        </PlDrawer>
      );

      const plain = padding(await dialog());

      await setSafeArea(INSETS);
      expect(padding(await dialog())).toEqual(plain.map((edge, index) => edge + added[index]));
    });
  }

  emulated('a drawer with rules clears them as well', async () => {
    await setSafeArea(INSETS);
    await render(
      <PlDrawer side="bottom" dividers defaultOpen title="Menu">
        Body
      </PlDrawer>
    );

    expect(padding(await dialog())).toEqual([0, 10, 30, 40]);
  });

  emulated('an inline drawer leaves the edges to the page', async () => {
    await setSafeArea(INSETS);
    await render(
      <PlDrawer mode="inline" side="left" dividers defaultOpen title="Menu" className="inline-one">
        Body
      </PlDrawer>
    );

    expect(padding(document.querySelector('.inline-one')!)).toEqual([0, 0, 0, 0]);
  });

  emulated('a full-screen modal clears all four, and another stays that far off them', async () => {
    const modal = (fullScreen: boolean) => (
      <PlModal defaultOpen fullScreen={fullScreen} title="Edit">
        Body
      </PlModal>
    );
    const screen = await render(modal(true));
    const plain = padding(await dialog());

    await setSafeArea(INSETS);
    expect(padding(await dialog())).toEqual([
      plain[0] + 20,
      plain[1] + 10,
      plain[2] + 30,
      plain[3] + 40
    ]);

    await screen.rerender(modal(false));
    expect(padding(await dialog())).toEqual(plain);
    expect(padding((await dialog()).parentElement!)).toEqual([36, 26, 46, 56]);
  });

  emulated('a stack of toasts stands off them', async () => {
    await setSafeArea(INSETS);
    await render(<PlToastProvider position="bottom-end">Page</PlToastProvider>);

    const stack = () => document.querySelector('[role="region"]');

    await expect.poll(stack).not.toBeNull();
    expect(padding(stack()!)).toEqual([36, 26, 46, 56]);
  });
});
