/**
 * What a chart draws where an axis stops.
 *
 * A caller can pin either end of an axis, and a reference line can lie past the
 * data, so what is drawn and what the axis holds are two separate questions.
 * These read the answer off the picture: nothing runs out of the plot over the
 * labels, and a line the caller asked for is on it.
 */
import { describe, expect, it } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlBarChart, PlLineChart, PlPieChart } from 'plass-ui';

const MONTHS = ['Jan', 'Feb', 'Mar'];

/** The chart's picture, once it has been measured and drawn. */
async function picture(container: Element): Promise<SVGSVGElement> {
  await expect
    .poll(() => container.querySelector('[role="img"] svg :is(path, rect)'))
    .not.toBeNull();

  return container.querySelector('[role="img"] svg') as SVGSVGElement;
}

/** The words of the picture's labels. */
function texts(svg: SVGSVGElement): string[] {
  return [...svg.querySelectorAll('text')].map((text) => text.textContent ?? '');
}

/** The y of every gridline, top one first. */
function grid(svg: SVGSVGElement): number[] {
  return [...svg.querySelectorAll('line:not([stroke-dasharray])')]
    .filter((line) => line.getAttribute('y1') === line.getAttribute('y2'))
    .map((line) => Number(line.getAttribute('y1')))
    .sort((a, b) => a - b);
}

describe('an axis pinned the wrong way round', () => {
  it('is drawn the right way round, with its ticks', async () => {
    const screen = await render(
      <PlLineChart
        categories={MONTHS}
        series={[{ name: 'Web', data: [10, 20, 30] }]}
        yAxis={{ min: 100, max: 0 }}
      />
    );

    expect(texts(await picture(screen.container))).toEqual(expect.arrayContaining(['0', '100']));
  });
});

describe('a chart stacked to full', () => {
  it('draws nothing below the axis for a negative value and keeps the number', async () => {
    const screen = await render(
      <PlBarChart
        categories={['Q1']}
        stacked="full"
        series={[
          { name: 'New', data: [30] },
          { name: 'Lost', data: [-20] }
        ]}
        yAxis={{ label: 'Share' }}
      />
    );
    const svg = await picture(screen.container);
    const rules = grid(svg);
    const bars = [...svg.querySelectorAll<SVGPathElement>('path')];

    expect(bars).toHaveLength(1);
    expect(bars[0].getBBox().height).toBeCloseTo(rules[rules.length - 1] - rules[0], 0);

    const table = screen.getByRole('table').element();

    expect(table.textContent).toContain('-20');
    // The axis measures shares there and the table does not.
    expect(table.textContent).not.toContain('Share');
  });
});

describe('a category that is no date', () => {
  it('is written as nothing and does not take the chart down', async () => {
    const screen = await render(
      <PlBarChart
        locale="en-US"
        categories={[new Date(2026, 0, 5), new Date('soon')]}
        series={[{ name: 'Web', data: [10, 20] }]}
      />
    );

    await picture(screen.container);

    const rows = [...screen.container.querySelectorAll('tbody th')].map((th) => th.textContent);

    expect(rows).toEqual(['Jan 5', '']);
  });
});

describe('a pie of one slice', () => {
  it('is a whole circle with no gap in it', async () => {
    const screen = await render(
      <PlPieChart data={[10]} categories={['All']} label="Share" padAngle={8} />
    );
    const svg = await picture(screen.container);
    const path = svg.querySelector('path') as SVGPathElement;

    // A whole turn is two half circles, where one arc of a turn is a slit short.
    expect(path.getAttribute('d')?.match(/A/g)).toHaveLength(2);
  });
});
