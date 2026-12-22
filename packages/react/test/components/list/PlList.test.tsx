import { describe, expect, it, vi } from 'vitest';
import { userEvent } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { PlList, PlListItem } from 'plass-ui';
import { RouterLink } from '../../support/router';

describe('PlList', () => {
  describe('the stack', () => {
    it('renders a list with its rows in it', async () => {
      const screen = await render(
        <PlList>
          <PlListItem>Inbox</PlListItem>
          <PlListItem>Drafts</PlListItem>
        </PlList>
      );

      await expect.element(screen.getByRole('list')).toBeInTheDocument();
      expect(screen.getByRole('listitem').all()).toHaveLength(2);
    });

    it('says `role="list"` out loud, because a reset takes it away', async () => {
      const screen = await render(
        <PlList>
          <PlListItem>Inbox</PlListItem>
        </PlList>
      );

      expect(screen.getByRole('list').element()).toHaveAttribute('role', 'list');
    });

    it('renders an ordered list when asked', async () => {
      const screen = await render(
        <PlList render={<ol />}>
          <PlListItem>First</PlListItem>
        </PlList>
      );

      expect(screen.getByRole('list').element().tagName).toBe('OL');
    });

    it('keeps caller-supplied class names alongside its own', async () => {
      const screen = await render(
        <PlList className="my-own-class">
          <PlListItem>Inbox</PlListItem>
        </PlList>
      );

      expect(screen.getByRole('list').element()).toHaveClass('my-own-class');
    });

    it('forwards unknown props to the element', async () => {
      const screen = await render(
        <PlList data-testid="stack">
          <PlListItem>Inbox</PlListItem>
        </PlList>
      );

      expect(screen.getByTestId('stack').element()).toBeInTheDocument();
    });
  });

  describe('a row', () => {
    it('renders its label and its description', async () => {
      const screen = await render(
        <PlList>
          <PlListItem description="Three unread">Inbox</PlListItem>
        </PlList>
      );

      await expect.element(screen.getByText('Inbox')).toBeInTheDocument();
      await expect.element(screen.getByText('Three unread')).toBeInTheDocument();
    });

    it('is not pressable on its own', async () => {
      const screen = await render(
        <PlList>
          <PlListItem>Inbox</PlListItem>
        </PlList>
      );

      expect(screen.getByRole('button').query()).toBeNull();
      expect(screen.getByRole('link').query()).toBeNull();
    });

    it('becomes a real button with `onClick`', async () => {
      const onClick = vi.fn();
      const screen = await render(
        <PlList>
          <PlListItem onClick={onClick}>Inbox</PlListItem>
        </PlList>
      );

      await screen.getByRole('button', { name: 'Inbox' }).click();

      expect(onClick).toHaveBeenCalledTimes(1);
    });

    it('becomes a real link with `href`', async () => {
      const screen = await render(
        <PlList>
          <PlListItem href="/inbox">Inbox</PlListItem>
        </PlList>
      );

      expect(screen.getByRole('link', { name: 'Inbox' }).element()).toHaveAttribute(
        'href',
        '/inbox'
      );
    });

    it('reports a chosen link as the current page and a chosen button as the current one', async () => {
      const screen = await render(
        <PlList>
          <PlListItem selected href="/inbox">
            Inbox
          </PlListItem>
          <PlListItem selected onClick={() => {}}>
            Drafts
          </PlListItem>
        </PlList>
      );

      expect(screen.getByRole('link', { name: 'Inbox' }).element()).toHaveAttribute(
        'aria-current',
        'page'
      );
      expect(screen.getByRole('button', { name: 'Drafts' }).element()).toHaveAttribute(
        'aria-current',
        'true'
      );
    });

    it("draws its link on the element `render` gives it, with the row's own marks", async () => {
      const screen = await render(
        <PlList>
          <PlListItem selected render={<RouterLink href="/inbox" />}>
            Inbox
          </PlListItem>
        </PlList>
      );

      const link = screen.getByRole('link', { name: 'Inbox' }).element();

      expect(link).toHaveAttribute('data-router');
      expect(link).toHaveAttribute('href', '/inbox');
      expect(link).toHaveAttribute('aria-current', 'page');
      expect(link).toHaveClass('cursor-pointer', 'bg-(--p-soft-press)');
    });

    it("follows a router's link from the keyboard, through the row's handler and the router's", async () => {
      const onClick = vi.fn();
      const onNavigate = vi.fn();
      const screen = await render(
        <PlList>
          <PlListItem
            href="/inbox"
            onClick={onClick}
            render={<RouterLink href="/en/inbox" onNavigate={onNavigate} />}
          >
            Inbox
          </PlListItem>
        </PlList>
      );

      const link = screen.getByRole('link', { name: 'Inbox' });

      // An `href` on the element wins over the row's own.
      expect(link.element()).toHaveAttribute('href', '/en/inbox');

      (link.element() as HTMLElement).focus();
      await expect.element(link).toHaveFocus();
      await userEvent.keyboard('{Enter}');

      expect(onClick).toHaveBeenCalledOnce();
      expect(onNavigate).toHaveBeenCalledWith('/en/inbox');
    });

    it("leaves a disabled row's `render` out, since the row goes nowhere", async () => {
      const screen = await render(
        <PlList>
          <PlListItem disabled selected render={<RouterLink href="/inbox" />}>
            Inbox
          </PlListItem>
        </PlList>
      );

      expect(document.querySelector('[data-router]')).toBeNull();

      // Still announced as a link, one with no address.
      const inbox = screen.getByRole('link', { name: 'Inbox' }).element();

      expect(inbox).toHaveAttribute('aria-disabled', 'true');
      expect(inbox).not.toHaveAttribute('href');
      expect(inbox).not.toHaveAttribute('aria-current');
    });

    it('announces a disabled link as a link that cannot be followed, and Tab passes over it', async () => {
      const onClick = vi.fn();
      // A button in the row on either side, with a `tabIndex` of its own:
      // WebKit follows the platform and leaves a plain button or link out of
      // the Tab order, so without one Tab would reach nothing there.
      const screen = await render(
        <PlList>
          <PlListItem
            action={
              <button type="button" tabIndex={0}>
                Before
              </button>
            }
          >
            Drafts
          </PlListItem>
          <PlListItem disabled href="/inbox" onClick={onClick}>
            Inbox
          </PlListItem>
          <PlListItem
            action={
              <button type="button" tabIndex={0}>
                After
              </button>
            }
          >
            Sent
          </PlListItem>
        </PlList>
      );

      const inbox = screen.getByRole('link', { name: 'Inbox' });

      expect(inbox.element()).toHaveAttribute('aria-disabled', 'true');
      expect(inbox.element()).not.toHaveAttribute('href');

      // Dispatched rather than driven: Playwright waits for an
      // `aria-disabled` element to be enabled before it will press it.
      (inbox.element() as HTMLElement).click();

      expect(onClick).not.toHaveBeenCalled();

      const before = screen.getByRole('button', { name: 'Before' });

      (before.element() as HTMLElement).focus();
      await expect.element(before).toHaveFocus();
      await userEvent.tab();
      await expect.element(screen.getByRole('button', { name: 'After' })).toHaveFocus();
    });

    it('announces a disabled button as a button that cannot be pressed, and Tab passes over it', async () => {
      const onClick = vi.fn();
      const screen = await render(
        <PlList>
          <PlListItem
            action={
              <button type="button" tabIndex={0}>
                Before
              </button>
            }
          >
            Drafts
          </PlListItem>
          <PlListItem disabled selected onClick={onClick}>
            Inbox
          </PlListItem>
          <PlListItem
            action={
              <button type="button" tabIndex={0}>
                After
              </button>
            }
          >
            Sent
          </PlListItem>
        </PlList>
      );

      const inbox = screen.getByRole('button', { name: 'Inbox' });

      await expect.element(inbox).toBeDisabled();
      expect(inbox.element()).toHaveClass('cursor-not-allowed', 'opacity-50');
      // Drawn unselected, so it says nothing about being the chosen one.
      expect(inbox.element()).not.toHaveAttribute('aria-current');
      expect(screen.getByRole('link').query()).toBeNull();

      // Dispatched rather than driven: Playwright waits for a disabled
      // button to be enabled before it will press it.
      (inbox.element() as HTMLElement).click();

      expect(onClick).not.toHaveBeenCalled();

      const before = screen.getByRole('button', { name: 'Before' });

      (before.element() as HTMLElement).focus();
      await expect.element(before).toHaveFocus();
      await userEvent.tab();
      await expect.element(screen.getByRole('button', { name: 'After' })).toHaveFocus();
    });

    it('is plain text when it is disabled with nowhere to go', async () => {
      const screen = await render(
        <PlList>
          <PlListItem disabled>Inbox</PlListItem>
        </PlList>
      );

      expect(screen.getByRole('button').query()).toBeNull();
      expect(screen.getByRole('link').query()).toBeNull();
      expect(screen.getByText('Inbox').element().closest('[aria-disabled]')).not.toBeNull();
    });

    it('keeps `action` outside the pressable area', async () => {
      const screen = await render(
        <PlList>
          <PlListItem onClick={() => {}} action={<button type="button">Remove</button>}>
            Inbox
          </PlListItem>
        </PlList>
      );

      const row = screen.getByRole('button', { name: 'Inbox' }).element();

      expect(row.querySelector('button')).toBeNull();
      await expect.element(screen.getByRole('button', { name: 'Remove' })).toBeInTheDocument();
    });

    it('reflects a changed label on re-render', async () => {
      const screen = await render(
        <PlList>
          <PlListItem>Inbox</PlListItem>
        </PlList>
      );

      await screen.rerender(
        <PlList>
          <PlListItem>Archive</PlListItem>
        </PlList>
      );

      await expect.element(screen.getByText('Archive')).toBeInTheDocument();
      expect(screen.getByText('Inbox').query()).toBeNull();
    });
  });

  describe('what a row inherits', () => {
    it('takes the stack’s dividers rather than its own', async () => {
      const screen = await render(
        <PlList dividers>
          <PlListItem>Inbox</PlListItem>
          <PlListItem>Drafts</PlListItem>
        </PlList>
      );

      expect(screen.getByRole('list').element().className).toContain('li+li');
    });
  });

  // React 19 refuses such an address itself and writes one of its own in its
  // place, so an `href` of any kind here means the component handed it on.
  describe('an address that runs code', () => {
    it('leaves the row what it is without an address, a button or plain text', async () => {
      const press = vi.fn();
      const screen = await render(
        <PlList>
          <PlListItem href="javascript:void(0)" onClick={press}>
            Inbox
          </PlListItem>
          <PlListItem render={<RouterLink href="javascript:alert(1)" />}>Drafts</PlListItem>
        </PlList>
      );

      await screen.getByRole('button', { name: 'Inbox' }).click();

      expect(press).toHaveBeenCalledOnce();
      await expect.element(screen.getByText('Drafts')).toBeInTheDocument();
      expect(document.querySelector('a')).toBeNull();
    });
  });
});
