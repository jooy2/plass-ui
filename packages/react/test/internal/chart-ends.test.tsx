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
import { PlBarChart, PlPieChart } from 'plass-ui';

/** The chart's picture, once it has been measured and drawn. */
async function picture(container: Element): Promise<SVGSVGElement> {
  await expect
    .poll(() => container.querySelector('[role="img"] svg :is(path, rect)'))
    .not.toBeNull();

  return container.querySelector('[role="img"] svg') as SVGSVGElement;
}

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
