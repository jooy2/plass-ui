/**
 * Where the wedge of a floating sheet is drawn.
 *
 * Its place is a class and its turn a rotation, so only a laid-out page can say
 * whether it points at the trigger from outside the sheet or sits inside it.
 */
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlHoverCard, PlPopover, PlTooltip } from 'plass-ui';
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

const trigger = <button type="button">Open</button>;
const sheets = {
  PlPopover: (side: 'top' | 'bottom' | 'left' | 'right') => (
    <PlPopover side={side} arrow defaultOpen trigger={trigger}>
      <div style={{ width: '80px', height: '40px' }} />
    </PlPopover>
  ),
  PlHoverCard: (side: 'top' | 'bottom' | 'left' | 'right') => (
    <PlHoverCard side={side} arrow defaultOpen trigger={trigger}>
      <div style={{ width: '80px', height: '40px' }} />
    </PlHoverCard>
  ),
  PlTooltip: (side: 'top' | 'bottom' | 'left' | 'right') => (
    <PlTooltip side={side} arrow defaultOpen content="A longer hint">
      {trigger}
    </PlTooltip>
  )
};

describe('the wedge of a floating sheet', () => {
  for (const [name, draw] of Object.entries(sheets)) {
    for (const side of ['top', 'bottom', 'left', 'right'] as const) {
      it(`hangs outside a ${name} on the ${side}, with its base on the border`, async () => {
        await render(<div style={{ padding: '150px' }}>{draw(side)}</div>);

        const wedge = () => document.querySelector('svg[viewBox="0 0 10 5"]');

        await expect.poll(wedge).not.toBeNull();

        const arrow = wedge()!.getBoundingClientRect();
        // Out of the arrow's own part, which says which side it is on as well.
        const box = wedge()!.parentElement!.parentElement!.getBoundingClientRect();
        // How far the wedge's base is inside the sheet, and its tip outside it.
        const [base, tip] = {
          top: [box.bottom - arrow.top, arrow.bottom - box.bottom],
          bottom: [arrow.bottom - box.top, box.top - arrow.top],
          left: [box.right - arrow.left, arrow.right - box.right],
          right: [arrow.right - box.left, box.left - arrow.left]
        }[side];

        // On the border, or half a pixel further in: WebKit puts a wedge of an
        // odd width, whose height is not whole, on a whole pixel.
        expect(base).toBeGreaterThan(0.5);
        expect(base).toBeLessThan(1.6);
        expect(tip).toBeGreaterThan(1.9);
      });
    }
  }
});
