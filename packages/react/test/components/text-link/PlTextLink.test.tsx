import { describe, expect, it, vi } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlTextLink } from 'plass-ui';
import { RouterLink } from '../../support/router';

describe('PlTextLink', () => {
  describe('rendering', () => {
    it('renders an anchor with the href on it', async () => {
      const screen = await render(<PlTextLink href="/pricing">Pricing</PlTextLink>);
      const link = screen.getByRole('link', { name: 'Pricing' }).element();

      expect(link.tagName).toBe('A');
      expect(link).toHaveAttribute('href', '/pricing');
    });

    it('reflects a changed label on re-render', async () => {
      const screen = await render(<PlTextLink href="/a">Before</PlTextLink>);

      await screen.rerender(<PlTextLink href="/a">After</PlTextLink>);

      await expect.element(screen.getByRole('link', { name: 'After' })).toBeInTheDocument();
    });

    it('lets the element `render` returns keep its own address', async () => {
      // A router's `Link` resolves an address rather than forwarding one — a
      // locale prefix, a base path — and hands the anchor the result. Merging
      // this component's `href` over it would put the raw string back, which is
      // every localised link in an app quietly losing its prefix.
      const Resolved = (props: React.ComponentPropsWithoutRef<'a'>) => (
        <a data-router="" {...props} href="/ko/pricing" />
      );
      const screen = await render(
        <PlTextLink href="/pricing" render={<Resolved href="/pricing" />}>
          Pricing
        </PlTextLink>
      );
      const link = screen.getByRole('link').element();

      expect(link).toHaveAttribute('data-router');
      expect(link).toHaveAttribute('href', '/ko/pricing');
    });

    it("hands a router the element's own `href` over the link's", async () => {
      const onNavigate = vi.fn();
      const screen = await render(
        <PlTextLink
          href="/pricing"
          render={<RouterLink href="/ko/pricing" onNavigate={onNavigate} />}
        >
          Pricing
        </PlTextLink>
      );
      const link = screen.getByRole('link');

      expect(link.element()).toHaveAttribute('data-router');
      expect(link.element()).toHaveAttribute('href', '/ko/pricing');

      await link.click();

      expect(onNavigate).toHaveBeenCalledExactlyOnceWith('/ko/pricing');
    });

    it('gives its own address to an element that has none', async () => {
      const screen = await render(
        <PlTextLink href="/pricing" render={<a data-plain="" />}>
          Pricing
        </PlTextLink>
      );
      const link = screen.getByRole('link').element();

      expect(link).toHaveAttribute('data-plain');
      expect(link).toHaveAttribute('href', '/pricing');
    });

    it('keeps caller-supplied class names alongside its own', async () => {
      const screen = await render(
        <PlTextLink href="/a" className="my-own-class">
          Pricing
        </PlTextLink>
      );

      expect(screen.getByRole('link').element()).toHaveClass('my-own-class', 'plass-link');
    });

    it('forwards unknown props to the anchor', async () => {
      const screen = await render(
        <PlTextLink href="/a" download="report.pdf">
          Report
        </PlTextLink>
      );

      expect(screen.getByRole('link').element()).toHaveAttribute('download', 'report.pdf');
    });

    it('renders as another element when `render` says so', async () => {
      const screen = await render(
        <PlTextLink href="/pricing" render={<span role="link" />}>
          Pricing
        </PlTextLink>
      );

      expect(screen.getByRole('link', { name: 'Pricing' }).element().tagName).toBe('SPAN');
    });
  });

  describe('new tabs', () => {
    it('opens in a new tab and protects the opener', async () => {
      const screen = await render(
        <PlTextLink href="https://example.com" newTab>
          Docs
        </PlTextLink>
      );
      const link = screen.getByRole('link').element();

      expect(link).toHaveAttribute('target', '_blank');
      expect(link.getAttribute('rel')?.split(' ')).toEqual(
        expect.arrayContaining(['noopener', 'noreferrer'])
      );
    });

    it("keeps a caller's own `rel` and adds the protection to it", async () => {
      const screen = await render(
        <PlTextLink href="https://example.com" newTab rel="nofollow">
          Sponsor
        </PlTextLink>
      );
      const rel = screen.getByRole('link').element().getAttribute('rel')?.split(' ');

      expect(rel).toEqual(expect.arrayContaining(['nofollow', 'noopener', 'noreferrer']));
    });

    it('protects and announces a link the caller sent to a new tab with `target`', async () => {
      const screen = await render(
        <PlTextLink href="https://example.com" target="_blank" rel="nofollow">
          Docs
        </PlTextLink>
      );
      const link = screen.getByRole('link', { name: 'Docs (opens in a new tab)' });

      await expect.element(link).toHaveAttribute('target', '_blank');
      expect(link.element().getAttribute('rel')?.split(' ')).toEqual(
        expect.arrayContaining(['nofollow', 'noopener', 'noreferrer'])
      );
    });

    it('sets no `rel` at all on a same-tab link', async () => {
      const screen = await render(<PlTextLink href="/pricing">Pricing</PlTextLink>);

      expect(screen.getByRole('link').element()).not.toHaveAttribute('rel');
    });

    it('says "new tab" to a screen reader as well as drawing the arrow', async () => {
      const screen = await render(
        <PlTextLink href="https://example.com" newTab>
          Docs
        </PlTextLink>
      );

      await expect
        .element(screen.getByRole('link', { name: 'Docs (opens in a new tab)' }))
        .toBeInTheDocument();
    });

    it('takes a different wording for that line', async () => {
      const screen = await render(
        <PlTextLink href="https://example.com" newTab newTabLabel="(새 탭에서 열림)">
          Docs
        </PlTextLink>
      );

      await expect
        .element(screen.getByRole('link', { name: 'Docs (새 탭에서 열림)' }))
        .toBeInTheDocument();
    });
  });

  describe('the mark after the label', () => {
    it('draws the external arrow on a new-tab link', async () => {
      await render(
        <PlTextLink className="link-under-test" href="https://example.com" newTab>
          Docs
        </PlTextLink>
      );

      expect(document.querySelector('.link-under-test svg')).not.toBeNull();
    });

    it('draws nothing on an ordinary link', async () => {
      await render(
        <PlTextLink className="link-under-test" href="/pricing">
          Pricing
        </PlTextLink>
      );

      expect(document.querySelector('.link-under-test svg')).toBeNull();
    });

    it('can be turned off on a new-tab link', async () => {
      await render(
        <PlTextLink className="link-under-test" href="https://example.com" newTab icon={false}>
          Docs
        </PlTextLink>
      );

      expect(document.querySelector('.link-under-test svg')).toBeNull();
    });

    it('takes a node of its own', async () => {
      const screen = await render(
        <PlTextLink href="/pricing" icon={<span>↗</span>}>
          Pricing
        </PlTextLink>
      );

      await expect.element(screen.getByText('↗')).toBeInTheDocument();
    });
  });

  describe('startIcon', () => {
    it('draws nothing unless something is put there', async () => {
      await render(
        <PlTextLink className="link-under-test" href="/pricing">
          Pricing
        </PlTextLink>
      );

      expect(document.querySelector('.link-under-test svg')).toBeNull();
    });

    it('puts the mark in front of the label', async () => {
      await render(
        <PlTextLink className="link-under-test" href="/pricing" startIcon={<span>★</span>}>
          Pricing
        </PlTextLink>
      );

      const link = document.querySelector('.link-under-test') as HTMLElement;

      expect(link.textContent).toBe('★Pricing');
    });

    it('sits on the same link as the destination mark', async () => {
      const screen = await render(
        <PlTextLink
          className="link-under-test"
          href="https://example.com"
          newTab
          startIcon={<span>★</span>}
        >
          Docs
        </PlTextLink>
      );

      const link = document.querySelector('.link-under-test') as HTMLElement;

      await expect.element(screen.getByText('★')).toBeInTheDocument();
      // The leading mark, the label, then the arrow the new tab put there.
      expect(link.querySelector('svg')).toBeInTheDocument();
      expect(link.textContent?.startsWith('★Docs')).toBe(true);
    });
  });

  describe('underline', () => {
    it('draws the line by default', async () => {
      const screen = await render(<PlTextLink href="/a">Pricing</PlTextLink>);

      expect(screen.getByRole('link').element()).toHaveClass('[&.plass-link]:underline');
    });

    it('holds it back until hover when asked', async () => {
      const screen = await render(
        <PlTextLink href="/a" underline="hover">
          Pricing
        </PlTextLink>
      );

      expect(screen.getByRole('link').element()).toHaveClass(
        '[&.plass-link]:hover:underline',
        '[&.plass-link]:no-underline'
      );
    });
  });

  // React 19 refuses such an address itself and writes one of its own in its
  // place, so an `href` of any kind here means the component handed it on.
  describe('an address that runs code', () => {
    it('is not written, and the link promises no new tab', async () => {
      const screen = await render(
        <PlTextLink href="javascript:alert(1)" newTab target="_blank">
          Docs
        </PlTextLink>
      );
      const link = screen.getByText('Docs').element() as HTMLElement;

      expect(link.tagName).toBe('A');
      expect(link).not.toHaveAttribute('href');
      expect(link).not.toHaveAttribute('target');
      // Not somewhere the keyboard stops, as an `<a>` with no address is not.
      link.focus();
      expect(link).not.toHaveFocus();
      expect(link.textContent).toBe('Docs');
      expect(link.querySelector('svg')).toBeNull();
    });

    it('takes the element that carries it away as well', async () => {
      const screen = await render(
        <PlTextLink href="javascript:alert(1)" render={<RouterLink href="javascript:alert(1)" />}>
          Docs
        </PlTextLink>
      );
      const link = screen.getByText('Docs').element();

      expect(link).not.toHaveAttribute('data-router');
      expect(link).not.toHaveAttribute('href');
    });

    it('leaves an element with an address of its own alone', async () => {
      const screen = await render(
        <PlTextLink href="javascript:void(0)" render={<RouterLink href="/en/docs" />}>
          Docs
        </PlTextLink>
      );
      const link = screen.getByRole('link', { name: 'Docs' }).element();

      expect(link).toHaveAttribute('data-router');
      expect(link).toHaveAttribute('href', '/en/docs');
    });

    it('is not mistaken for the scheme of another app', async () => {
      const screen = await render(<PlTextLink href="tel:+15550100">Call</PlTextLink>);

      expect(screen.getByRole('link', { name: 'Call' }).element()).toHaveAttribute(
        'href',
        'tel:+15550100'
      );
    });
  });
});
