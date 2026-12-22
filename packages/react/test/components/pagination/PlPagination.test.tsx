import { describe, expect, it, vi } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlPagination } from 'plass-ui';

/**
 * Clicks a link and reports whether the component cancelled the navigation.
 *
 * The listener is on `document`, which React's own root handler has already run
 * by the time the event reaches it — so `defaultPrevented` there is the
 * component's answer. It then cancels the press itself, or the test browser
 * would leave the page for `/posts?page=3` and take the runner with it.
 */
function clickAndReadCancellation(link: Element): boolean {
  let cancelled = false;

  const stop = (event: MouseEvent) => {
    cancelled = event.defaultPrevented;
    event.preventDefault();
  };

  document.addEventListener('click', stop);
  link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
  document.removeEventListener('click', stop);

  return cancelled;
}

describe('PlPagination', () => {
  describe('rendering', () => {
    it('renders a named navigation landmark holding a list', async () => {
      const screen = await render(<PlPagination count={5} />);

      await expect
        .element(screen.getByRole('navigation', { name: 'Pagination' }))
        .toBeInTheDocument();
      await expect.element(screen.getByRole('list')).toBeInTheDocument();
    });

    it('renders nothing at all when there is one page or none', async () => {
      const screen = await render(<PlPagination count={1} />);

      expect(screen.getByRole('navigation').query()).toBeNull();
    });

    it('renders every page when they all fit', async () => {
      const screen = await render(<PlPagination count={5} />);

      for (const page of [1, 2, 3, 4, 5]) {
        await expect
          .element(screen.getByRole('button', { name: `Page ${page}` }))
          .toBeInTheDocument();
      }
    });

    it('marks the current page with `aria-current`', async () => {
      const screen = await render(<PlPagination count={5} defaultPage={3} />);

      expect(screen.getByRole('button', { name: 'Page 3' }).element()).toHaveAttribute(
        'aria-current',
        'page'
      );
      expect(screen.getByRole('button', { name: 'Page 2' }).element()).not.toHaveAttribute(
        'aria-current'
      );
    });

    it('draws the current page’s fill on a hidden layer, lit on that page alone', async () => {
      const screen = await render(<PlPagination count={3} defaultPage={2} />);

      for (const page of [1, 2, 3]) {
        const button = screen.getByRole('button', { name: `Page ${page}` }).element();

        // A layer of its own, so the fill can fade as the current page moves.
        expect(button.querySelector('.plass-fill-layer')).toHaveAttribute('aria-hidden', 'true');
        expect(button.textContent).toBe(String(page));

        if (page === 2) {
          expect(button).toHaveClass('[--p-fill-on:1]');
        } else {
          expect(button).not.toHaveClass('[--p-fill-on:1]');
        }
      }
    });

    it('lights every page of a solid row', async () => {
      const screen = await render(<PlPagination count={3} variant="solid" />);

      for (const page of [1, 2, 3]) {
        expect(screen.getByRole('button', { name: `Page ${page}` }).element()).toHaveClass(
          '[--p-fill-on:1]'
        );
      }
    });

    it('keeps the slot count constant as the window slides', async () => {
      // Counted off the DOM rather than by role: an ellipsis is `aria-hidden`,
      // so the number of *listitems* is exactly what changes here.
      const screen = await render(
        <PlPagination className="row-under-test" count={20} defaultPage={1} showArrows={false} />
      );
      const slots = () => document.querySelectorAll('.row-under-test li').length;
      const atStart = slots();

      await screen.rerender(
        <PlPagination className="row-under-test" count={20} page={10} showArrows={false} />
      );

      expect(atStart).toBe(7);
      expect(slots()).toBe(atStart);
    });

    it('fills a one-page gap with the page rather than an ellipsis', async () => {
      // Boundary 1, siblings 1, seven pages: the gap either side is exactly one
      // page wide, so no ellipsis is drawn.
      await render(<PlPagination count={7} defaultPage={4} showArrows={false} />);

      expect(document.body.textContent).not.toContain('…');
    });

    it('keeps caller-supplied class names alongside its own', async () => {
      const screen = await render(<PlPagination count={5} className="my-own-class" />);

      expect(screen.getByRole('navigation').element()).toHaveClass('my-own-class');
    });
  });

  describe('steppers', () => {
    it('shows the two arrows by default and hides the edge jumps', async () => {
      const screen = await render(<PlPagination count={9} defaultPage={5} />);

      await expect
        .element(screen.getByRole('button', { name: 'Previous page' }))
        .toBeInTheDocument();
      await expect.element(screen.getByRole('button', { name: 'Next page' })).toBeInTheDocument();
      expect(screen.getByRole('button', { name: 'First page' }).query()).toBeNull();
    });

    it('shows the edge jumps when asked', async () => {
      const screen = await render(<PlPagination count={9} defaultPage={5} showEdges />);

      await expect.element(screen.getByRole('button', { name: 'First page' })).toBeInTheDocument();
      await expect.element(screen.getByRole('button', { name: 'Last page' })).toBeInTheDocument();
    });

    it('marks the backward steppers unavailable on the first page', async () => {
      const screen = await render(<PlPagination count={9} defaultPage={1} showEdges />);

      // Unavailable, and still a tab stop: `aria-disabled` rather than `disabled`.
      expect(screen.getByRole('button', { name: 'Previous page' }).element()).toHaveAttribute(
        'aria-disabled',
        'true'
      );
      expect(screen.getByRole('button', { name: 'First page' }).element()).toHaveAttribute(
        'aria-disabled',
        'true'
      );
      expect(screen.getByRole('button', { name: 'Next page' }).element()).not.toHaveAttribute(
        'aria-disabled'
      );
    });

    it('marks the forward steppers unavailable on the last page', async () => {
      const screen = await render(<PlPagination count={9} defaultPage={9} showEdges />);

      expect(screen.getByRole('button', { name: 'Next page' }).element()).toHaveAttribute(
        'aria-disabled',
        'true'
      );
      expect(screen.getByRole('button', { name: 'Last page' }).element()).toHaveAttribute(
        'aria-disabled',
        'true'
      );
    });

    it('keeps the focus on a stepper that reaches the end of the row', async () => {
      const onPageChange = vi.fn();
      const screen = await render(
        <PlPagination count={9} defaultPage={8} onPageChange={onPageChange} />
      );

      const next = screen.getByRole('button', { name: 'Next page' }).element() as HTMLElement;

      next.focus();
      next.click();

      await expect.poll(() => next.getAttribute('aria-disabled')).toBe('true');
      expect(onPageChange).toHaveBeenCalledWith(9);
      expect(document.activeElement).toBe(next);
    });
  });

  describe('changing page', () => {
    it('moves the current page when a number is pressed, uncontrolled', async () => {
      const screen = await render(<PlPagination count={5} />);

      await screen.getByRole('button', { name: 'Page 4' }).click();

      expect(screen.getByRole('button', { name: 'Page 4' }).element()).toHaveAttribute(
        'aria-current',
        'page'
      );
    });

    it('reports the new page to `onPageChange`', async () => {
      const onPageChange = vi.fn();
      const screen = await render(<PlPagination count={5} onPageChange={onPageChange} />);

      await screen.getByRole('button', { name: 'Page 3' }).click();

      expect(onPageChange).toHaveBeenCalledWith(3);
    });

    it('steps by one from the arrows', async () => {
      const onPageChange = vi.fn();
      const screen = await render(
        <PlPagination count={9} defaultPage={5} onPageChange={onPageChange} />
      );

      await screen.getByRole('button', { name: 'Next page' }).click();

      expect(onPageChange).toHaveBeenCalledWith(6);
    });

    it('obeys `page` rather than the press when controlled', async () => {
      const screen = await render(<PlPagination count={5} page={2} onPageChange={() => {}} />);

      await screen.getByRole('button', { name: 'Page 4' }).click();

      expect(screen.getByRole('button', { name: 'Page 2' }).element()).toHaveAttribute(
        'aria-current',
        'page'
      );
    });

    it('does not fire when the current page is pressed again', async () => {
      const onPageChange = vi.fn();
      const screen = await render(
        <PlPagination count={5} defaultPage={2} onPageChange={onPageChange} />
      );

      await screen.getByRole('button', { name: 'Page 2' }).click();

      expect(onPageChange).not.toHaveBeenCalled();
    });

    it('disables every control when the row is disabled', async () => {
      const screen = await render(<PlPagination count={5} disabled />);

      for (const button of screen.getByRole('button').elements()) {
        expect(button).toBeDisabled();
      }
    });
  });

  describe('links', () => {
    it('renders the pages as real links when `getPageHref` is given', async () => {
      const screen = await render(
        <PlPagination count={5} getPageHref={(page) => `/posts?page=${page}`} />
      );
      const link = screen.getByRole('link', { name: 'Page 3' }).element();

      expect(link.tagName).toBe('A');
      expect(link).toHaveAttribute('href', '/posts?page=3');
    });

    it('wears the element `renderLink` returns, with the address already built', async () => {
      const RouterLink = (props: React.ComponentPropsWithoutRef<'a'>) => (
        <a data-router="" {...props} />
      );
      const screen = await render(
        <PlPagination
          count={5}
          getPageHref={(page) => `/posts?page=${page}`}
          renderLink={(_page, href) => <RouterLink href={href} />}
        />
      );
      const link = screen.getByRole('link', { name: 'Page 3' }).element();

      expect(link).toHaveAttribute('data-router');
      expect(link).toHaveAttribute('href', '/posts?page=3');
    });

    it('hands `renderLink` the page beside its address', async () => {
      const seen: Array<[number, string]> = [];
      await render(
        <PlPagination
          count={3}
          getPageHref={(page) => `/posts?page=${page}`}
          renderLink={(page, href) => {
            seen.push([page, href]);
            return <a href={href} />;
          }}
        />
      );

      expect(seen).toContainEqual([3, '/posts?page=3']);
    });

    it('keeps `rel` on a `renderLink` stepper', async () => {
      const screen = await render(
        <PlPagination
          count={9}
          defaultPage={5}
          getPageHref={(page) => `/posts?page=${page}`}
          renderLink={(_page, href) => <a data-router="" href={href} />}
        />
      );

      expect(screen.getByRole('link', { name: 'Next page' }).element()).toHaveAttribute(
        'rel',
        'next'
      );
    });

    it('keeps the current page a link, marked as the current one', async () => {
      const screen = await render(
        <PlPagination count={5} defaultPage={2} getPageHref={(page) => `/posts?page=${page}`} />
      );

      const current = screen.getByRole('link', { name: 'Page 2' }).element();

      expect(current).toHaveAttribute('aria-current', 'page');
      expect(current).toHaveAttribute('href', '/posts?page=2');
    });

    it('keeps the focus on the link that was pressed, and on a stepper at the end', async () => {
      const screen = await render(
        <PlPagination
          count={9}
          defaultPage={7}
          onPageChange={() => undefined}
          getPageHref={(page) => `/posts?page=${page}`}
        />
      );

      const page = screen.getByRole('link', { name: 'Page 8' }).element() as HTMLElement;

      page.focus();
      clickAndReadCancellation(page);

      // The pressed page became the current one and is still the same element.
      await expect.poll(() => page.getAttribute('aria-current')).toBe('page');
      expect(document.activeElement).toBe(page);

      const next = screen.getByRole('link', { name: 'Next page' }).element() as HTMLElement;

      next.focus();
      clickAndReadCancellation(next);

      await expect.poll(() => next.getAttribute('aria-disabled')).toBe('true');
      expect(next).not.toHaveAttribute('href');
      expect(document.activeElement).toBe(next);
    });

    it('marks the two arrows with `rel`', async () => {
      const screen = await render(
        <PlPagination count={9} defaultPage={5} getPageHref={(page) => `/posts?page=${page}`} />
      );

      expect(screen.getByRole('link', { name: 'Previous page' }).element()).toHaveAttribute(
        'rel',
        'prev'
      );
      expect(screen.getByRole('link', { name: 'Next page' }).element()).toHaveAttribute(
        'rel',
        'next'
      );
    });

    it('lets the link navigate on its own when no handler is given', async () => {
      const screen = await render(
        <PlPagination count={5} getPageHref={(page) => `/posts?page=${page}`} />
      );

      expect(clickAndReadCancellation(screen.getByRole('link', { name: 'Page 3' }).element())).toBe(
        false
      );
    });

    it('cancels the navigation when a handler wants the press', async () => {
      const onPageChange = vi.fn();
      const screen = await render(
        <PlPagination
          count={5}
          onPageChange={onPageChange}
          getPageHref={(page) => `/posts?page=${page}`}
        />
      );

      expect(clickAndReadCancellation(screen.getByRole('link', { name: 'Page 3' }).element())).toBe(
        true
      );
      expect(onPageChange).toHaveBeenCalledWith(3);
    });
  });

  it('gives what is left over from a division a page of its own', async () => {
    const screen = await render(<PlPagination count={45 / 10} defaultPage={5} />);

    await expect.element(screen.getByRole('button', { name: 'Page 5' })).toBeInTheDocument();
    expect(screen.container.textContent).not.toContain('.');
    await expect.element(screen.getByRole('button', { name: 'Next page' })).toBeDisabled();
  });

  it.each([Number.NaN, Number.POSITIVE_INFINITY])(
    'draws nothing for a count of %s',
    async (count) => {
      const screen = await render(<PlPagination count={count} />);

      expect(screen.container.querySelector('nav')).toBeNull();
    }
  );

  it('goes onto a second line rather than running out of a narrow box', async () => {
    const screen = await render(<PlPagination count={40} defaultPage={20} showEdges />);

    expect(screen.container.querySelector('ul')).toHaveClass('flex-wrap');
  });

  // React 19 refuses such an address itself and writes one of its own in its
  // place, so an `href` of any kind here means the component handed it on.
  it('draws a page as a button that turns it when its address runs code', async () => {
    const renderLink = vi.fn((_page: number, href: string) => <a href={href} />);
    const screen = await render(
      <PlPagination
        count={5}
        getPageHref={(page) => (page === 3 ? 'javascript:void(0)' : `/posts?page=${page}`)}
        renderLink={renderLink}
      />
    );

    await screen.getByRole('button', { name: 'Page 3' }).click();

    await expect
      .element(screen.getByRole('button', { name: 'Page 3' }))
      .toHaveAttribute('aria-current', 'page');
    await expect
      .element(screen.getByRole('link', { name: 'Page 4' }))
      .toHaveAttribute('href', '/posts?page=4');
    expect(renderLink.mock.calls.map(([page]) => page)).not.toContain(3);
  });
});
