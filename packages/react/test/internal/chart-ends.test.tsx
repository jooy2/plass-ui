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
import {
  PlAreaChart,
  PlBarChart,
  PlLineChart,
  PlPieChart,
  PlScatterChart,
  PlTimelineChart
} from 'plass-ui';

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

/** The reference lines, which are the only dashed rules a chart draws. */
function references(svg: SVGSVGElement): SVGLineElement[] {
  return [...svg.querySelectorAll<SVGLineElement>('line[stroke-dasharray]')];
}

/** The y of every gridline, top one first. */
function grid(svg: SVGSVGElement): number[] {
  return [...svg.querySelectorAll('line:not([stroke-dasharray])')]
    .filter((line) => line.getAttribute('y1') === line.getAttribute('y2'))
    .map((line) => Number(line.getAttribute('y1')))
    .sort((a, b) => a - b);
}

function description(container: Element): string {
  const id = container.querySelector('[role="img"]')?.getAttribute('aria-describedby') ?? '';

  return document.getElementById(id)?.textContent ?? '';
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

describe('a reference line past the data', () => {
  it('stretches the axis until the line is on the plot', async () => {
    const screen = await render(
      <PlLineChart
        categories={MONTHS}
        series={[{ name: 'Web', data: [10, 20, 30] }]}
        reference={{ value: 90, label: 'Target' }}
      />
    );
    const svg = await picture(screen.container);
    const rules = grid(svg);
    const [line] = references(svg);

    expect(Number(line.getAttribute('y1'))).toBeGreaterThanOrEqual(rules[0]);
    expect(Number(line.getAttribute('y1'))).toBeLessThan(rules[rules.length - 1]);
    expect(texts(svg)).toContain('100');
    expect(description(screen.container)).toContain('Target 90');
  });

  it('is left out where the caller pinned the axis short of it', async () => {
    const screen = await render(
      <PlLineChart
        categories={MONTHS}
        series={[{ name: 'Web', data: [10, 20, 30] }]}
        yAxis={{ max: 40 }}
        reference={[
          { value: 90, label: 'Target' },
          { value: 25, label: 'Average' }
        ]}
      />
    );
    const svg = await picture(screen.container);

    expect(references(svg)).toHaveLength(1);
    expect(texts(svg)).not.toContain('Target');
    expect(description(screen.container)).not.toContain('Target');
    expect(description(screen.container)).toContain('Average 25');
  });

  it('stretches a timeline as well', async () => {
    const screen = await render(
      <PlTimelineChart
        locale="en-US"
        series={[
          {
            name: 'Design',
            data: [{ start: new Date(2026, 0, 5), end: new Date(2026, 1, 10) }]
          }
        ]}
        reference={{ value: new Date(2026, 5, 1).getTime(), label: 'Launch' }}
      />
    );
    const svg = await picture(screen.container);
    const [line] = references(svg);

    expect(Number(line.getAttribute('x1'))).toBeLessThanOrEqual(svg.clientWidth);
    expect(description(screen.container)).toContain('Launch');
  });
});

describe('a mark past a pinned end', () => {
  it('is cut at the edge of the plot on a line chart', async () => {
    const series = [{ name: 'Web', data: [10, 500, 30] }];
    const screen = await render(
      <PlLineChart categories={MONTHS} series={series} yAxis={{ max: 40 }} />
    );
    const svg = await picture(screen.container);
    const box = svg.querySelector('clipPath rect') as SVGRectElement;

    expect(box).not.toBeNull();
    // A marker's radius above the top tick, and never over what is above that.
    expect(Number(box.getAttribute('y'))).toBeGreaterThan(grid(svg)[0] - 12);

    const id = svg.querySelector('clipPath')?.id;

    expect(svg.querySelector(`g[clip-path="url(#${id})"] path`)).not.toBeNull();

    await screen.rerender(<PlLineChart categories={MONTHS} series={series} />);

    // Nothing is past an axis that was measured off the data.
    expect(svg.querySelector('clipPath')).toBeNull();
  });

  it('ends a bar on the axis', async () => {
    const screen = await render(
      <PlBarChart
        categories={MONTHS}
        series={[{ name: 'Web', data: [60, 500, 70] }]}
        yAxis={{ min: 50, max: 100 }}
      />
    );
    const svg = await picture(screen.container);
    const rules = grid(svg);

    for (const bar of svg.querySelectorAll<SVGPathElement>('path')) {
      const box = bar.getBBox();

      expect(box.y).toBeGreaterThanOrEqual(rules[0] - 0.5);
      expect(box.y + box.height).toBeLessThanOrEqual(rules[rules.length - 1] + 0.5);
    }
  });

  it('is not a mark at all on a scatter', async () => {
    const screen = await render(
      <PlScatterChart
        series={[
          {
            name: 'Spend',
            data: [
              { x: 1, y: 5 },
              { x: 2, y: 90 },
              { x: 9, y: 6 }
            ]
          }
        ]}
        xAxis={{ max: 4 }}
        yAxis={{ max: 10 }}
      />
    );

    const svg = await picture(screen.container);

    expect(svg.querySelectorAll('path, circle')).toHaveLength(1);
    // The numbers are still in the table.
    expect(screen.getByRole('table').element().textContent).toContain('90');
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

describe('the name of the value axis', () => {
  it('is written into the headings of the value columns and into the summary', async () => {
    const screen = await render(
      <PlAreaChart
        categories={MONTHS}
        series={[
          { name: 'Revenue', data: [10, 20, 30] },
          { name: 'Cost', data: [5, 6, 7] }
        ]}
        yAxis={{ label: 'USD' }}
      />
    );

    await picture(screen.container);

    const headings = [...screen.container.querySelectorAll('thead th')].map((th) => th.textContent);

    expect(headings).toEqual(['', 'Revenue (USD)', 'Cost (USD)']);
    expect(description(screen.container)).toBe('Revenue (USD) 30, Cost (USD) 7');
  });

  it('stands alone for one series with no name, and is not said twice', async () => {
    const screen = await render(
      <>
        <PlLineChart
          categories={MONTHS}
          series={[{ data: [10, 20, 30] }]}
          yAxis={{ label: 'USD' }}
        />
        <PlLineChart
          categories={MONTHS}
          series={[{ name: 'USD', data: [10, 20, 30] }]}
          yAxis={{ label: 'USD' }}
        />
      </>
    );

    await picture(screen.container);

    const headings = [...screen.container.querySelectorAll('thead th')].map((th) => th.textContent);

    expect(headings).toEqual(['', 'USD', '', 'USD']);
  });
});

describe('small numbers on the axis', () => {
  it('are told apart by their labels', async () => {
    const screen = await render(
      <PlLineChart
        locale="en-US"
        categories={MONTHS}
        series={[{ name: 'Rate', data: [0.001, 0.002, 0.004] }]}
      />
    );
    const words = texts(await picture(screen.container)).filter((word) => /^[0-9.]+$/.test(word));

    expect(words.length).toBeGreaterThan(2);
    expect(new Set(words).size).toBe(words.length);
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
