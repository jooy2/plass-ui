/**
 * How wide a `multiple` PlSelect's trigger is, which only the stylesheet can
 * answer.
 *
 * The chosen labels, joined, can be longer than any one of them. An ellipsis
 * clips what is drawn and nothing else, so the words would still count in the
 * trigger's own width and the field would grow with every value chosen. Without
 * the stylesheet every element here is as wide as its text and none of this can
 * be seen, so `src/standalone.css` is loaded the way `sizer.test.tsx` loads it.
 */
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlSelect, type PlSelectOption, type PlSelectValue } from 'plass-ui';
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

const cities: PlSelectOption[] = [
  { value: 'seoul', label: 'Seoul' },
  { value: 'lisbon', label: 'Lisbon' },
  { value: 'quito', label: 'Quito' },
  { value: 'reykjavik', label: 'Reykjavík' },
  { value: 'montevideo', label: 'Montevideo' },
  { value: 'wellington', label: 'Wellington' }
];

const every = cities.map((city) => city.value);

/** A select in a box far wider than it, so nothing but itself decides its width. */
function Wide({ value, fullWidth = false }: { value: PlSelectValue[]; fullWidth?: boolean }) {
  return (
    <div style={{ width: fullWidth ? 360 : 1200 }}>
      <PlSelect
        multiple
        fullWidth={fullWidth}
        items={cities}
        placeholder="Pick cities"
        value={value}
        onValueChange={() => {}}
      />
    </div>
  );
}

/** The trigger, and the element its value is written in. */
function parts(container: HTMLElement) {
  const trigger = container.querySelector<HTMLElement>('[role="combobox"]');
  // The value is the first thing in the column beside the chevron, above the
  // width samples when there are any.
  const value = trigger?.querySelector<HTMLElement>(':scope > .flex-col')?.firstElementChild;

  if (!trigger || !(value instanceof HTMLElement)) {
    throw new Error('The trigger or its value was not drawn.');
  }

  return { trigger, value };
}

describe('PlSelect multiple', () => {
  it('is as wide with one value chosen as with every value chosen', async () => {
    const screen = await render(<Wide value={['seoul']} />);
    const one = parts(screen.container).trigger.getBoundingClientRect().width;

    await screen.rerender(<Wide value={every} />);

    const { trigger, value } = parts(screen.container);

    expect(trigger.textContent).toBe('Seoul, Lisbon, Quito, Reykjavík, Montevideo, Wellington');
    expect(value.scrollWidth).toBeGreaterThan(value.clientWidth);
    expect(trigger.getBoundingClientRect().width).toBe(one);
  });

  it('is as wide with nothing chosen as with every value chosen', async () => {
    const screen = await render(<Wide value={[]} />);
    const none = parts(screen.container).trigger.getBoundingClientRect().width;

    await screen.rerender(<Wide value={every} />);

    expect(parts(screen.container).trigger.getBoundingClientRect().width).toBe(none);
  });

  it('cuts the words it has no room for with an ellipsis', async () => {
    const screen = await render(<Wide value={every} />);
    const { value } = parts(screen.container);
    const style = getComputedStyle(value);

    expect(style.textOverflow).toBe('ellipsis');
    expect(style.overflow).toBe('hidden');
    expect(style.whiteSpace).toBe('nowrap');
    expect(value.scrollWidth).toBeGreaterThan(value.clientWidth);
  });

  it('fills a full-width trigger with its value', async () => {
    const screen = await render(<Wide fullWidth value={['seoul']} />);
    const { trigger, value } = parts(screen.container);
    const column = value.parentElement as HTMLElement;

    expect(trigger.getBoundingClientRect().width).toBe(360);
    expect(value.getBoundingClientRect().width).toBe(column.getBoundingClientRect().width);
    // Most of the trigger, less its padding and the chevron.
    expect(value.getBoundingClientRect().width).toBeGreaterThan(360 * 0.75);
  });
});
