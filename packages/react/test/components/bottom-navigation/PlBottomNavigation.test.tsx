import * as React from 'react';
import { describe, expect, it, vi } from 'vitest';
import { userEvent } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { PlBottomNavigation, PlBottomNavigationItem } from 'plass-ui';
import { RouterLink } from '../../support/router';

const glyph = <svg viewBox="0 0 24 24" data-testid="glyph" />;

describe('PlBottomNavigation', () => {
  describe('the bar', () => {
    it('is a nav rather than a tab list', async () => {
      const screen = await render(
        <PlBottomNavigation label="Main">
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      await expect.element(screen.getByRole('navigation', { name: 'Main' })).toBeInTheDocument();
      expect(screen.getByRole('tablist').query()).toBeNull();
    });

    it('is held against the bottom of the window by default', async () => {
      await render(<PlBottomNavigation className="bar-under-test" />);

      expect(document.querySelector('.bar-under-test')).toHaveClass('fixed');
    });

    it('sits in the flow when it is told to', async () => {
      await render(<PlBottomNavigation className="bar-under-test" position="static" />);

      const element = document.querySelector('.bar-under-test');

      expect(element).not.toHaveClass('fixed');
      // In the flow it is an ordinary sheet, so it takes corners.
      expect(element).toHaveClass('rounded-(--plass-radius-md)');
    });

    it('draws a hairline against the content it is over', async () => {
      await render(<PlBottomNavigation className="bar-under-test" />);

      expect(document.querySelector('.bar-under-test')).toHaveClass('border-t');
    });

    it('gives the hairline up when it is asked to', async () => {
      await render(<PlBottomNavigation className="bar-under-test" divider={false} />);

      expect(document.querySelector('.bar-under-test')).not.toHaveClass('border-t');
    });

    it('keeps clear of the home indicator', async () => {
      await render(<PlBottomNavigation className="bar-under-test" />);

      expect(document.querySelector('.bar-under-test')).toHaveClass(
        'pb-[env(safe-area-inset-bottom)]'
      );
    });
  });

  describe('the room it takes', () => {
    const published = () =>
      document.documentElement.style.getPropertyValue('--plass-bottom-navigation-height');

    it('publishes its height on the root while it is fixed', async () => {
      await render(
        <PlBottomNavigation className="bar-under-test">
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const bar = document.querySelector<HTMLElement>('.bar-under-test')!;

      // The end of the page is under a fixed bar, and only the page can make
      // room for it — so the bar says how much, measured rather than guessed.
      expect(bar.getBoundingClientRect().height).toBeGreaterThan(0);
      expect(published()).toBe(`${bar.getBoundingClientRect().height}px`);
    });

    it('takes it away again when it goes', async () => {
      const screen = await render(<PlBottomNavigation />);

      expect(published()).not.toBe('');

      await screen.unmount();

      expect(published()).toBe('');
    });

    it('publishes nothing while it is in the flow', async () => {
      await render(<PlBottomNavigation position="static" />);

      expect(published()).toBe('');
    });
  });

  describe('choosing', () => {
    it('reports the destination that was pressed', async () => {
      const change = vi.fn();
      const screen = await render(
        <PlBottomNavigation onValueChange={change}>
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
          <PlBottomNavigationItem value="search">Search</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      await screen.getByRole('button', { name: 'Search' }).click();

      expect(change).toHaveBeenCalledWith('search');
    });

    it('moves on its own when nobody is holding the value', async () => {
      const screen = await render(
        <PlBottomNavigation defaultValue="home">
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
          <PlBottomNavigationItem value="search">Search</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      await screen.getByRole('button', { name: 'Search' }).click();

      expect(screen.getByRole('button', { name: 'Search' }).element()).toHaveAttribute(
        'aria-current',
        'page'
      );
    });

    it('stays where it was told to when somebody is', async () => {
      const screen = await render(
        <PlBottomNavigation value="home">
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
          <PlBottomNavigationItem value="search">Search</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      await screen.getByRole('button', { name: 'Search' }).click();

      expect(screen.getByRole('button', { name: 'Home' }).element()).toHaveAttribute(
        'aria-current',
        'page'
      );
    });

    it('says which destination the reader is on, and never says pressed', async () => {
      const screen = await render(
        <PlBottomNavigation value="home">
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const element = screen.getByRole('button', { name: 'Home' }).element();

      expect(element).toHaveAttribute('aria-current', 'page');
      expect(element).not.toHaveAttribute('aria-pressed');
    });
  });

  describe('an item', () => {
    it('is a button with nothing to navigate to', async () => {
      const screen = await render(
        <PlBottomNavigation>
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      expect(screen.getByRole('button', { name: 'Home' }).element().tagName).toBe('BUTTON');
    });

    it('is a real link when it has somewhere to go', async () => {
      const screen = await render(
        <PlBottomNavigation>
          <PlBottomNavigationItem value="home" href="/home">
            Home
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const element = screen.getByRole('link', { name: 'Home' }).element();

      expect(element.tagName).toBe('A');
      expect(element).toHaveAttribute('href', '/home');
    });

    it('draws the glyph it was given', async () => {
      const screen = await render(
        <PlBottomNavigation>
          <PlBottomNavigationItem value="home" icon={glyph}>
            Home
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      expect(screen.getByTestId('glyph').element()).toBeInTheDocument();
    });

    it('does not answer while it is unavailable', async () => {
      const change = vi.fn();
      const screen = await render(
        <PlBottomNavigation onValueChange={change}>
          <PlBottomNavigationItem value="home" disabled>
            Home
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      expect(screen.getByRole('button', { name: 'Home' }).element()).toBeDisabled();
      expect(change).not.toHaveBeenCalled();
    });

    it('goes unavailable with the whole bar', async () => {
      const screen = await render(
        <PlBottomNavigation disabled>
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      expect(screen.getByRole('button', { name: 'Home' }).element()).toBeDisabled();
    });

    it("draws its link on the element `render` gives it, with the item's own marks", async () => {
      const ref = React.createRef<HTMLElement>();
      const screen = await render(
        <PlBottomNavigation value="home">
          <PlBottomNavigationItem ref={ref} value="home" render={<RouterLink href="/home" />}>
            Home
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const link = screen.getByRole('link', { name: 'Home' }).element();

      expect(link).toHaveAttribute('data-router');
      expect(link).toHaveAttribute('href', '/home');
      expect(link).toHaveAttribute('aria-current', 'page');
      expect(link).toHaveClass('text-(--p-accent)');
      expect(ref.current).toBe(link);
    });

    it("reports a router's link as the destination when it is followed from the keyboard", async () => {
      const change = vi.fn();
      const onNavigate = vi.fn();
      const screen = await render(
        <PlBottomNavigation defaultValue="home" onValueChange={change}>
          <PlBottomNavigationItem value="home" render={<RouterLink href="/home" />}>
            Home
          </PlBottomNavigationItem>
          <PlBottomNavigationItem
            value="search"
            render={<RouterLink href="/search" onNavigate={onNavigate} />}
          >
            Search
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const search = screen.getByRole('link', { name: 'Search' });

      (search.element() as HTMLElement).focus();
      await expect.element(search).toHaveFocus();
      await userEvent.keyboard('{Enter}');

      expect(change).toHaveBeenCalledWith('search');
      expect(onNavigate).toHaveBeenCalledWith('/search');
      await expect.element(search).toHaveAttribute('aria-current', 'page');
    });

    it("leaves a disabled item's `render` out rather than leaving a live link", async () => {
      const screen = await render(
        <PlBottomNavigation>
          <PlBottomNavigationItem value="home" disabled render={<RouterLink href="/home" />}>
            Home
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const element = screen.getByText('Home').element().closest('a');

      expect(element).not.toHaveAttribute('data-router');
      expect(element).not.toHaveAttribute('href');
      expect(element).toHaveAttribute('aria-disabled', 'true');
    });

    it('drops the href on a disabled link rather than leaving a live one', async () => {
      const screen = await render(
        <PlBottomNavigation>
          <PlBottomNavigationItem value="home" href="/home" disabled>
            Home
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const element = screen.getByText('Home').element().closest('a');

      expect(element).not.toHaveAttribute('href');
      expect(element).toHaveAttribute('aria-disabled', 'true');
    });

    it('announces a disabled link as a link that cannot be followed, and Tab passes over it', async () => {
      // Buttons either side with a `tabIndex` of their own: WebKit follows the
      // platform and leaves a plain button or link out of the Tab order, so
      // without one Tab would reach nothing there.
      const screen = await render(
        <PlBottomNavigation>
          <PlBottomNavigationItem value="home" tabIndex={0}>
            Home
          </PlBottomNavigationItem>
          <PlBottomNavigationItem value="search" href="/search" disabled>
            Search
          </PlBottomNavigationItem>
          <PlBottomNavigationItem value="profile" tabIndex={0}>
            Profile
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      const search = screen.getByRole('link', { name: 'Search' }).element();

      expect(search).toHaveAttribute('aria-disabled', 'true');
      expect(search).not.toHaveAttribute('href');

      const home = screen.getByRole('button', { name: 'Home' });

      (home.element() as HTMLElement).focus();
      await expect.element(home).toHaveFocus();
      await userEvent.tab();
      await expect.element(screen.getByRole('button', { name: 'Profile' })).toHaveFocus();
    });
  });

  describe('labels', () => {
    it('names every destination by default', async () => {
      const screen = await render(
        <PlBottomNavigation>
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
          <PlBottomNavigationItem value="search">Search</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      expect(screen.getByText('Home').element()).not.toHaveClass('absolute');
      expect(screen.getByText('Search').element()).not.toHaveClass('absolute');
    });

    it('draws only the current one when it is asked to', async () => {
      const screen = await render(
        <PlBottomNavigation labels="selected" value="home">
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
          <PlBottomNavigationItem value="search">Search</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      expect(screen.getByText('Home').element()).not.toHaveClass('absolute');
      // Undrawn, but still in the document — a glyph on its own has no name.
      expect(screen.getByText('Search').element()).toHaveClass('absolute');
    });

    it('keeps every name readable with none of them drawn', async () => {
      const screen = await render(
        <PlBottomNavigation labels="none">
          <PlBottomNavigationItem value="home">Home</PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      await expect.element(screen.getByRole('button', { name: 'Home' })).toBeInTheDocument();
      expect(screen.getByText('Home').element()).toHaveClass('absolute');
    });
  });

  describe('a link opened somewhere else', () => {
    const bar = (change: () => void, target?: string) => (
      <PlBottomNavigation label="Main" defaultValue="home" onValueChange={change}>
        <PlBottomNavigationItem value="home" href="#home">
          Home
        </PlBottomNavigationItem>
        <PlBottomNavigationItem value="search" render={<a href="#search" target={target} />}>
          Search
        </PlBottomNavigationItem>
      </PlBottomNavigation>
    );

    /** Clicks the second item, and keeps the browser from opening anything. */
    const press = (keys: MouseEventInit) => {
      const link = document.querySelector<HTMLAnchorElement>('a[href="#search"]')!;

      document.addEventListener('click', (event) => event.preventDefault(), { once: true });
      link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, ...keys }));
    };

    it('leaves the current item where it was', async () => {
      const change = vi.fn();
      const screen = await render(bar(change));

      press({ metaKey: true });
      press({ ctrlKey: true });
      press({ shiftKey: true });
      await screen.rerender(bar(change, '_blank'));
      press({});

      expect(change).not.toHaveBeenCalled();
      await expect
        .element(screen.getByRole('link', { name: 'Home' }))
        .toHaveAttribute('aria-current', 'page');
    });

    it('moves it for a link that stays in this tab', async () => {
      const change = vi.fn();

      await render(bar(change, '_self'));
      press({});

      expect(change).toHaveBeenCalledWith('search');
    });
  });

  // React 19 refuses such an address itself and writes one of its own in its
  // place, so an `href` of any kind here means the component handed it on.
  describe('an address that runs code', () => {
    it('leaves the item the button it is without an address', async () => {
      const change = vi.fn();
      const screen = await render(
        <PlBottomNavigation defaultValue="home" onValueChange={change}>
          <PlBottomNavigationItem value="home" icon={glyph} href="/">
            Home
          </PlBottomNavigationItem>
          <PlBottomNavigationItem value="search" icon={glyph} href="javascript:void(0)">
            Search
          </PlBottomNavigationItem>
          <PlBottomNavigationItem
            value="profile"
            icon={glyph}
            render={<RouterLink href="javascript:alert(1)" />}
          >
            Profile
          </PlBottomNavigationItem>
        </PlBottomNavigation>
      );

      await screen.getByRole('button', { name: 'Search' }).click();

      expect(change).toHaveBeenCalledWith('search');
      await expect.element(screen.getByRole('button', { name: 'Profile' })).toBeVisible();
      expect(document.querySelectorAll('a')).toHaveLength(1);
    });
  });
});
