import { describe, expect, it, vi } from 'vitest';
import { userEvent } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { PlDateTimePicker } from 'plass-ui';
import { fullDate, headerButtons, mediumDate } from '../../support/dates';

/**
 * How many times the picker has rendered.
 *
 * The picker returns its shell and nothing else, so the real `PickerShell`,
 * wrapped in one that counts and changes nothing, renders exactly when the
 * picker does. A render that changes nothing leaves nothing on the page to read.
 */
const shellRenders = vi.hoisted(() => ({ count: 0 }));

vi.mock('../../../src/internal/picker.js', async (importOriginal) => {
  const React = await import('react');
  const real = await importOriginal<typeof import('../../../src/internal/picker.js')>();

  function Counted(props: React.ComponentProps<typeof real.PickerShell>) {
    shellRenders.count += 1;

    return React.createElement(real.PickerShell, props);
  }

  return { ...real, PickerShell: Counted };
});

/** Half past nine on 27 July 2026, so nothing here depends on when it is run. */
const MOMENT = new Date(2026, 6, 27, 9, 30);
const JULY_15 = new Date(2026, 6, 15);
const JULY_26 = new Date(2026, 6, 26);
const AUGUST_3 = new Date(2026, 7, 3, 14, 0);

describe('PlDateTimePicker', () => {
  describe('rendering', () => {
    it('renders a trigger', async () => {
      const screen = await render(<PlDateTimePicker label="Starts" />);

      await expect.element(screen.getByRole('button', { name: 'Starts' })).toBeInTheDocument();
    });

    it('writes the day and the time together', async () => {
      const screen = await render(<PlDateTimePicker locale="en-GB" defaultValue={MOMENT} />);
      const trigger = screen.getByRole('button').element();

      expect(trigger.textContent).toContain(mediumDate(MOMENT));
      expect(trigger.textContent).toContain('9:30');
    });

    it('shows the placeholder while nothing is chosen', async () => {
      const screen = await render(<PlDateTimePicker placeholder="Pick a moment" />);

      await expect.element(screen.getByText('Pick a moment')).toBeInTheDocument();
    });

    it('reflects a changed value on re-render', async () => {
      const screen = await render(
        <PlDateTimePicker locale="en-GB" value={MOMENT} onValueChange={() => {}} />
      );

      expect(screen.getByRole('button').element().textContent).toContain(mediumDate(MOMENT));

      await screen.rerender(
        <PlDateTimePicker locale="en-GB" value={AUGUST_3} onValueChange={() => {}} />
      );

      expect(screen.getByRole('button').element().textContent).toContain(mediumDate(AUGUST_3));
    });
  });

  describe('naming', () => {
    it('names the trigger with an `aria-label` when there is no visible label', async () => {
      const screen = await render(<PlDateTimePicker aria-label="Starts" />);

      await expect
        .element(screen.getByRole('button', { name: 'Starts', exact: true }))
        .toBeInTheDocument();
    });

    it("names the trigger with an `aria-label` in a visible label's place", async () => {
      const screen = await render(<PlDateTimePicker label="Starts" aria-label="Starts at" />);

      await expect
        .element(screen.getByRole('button', { name: 'Starts at', exact: true }))
        .toBeInTheDocument();
    });

    it("points the trigger at the caller's element with an `aria-labelledby`, over a label and an `aria-label`", async () => {
      const screen = await render(
        <>
          <span id="moment-heading">Kick-off</span>
          <PlDateTimePicker
            label="Starts"
            aria-label="Starts at"
            aria-labelledby="moment-heading"
          />
        </>
      );

      const trigger = screen.getByRole('button', { name: 'Kick-off', exact: true });

      expect(trigger.element().getAttribute('aria-labelledby')?.split(' ')[0]).toBe(
        'moment-heading'
      );
    });
  });

  describe('the popup', () => {
    it('holds a calendar and a clock side by side', async () => {
      const screen = await render(
        <PlDateTimePicker locale="en-GB" defaultValue={MOMENT} defaultOpen />
      );

      await expect.element(screen.getByRole('grid')).toBeInTheDocument();
      await expect.element(screen.getByRole('listbox', { name: 'Hour' })).toBeInTheDocument();
      await expect.element(screen.getByRole('listbox', { name: 'Minute' })).toBeInTheDocument();
    });

    it('renders the picker once to open it', async () => {
      const screen = await render(
        <PlDateTimePicker label="Starts" locale="en-GB" defaultValue={MOMENT} />
      );

      shellRenders.count = 0;
      await screen.getByRole('button', { name: /^Starts/ }).click();
      await vi.waitFor(() => expect(headerButtons()).toHaveLength(1));

      // One render for `open`. The month it opens on is the month already on
      // screen, which is no reason to render the whole picker a second time.
      expect(shellRenders.count).toBe(1);
    });

    it('opens back on the chosen month after browsing away from it', async () => {
      const screen = await render(
        <PlDateTimePicker label="Starts" locale="en-GB" defaultValue={MOMENT} />
      );
      const trigger = screen.getByRole('button', { name: /^Starts/ });

      await trigger.click();
      await screen.getByRole('button', { name: 'Next month' }).click();
      await vi.waitFor(() => expect(headerButtons()[0]?.textContent).toBe('August'));

      await userEvent.keyboard('{Escape}');
      await vi.waitFor(() => expect(headerButtons()).toHaveLength(0));

      await trigger.click();
      await vi.waitFor(() => expect(headerButtons()[0]?.textContent).toBe('July'));
    });

    it('measures both panels off one cell ladder', async () => {
      const screen = await render(
        <PlDateTimePicker locale="en-GB" defaultValue={MOMENT} defaultOpen />
      );

      // The calendar's grid is seven cells tall counting its header, and the
      // clock's columns are seven of the same cell — which is what makes the
      // popup one rectangle rather than two of different heights pushed
      // together. Both read the height off `--p-cell`, so the assertion is that
      // they are given the same one. (Heights themselves cannot be measured
      // here: no component test loads the stylesheet.)
      const cellOf = (element: Element) =>
        (element.closest('[style*="--p-cell"]') as HTMLElement | null)?.style.getPropertyValue(
          '--p-cell'
        );

      const calendar = cellOf(screen.getByRole('grid').element());
      const clock = cellOf(screen.getByRole('listbox', { name: 'Hour' }).element());

      expect(calendar).toBeTruthy();
      expect(clock).toBe(calendar);
    });
  });

  describe('choosing', () => {
    it('changes the day and leaves the clock alone', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={MOMENT}
          defaultOpen
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('gridcell', { name: fullDate(JULY_15) }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0] as Date;

      expect(chosen.getDate()).toBe(15);
      expect(chosen.getHours()).toBe(9);
      expect(chosen.getMinutes()).toBe(30);
    });

    it('changes the clock and leaves the day alone', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={MOMENT}
          defaultOpen
          onValueChange={onValueChange}
        />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      (hours.querySelectorAll('[role="option"]')[14] as HTMLElement).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0] as Date;

      expect(chosen.getDate()).toBe(27);
      expect(chosen.getHours()).toBe(14);
    });

    it('stays open after a day, because a moment is two answers', async () => {
      const screen = await render(
        <PlDateTimePicker locale="en-GB" defaultValue={MOMENT} defaultOpen />
      );

      await screen.getByRole('gridcell', { name: fullDate(JULY_15) }).click();

      await expect.element(screen.getByRole('listbox', { name: 'Hour' })).toBeInTheDocument();
    });

    it('closes after a day when told to', async () => {
      const screen = await render(
        <PlDateTimePicker locale="en-GB" defaultValue={MOMENT} defaultOpen closeOnSelect />
      );

      await screen.getByRole('gridcell', { name: fullDate(JULY_15) }).click();

      await vi.waitFor(() => expect(screen.getByRole('grid').query()).toBeNull());
    });

    it('writes the clock onto today while no day has been chosen', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker locale="en-GB" defaultOpen onValueChange={onValueChange} />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      (hours.querySelectorAll('[role="option"]')[7] as HTMLElement).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0] as Date;

      expect(chosen.getDate()).toBe(new Date().getDate());
      expect(chosen.getHours()).toBe(7);
    });
  });

  describe('bounds', () => {
    it('leaves the bound day selectable and greys out the hours before it', async () => {
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={new Date(2026, 6, 27, 12, 0)}
          defaultOpen
          minDate={new Date(2026, 6, 27, 9, 30)}
        />
      );

      // The 27th itself is still available — the bound is inside it.
      await expect
        .element(screen.getByRole('gridcell', { name: fullDate(MOMENT) }))
        .not.toHaveAttribute('aria-disabled');

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();
      const rows = hours.querySelectorAll('[role="option"]');

      expect(rows[8]).toHaveAttribute('aria-disabled', 'true');
      expect(rows[9]).not.toHaveAttribute('aria-disabled');
    });

    it('blocks the day before the bound entirely', async () => {
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={new Date(2026, 6, 27, 12, 0)}
          defaultOpen
          minDate={new Date(2026, 6, 27, 9, 30)}
        />
      );

      await expect
        .element(screen.getByRole('gridcell', { name: fullDate(JULY_26) }))
        .toHaveAttribute('aria-disabled', 'true');
    });

    it('moves the kept clock up to a minimum that falls inside the chosen day', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={new Date(2026, 6, 28, 8, 0)}
          defaultOpen
          minDate={new Date(2026, 6, 27, 9, 30, 15)}
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('gridcell', { name: fullDate(MOMENT) }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());
      // Up to the next whole minute: 09:30 on its own would be before the bound.
      expect(onValueChange.mock.calls[0][0]).toEqual(new Date(2026, 6, 27, 9, 31));
    });

    it('moves midnight up to the minimum when no clock has been set', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultMonth={MOMENT}
          defaultOpen
          minDate={new Date(2026, 6, 27, 9, 30)}
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('gridcell', { name: fullDate(MOMENT) }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());
      expect(onValueChange.mock.calls[0][0]).toEqual(new Date(2026, 6, 27, 9, 30));
    });

    it('moves the kept clock down to a maximum that falls inside the chosen day', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={new Date(2026, 6, 15, 23, 0)}
          defaultOpen
          showSeconds
          maxDate={new Date(2026, 6, 27, 17, 45, 30, 500)}
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('gridcell', { name: fullDate(MOMENT) }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());
      expect(onValueChange.mock.calls[0][0]).toEqual(new Date(2026, 6, 27, 17, 45, 30));
    });

    it('blocks the rows a rule says are unavailable', async () => {
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={MOMENT}
          defaultOpen
          shouldDisableTime={(value, unit) => unit === 'hour' && value.getHours() < 8}
        />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      expect(hours.querySelectorAll('[role="option"]')[3]).toHaveAttribute('aria-disabled', 'true');
    });
  });

  describe('the footer', () => {
    it('always offers Done, because the popup stays up', async () => {
      const screen = await render(<PlDateTimePicker defaultValue={MOMENT} defaultOpen />);

      await expect.element(screen.getByRole('button', { name: 'Done' })).toBeInTheDocument();
    });

    it('jumps to this moment without closing', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker defaultValue={MOMENT} defaultOpen onValueChange={onValueChange} />
      );

      await screen.getByRole('button', { name: 'Now' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0] as Date;

      expect(chosen.getDate()).toBe(new Date().getDate());
      // Still up: Now is a shortcut, not an answer.
      await expect.element(screen.getByRole('grid')).toBeInTheDocument();
    });
  });

  describe('forms', () => {
    it('submits the moment as a local `YYYY-MM-DDTHH:MM`, never as UTC', async () => {
      const onSubmit = vi.fn((event: React.FormEvent<HTMLFormElement>) => {
        event.preventDefault();
      });
      const screen = await render(
        <form onSubmit={onSubmit}>
          <PlDateTimePicker name="starts" defaultValue={MOMENT} />
          <button type="submit">Save</button>
        </form>
      );

      await screen.getByRole('button', { name: 'Save' }).click();

      const form = screen.getByRole('button', { name: 'Save' }).element().closest('form');

      expect(new FormData(form as HTMLFormElement).get('starts')).toBe('2026-07-27T09:30');
    });
  });

  describe('the clock and the bounds', () => {
    it('writes the time on the dial it was told to use', async () => {
      const screen = await render(
        <PlDateTimePicker
          locale="en-US"
          hour12={false}
          defaultValue={new Date(2026, 6, 27, 21, 30)}
        />
      );

      expect(screen.getByRole('button').element().textContent).toMatch(/21:30$/);
    });

    it('never commits an hour outside the bound that falls in it', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlDateTimePicker
          locale="en-GB"
          defaultValue={new Date(2026, 6, 27, 11, 0)}
          defaultOpen
          minDate={new Date(2026, 6, 27, 9, 30, 15)}
          onValueChange={onValueChange}
        />
      );

      await screen
        .getByRole('listbox', { name: 'Hour' })
        .getByRole('option', { name: '09', exact: true })
        .click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());
      // The 30 is a row, and 09:30:00 is before the bound.
      expect(onValueChange.mock.calls[0][0]).toEqual(new Date(2026, 6, 27, 9, 31));
    });

    it('takes now down to the rows the steps have', async () => {
      vi.useFakeTimers({ toFake: ['Date'], now: new Date(2026, 6, 27, 9, 44, 20) });

      try {
        const onValueChange = vi.fn();
        const screen = await render(
          <PlDateTimePicker
            locale="en-GB"
            defaultOpen
            minuteStep={15}
            onValueChange={onValueChange}
          />
        );

        await screen.getByRole('button', { name: 'Now' }).click();
        await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());
        expect(onValueChange.mock.calls[0][0]).toEqual(MOMENT);
      } finally {
        vi.useRealTimers();
      }
    });
  });
});
