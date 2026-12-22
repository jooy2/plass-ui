import { describe, expect, it } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlProgressBox, PlassProvider } from 'plass-ui';

/** The fill layer inside each plate, in order. */
function fillsOf(element: Element): HTMLElement[] {
  return [...element.querySelectorAll('[aria-hidden="true"]')] as HTMLElement[];
}

describe('PlProgressBox', () => {
  describe('rendering', () => {
    it('renders a progressbar', async () => {
      const screen = await render(<PlProgressBox value={40} />);

      await expect.element(screen.getByRole('progressbar')).toBeInTheDocument();
    });

    it('carries the value and the range', async () => {
      const screen = await render(<PlProgressBox value={3} min={0} max={4} />);
      const row = screen.getByRole('progressbar').element();

      expect(row).toHaveAttribute('aria-valuenow', '3');
      expect(row).toHaveAttribute('aria-valuemin', '0');
      expect(row).toHaveAttribute('aria-valuemax', '4');
    });

    it('reports no value at all while indeterminate', async () => {
      const screen = await render(<PlProgressBox label="Working" />);

      expect(screen.getByRole('progressbar').element()).not.toHaveAttribute('aria-valuenow');
    });

    it('reports Infinity as full, the way the plates draw it', async () => {
      const screen = await render(
        <PlProgressBox value={Infinity} max={4} showValue format={{ maximumFractionDigits: 0 }} />
      );
      const row = screen.getByRole('progressbar').element();

      expect(row).toHaveAttribute('aria-valuenow', '4');
      expect(row).toHaveAttribute('data-complete');
      await expect.element(screen.getByText('4', { exact: true })).toBeInTheDocument();
    });

    it('writes the value in the locale of the provider', async () => {
      const percent = new Intl.NumberFormat('de-DE', { style: 'percent' }).format(0.75);
      const screen = await render(
        <PlassProvider locale="de-DE">
          <PlProgressBox value={3} min={0} max={4} showValue />
        </PlassProvider>
      );
      const bar = screen.getByRole('progressbar');

      expect(percent).not.toBe('75%');
      await expect.element(bar).toHaveAttribute('aria-valuetext', percent);
      expect(bar.element().textContent).toContain(percent);
    });

    it('renders the label and the value', async () => {
      const screen = await render(<PlProgressBox value={50} label="Deploying" showValue />);

      await expect.element(screen.getByText('Deploying')).toBeInTheDocument();
      await expect.element(screen.getByText('50%')).toBeInTheDocument();
    });

    it('keeps caller-supplied class names alongside its own', async () => {
      const screen = await render(<PlProgressBox value={40} className="my-own-class" />);

      expect(screen.getByRole('progressbar').element()).toHaveClass('my-own-class');
    });

    it('reflects a changed value on re-render', async () => {
      const screen = await render(<PlProgressBox value={40} showValue />);

      await expect.element(screen.getByText('40%')).toBeInTheDocument();

      await screen.rerender(<PlProgressBox value={90} showValue />);

      await expect.element(screen.getByText('90%')).toBeInTheDocument();
    });
  });

  describe('naming', () => {
    it('is named by its label', async () => {
      const screen = await render(<PlProgressBox value={40} label="Deploying" />);

      await expect
        .element(screen.getByRole('progressbar', { name: 'Deploying', exact: true }))
        .toBeInTheDocument();
    });

    it("is named by an `aria-label` in a visible label's place", async () => {
      const screen = await render(
        <PlProgressBox value={40} label="Deploying" aria-label="Deploying to production" />
      );

      await expect
        .element(screen.getByRole('progressbar', { name: 'Deploying to production', exact: true }))
        .toBeInTheDocument();
    });

    it("points at the caller's element with an `aria-labelledby`, over a label and an `aria-label`", async () => {
      const screen = await render(
        <>
          <span id="box-heading">Release 4.2</span>
          <PlProgressBox
            value={40}
            label="Deploying"
            aria-label="Deploying to production"
            aria-labelledby="box-heading"
          />
        </>
      );

      const bar = screen.getByRole('progressbar', { name: 'Release 4.2', exact: true });

      await expect.element(bar).toHaveAttribute('aria-labelledby', 'box-heading');
    });
  });

  describe('the plates', () => {
    it('draws four of them by default', async () => {
      const screen = await render(<PlProgressBox value={40} />);

      expect(fillsOf(screen.getByRole('progressbar').element())).toHaveLength(4);
    });

    it('draws as many as it was asked for', async () => {
      const screen = await render(<PlProgressBox value={40} count={7} />);

      expect(fillsOf(screen.getByRole('progressbar').element())).toHaveLength(7);
    });

    it('never draws none', async () => {
      const screen = await render(<PlProgressBox value={40} count={0} />);

      expect(fillsOf(screen.getByRole('progressbar').element())).toHaveLength(1);
    });

    it('rounds a fractional count down to a whole one', async () => {
      const screen = await render(<PlProgressBox value={40} count={3.7} />);

      expect(fillsOf(screen.getByRole('progressbar').element())).toHaveLength(3);
    });

    it('fills in order, the leading one partially', async () => {
      // 30% of four plates is the first one full and the second three tenths of
      // the way across — which is the whole reason a plate is a track of its own.
      const screen = await render(<PlProgressBox value={30} count={4} />);
      const fills = fillsOf(screen.getByRole('progressbar').element());

      expect(fills[0].style.width).toBe('100%');
      expect(fills[1].style.width).toBe('20%');
      expect(fills[2].style.width).toBe('0%');
      expect(fills[3].style.width).toBe('0%');
    });

    it('fills every plate when it is done', async () => {
      const screen = await render(<PlProgressBox value={100} count={3} />);

      for (const fill of fillsOf(screen.getByRole('progressbar').element())) {
        expect(fill.style.width).toBe('100%');
      }
    });

    it('cycles while indeterminate, each plate held back by its own index', async () => {
      const screen = await render(<PlProgressBox label="Working" count={3} />);
      const fills = fillsOf(screen.getByRole('progressbar').element());

      for (const [index, fill] of fills.entries()) {
        expect(fill).toHaveClass('plass-plate-wave');
        expect(fill.style.getPropertyValue('--p-i')).toBe(String(index));
      }
    });

    it('stops cycling once it has a value', async () => {
      const screen = await render(<PlProgressBox label="Working" />);

      expect(fillsOf(screen.getByRole('progressbar').element())[0]).toHaveClass('plass-plate-wave');

      await screen.rerender(<PlProgressBox label="Working" value={40} />);

      expect(fillsOf(screen.getByRole('progressbar').element())[0]).not.toHaveClass(
        'plass-plate-wave'
      );
    });
  });

  it.each([Number.NaN, Number.POSITIVE_INFINITY])(
    'draws one plate for a count of %s',
    async (count) => {
      const screen = await render(<PlProgressBox label="Working" count={count} />);

      expect(fillsOf(screen.getByRole('progressbar').element())).toHaveLength(1);
    }
  );
});
