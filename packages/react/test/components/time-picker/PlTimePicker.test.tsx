import { describe, expect, it, vi } from 'vitest';
import { userEvent } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { PlTimePicker } from 'plass-ui';

/** Half past nine on a fixed day, so nothing here depends on when it is run. */
const NINE_THIRTY = new Date(2026, 6, 27, 9, 30);

/**
 * How the browser running the test writes `date` in `locale`, with the format
 * the trigger uses when it is given none.
 *
 * Browsers ship their own locale data, and they do not agree about a one-digit
 * hour: Chromium writes half past nine in `en-GB` as `9:30`, Firefox as
 * `09:30`. The trigger is right to follow the browser it is in, so the
 * expectation is asked of that browser rather than spelled as one of them.
 */
function writtenIn(locale: string, date: Date): string {
  return new Intl.DateTimeFormat(locale, { hour: 'numeric', minute: '2-digit' }).format(date);
}

describe('PlTimePicker', () => {
  describe('rendering', () => {
    it('renders a trigger', async () => {
      const screen = await render(<PlTimePicker label="Doors" />);

      await expect.element(screen.getByRole('button', { name: 'Doors' })).toBeInTheDocument();
    });

    it('writes the chosen time the way the locale does', async () => {
      const screen = await render(<PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} />);

      await expect
        .element(screen.getByRole('button'))
        .toHaveTextContent(writtenIn('en-GB', NINE_THIRTY));
    });

    it('puts a 12-hour locale on a 12-hour dial', async () => {
      const screen = await render(<PlTimePicker locale="en-US" defaultValue={NINE_THIRTY} />);

      await expect.element(screen.getByRole('button')).toHaveTextContent('9:30 AM');
    });

    it('shows the placeholder while nothing is chosen', async () => {
      const screen = await render(<PlTimePicker placeholder="Pick a time" />);

      await expect.element(screen.getByText('Pick a time')).toBeInTheDocument();
    });

    it('reflects a changed value on re-render', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" value={NINE_THIRTY} onValueChange={() => {}} />
      );

      await expect
        .element(screen.getByRole('button'))
        .toHaveTextContent(writtenIn('en-GB', NINE_THIRTY));

      await screen.rerender(
        <PlTimePicker
          locale="en-GB"
          value={new Date(2026, 6, 27, 17, 5)}
          onValueChange={() => {}}
        />
      );

      await expect.element(screen.getByRole('button')).toHaveTextContent('17:05');
    });
  });

  describe('naming', () => {
    it('names the trigger with an `aria-label` when there is no visible label', async () => {
      const screen = await render(<PlTimePicker aria-label="Doors" />);

      await expect
        .element(screen.getByRole('button', { name: 'Doors', exact: true }))
        .toBeInTheDocument();
    });

    it("names the trigger with an `aria-label` in a visible label's place", async () => {
      const screen = await render(<PlTimePicker label="Doors" aria-label="Doors open" />);

      await expect
        .element(screen.getByRole('button', { name: 'Doors open', exact: true }))
        .toBeInTheDocument();
    });

    it("points the trigger at the caller's element with an `aria-labelledby`, over a label and an `aria-label`", async () => {
      const screen = await render(
        <>
          <span id="time-heading">Opening</span>
          <PlTimePicker label="Doors" aria-label="Doors open" aria-labelledby="time-heading" />
        </>
      );

      const trigger = screen.getByRole('button', { name: 'Opening', exact: true });

      expect(trigger.element().getAttribute('aria-labelledby')?.split(' ')[0]).toBe('time-heading');
    });
  });

  describe('the columns', () => {
    it('draws an hour column and a minute column', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen />
      );

      await expect.element(screen.getByRole('listbox', { name: 'Hour' })).toBeInTheDocument();
      await expect.element(screen.getByRole('listbox', { name: 'Minute' })).toBeInTheDocument();
      expect(screen.getByRole('listbox', { name: 'Second' }).query()).toBeNull();
    });

    it('adds seconds when asked', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen showSeconds />
      );

      await expect.element(screen.getByRole('listbox', { name: 'Second' })).toBeInTheDocument();
    });

    it('adds an AM/PM column on a 12-hour dial and none on a 24-hour one', async () => {
      const screen = await render(
        <PlTimePicker locale="en-US" defaultValue={NINE_THIRTY} defaultOpen />
      );

      await expect.element(screen.getByRole('listbox', { name: 'AM/PM' })).toBeInTheDocument();

      await screen.rerender(<PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen />);

      expect(screen.getByRole('listbox', { name: 'AM/PM' }).query()).toBeNull();
    });

    it('runs a 24-hour dial from 00 to 23', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen />
      );
      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      expect(hours.querySelectorAll('[role="option"]')).toHaveLength(24);
      expect(hours.firstElementChild?.textContent).toBe('00');
    });

    it('reads a 12-hour dial as 12, 1, 2 rather than 0, 1, 2', async () => {
      const screen = await render(
        <PlTimePicker locale="en-US" defaultValue={NINE_THIRTY} defaultOpen />
      );
      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      expect(hours.querySelectorAll('[role="option"]')).toHaveLength(12);
      expect(hours.firstElementChild?.textContent).toBe('12');
    });

    it('steps the columns as far apart as it was told', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen minuteStep={15} />
      );
      const minutes = screen.getByRole('listbox', { name: 'Minute' }).element();

      expect([...minutes.children].map((row) => row.textContent)).toEqual(['00', '15', '30', '45']);
    });

    it('marks the chosen row in each column', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen />
      );

      const hour = screen
        .getByRole('listbox', { name: 'Hour' })
        .element()
        .querySelector('[aria-selected="true"]');

      expect(hour?.textContent).toBe('09');
    });

    it('marks nothing while there is no value', async () => {
      const screen = await render(<PlTimePicker locale="en-GB" defaultOpen />);

      expect(
        screen
          .getByRole('listbox', { name: 'Hour' })
          .element()
          .querySelector('[aria-selected="true"]')
      ).toBeNull();
    });
  });

  describe('choosing', () => {
    it('sets the hour and leaves the minutes alone', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          defaultValue={NINE_THIRTY}
          defaultOpen
          onValueChange={onValueChange}
        />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      (hours.querySelectorAll('[role="option"]')[14] as HTMLElement).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0] as Date;

      expect(chosen.getHours()).toBe(14);
      expect(chosen.getMinutes()).toBe(30);
    });

    it('stays open, because a time is two answers', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen />
      );

      const minutes = screen.getByRole('listbox', { name: 'Minute' }).element();

      (minutes.querySelectorAll('[role="option"]')[45] as HTMLElement).click();

      await expect.element(screen.getByRole('listbox', { name: 'Hour' })).toBeInTheDocument();
    });

    it('closes on the first touch when told to', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen closeOnSelect />
      );

      const minutes = screen.getByRole('listbox', { name: 'Minute' }).element();

      (minutes.querySelectorAll('[role="option"]')[45] as HTMLElement).click();

      await vi.waitFor(() =>
        expect(screen.getByRole('listbox', { name: 'Hour' }).query()).toBeNull()
      );
    });

    it('moves the whole clock when the meridiem is switched', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlTimePicker
          locale="en-US"
          defaultValue={NINE_THIRTY}
          defaultOpen
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('option', { name: 'PM' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      expect((onValueChange.mock.calls[0][0] as Date).getHours()).toBe(21);
    });
  });

  describe('the keyboard', () => {
    /** The rows of one column. */
    function rowsOf(column: Element): HTMLElement[] {
      return [...column.querySelectorAll<HTMLElement>('[role="option"]')];
    }

    it('gives each column one tab stop, on the chosen row', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultValue={NINE_THIRTY} defaultOpen />
      );

      const hours = rowsOf(screen.getByRole('listbox', { name: 'Hour' }).element());

      expect(hours.filter((row) => row.tabIndex === 0)).toEqual([hours[9]]);
    });

    it('moves the choice down and up a column, and the focus with it', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          defaultValue={NINE_THIRTY}
          defaultOpen
          onValueChange={onValueChange}
        />
      );

      const hours = rowsOf(screen.getByRole('listbox', { name: 'Hour' }).element());

      hours[9].focus();
      await expect.element(hours[9]).toHaveFocus();

      await userEvent.keyboard('{ArrowDown}');
      await expect.element(hours[10]).toHaveFocus();
      expect((onValueChange.mock.lastCall![0] as Date).getHours()).toBe(10);

      await userEvent.keyboard('{ArrowUp}{ArrowUp}');
      await expect.element(hours[8]).toHaveFocus();
      expect((onValueChange.mock.lastCall![0] as Date).getHours()).toBe(8);
      expect((onValueChange.mock.lastCall![0] as Date).getMinutes()).toBe(30);
    });

    it('jumps to the ends and steps over a blocked row', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          defaultValue={NINE_THIRTY}
          defaultOpen
          onValueChange={onValueChange}
          shouldDisableTime={(value, unit) =>
            unit === 'hour' && [0, 10, 23].includes(value.getHours())
          }
        />
      );

      const hours = rowsOf(screen.getByRole('listbox', { name: 'Hour' }).element());

      hours[9].focus();
      await userEvent.keyboard('{ArrowDown}');
      await expect.element(hours[11]).toHaveFocus();

      await userEvent.keyboard('{End}');
      await expect.element(hours[22]).toHaveFocus();

      await userEvent.keyboard('{Home}');
      await expect.element(hours[1]).toHaveFocus();
      expect((onValueChange.mock.lastCall![0] as Date).getHours()).toBe(1);
    });
  });

  describe('bounds', () => {
    it('leaves the hour available when only some of its minutes are', async () => {
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          defaultValue={NINE_THIRTY}
          defaultOpen
          minTime={new Date(2026, 6, 27, 9, 30)}
        />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();
      const nine = hours.querySelectorAll('[role="option"]')[9];

      // 9 covers 09:00:00–09:59:59, which overlaps what is allowed — hiding it
      // would make half past nine unreachable.
      expect(nine).not.toHaveAttribute('aria-disabled');
      expect(hours.querySelectorAll('[role="option"]')[8]).toHaveAttribute('aria-disabled', 'true');
    });

    it('greys out the minutes before the bound in that hour', async () => {
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          defaultValue={NINE_THIRTY}
          defaultOpen
          minTime={new Date(2026, 6, 27, 9, 30)}
        />
      );

      const minutes = screen.getByRole('listbox', { name: 'Minute' }).element();
      const rows = minutes.querySelectorAll('[role="option"]');

      expect(rows[25]).toHaveAttribute('aria-disabled', 'true');
      expect(rows[30]).not.toHaveAttribute('aria-disabled');
    });

    it('blocks the rows a rule says are unavailable', async () => {
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          defaultValue={NINE_THIRTY}
          defaultOpen
          shouldDisableTime={(value, unit) => unit === 'hour' && value.getHours() >= 12}
        />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();
      const rows = hours.querySelectorAll('[role="option"]');

      expect(rows[13]).toHaveAttribute('aria-disabled', 'true');
      expect(rows[9]).not.toHaveAttribute('aria-disabled');
    });

    it('does not commit a blocked row', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          defaultValue={NINE_THIRTY}
          defaultOpen
          minTime={new Date(2026, 6, 27, 9, 0)}
          onValueChange={onValueChange}
        />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      (hours.querySelectorAll('[role="option"]')[3] as HTMLElement).click();

      expect(onValueChange).not.toHaveBeenCalled();
    });
  });

  describe('the footer', () => {
    it('offers Done while the popup stays open', async () => {
      const screen = await render(<PlTimePicker defaultValue={NINE_THIRTY} defaultOpen />);

      await expect.element(screen.getByRole('button', { name: 'Done' })).toBeInTheDocument();
    });

    it('offers no Done when the popup closes on the first touch', async () => {
      const screen = await render(
        <PlTimePicker defaultValue={NINE_THIRTY} defaultOpen closeOnSelect />
      );

      expect(screen.getByRole('button', { name: 'Done' }).query()).toBeNull();
    });

    it('jumps to now', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlTimePicker defaultValue={NINE_THIRTY} defaultOpen onValueChange={onValueChange} />
      );

      await screen.getByRole('button', { name: 'Now' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0] as Date;

      expect(chosen.getHours()).toBe(new Date().getHours());
    });

    it('writes a chosen time onto the reference day', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlTimePicker
          locale="en-GB"
          referenceDate={new Date(2026, 0, 15)}
          defaultOpen
          onValueChange={onValueChange}
        />
      );

      const hours = screen.getByRole('listbox', { name: 'Hour' }).element();

      (hours.querySelectorAll('[role="option"]')[7] as HTMLElement).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0] as Date;

      expect(chosen.getFullYear()).toBe(2026);
      expect(chosen.getMonth()).toBe(0);
      expect(chosen.getDate()).toBe(15);
      expect(chosen.getHours()).toBe(7);
    });
  });

  describe('states', () => {
    it('keeps a read-only picker focusable but unopenable', async () => {
      const screen = await render(<PlTimePicker readOnly defaultValue={NINE_THIRTY} />);

      expect(screen.getByRole('button').element()).not.toBeDisabled();

      await screen.getByRole('button').click();

      expect(screen.getByRole('listbox').query()).toBeNull();
    });
  });

  describe('forms', () => {
    it('submits the time as a local `HH:MM`', async () => {
      const onSubmit = vi.fn((event: React.FormEvent<HTMLFormElement>) => {
        event.preventDefault();
      });
      const screen = await render(
        <form onSubmit={onSubmit}>
          <PlTimePicker name="doors" defaultValue={NINE_THIRTY} />
          <button type="submit">Save</button>
        </form>
      );

      await screen.getByRole('button', { name: 'Save' }).click();

      const form = screen.getByRole('button', { name: 'Save' }).element().closest('form');

      expect(new FormData(form as HTMLFormElement).get('doors')).toBe('09:30');
    });

    it('adds the seconds when they are shown', async () => {
      const onSubmit = vi.fn((event: React.FormEvent<HTMLFormElement>) => {
        event.preventDefault();
      });
      const screen = await render(
        <form onSubmit={onSubmit}>
          <PlTimePicker name="doors" showSeconds defaultValue={new Date(2026, 6, 27, 9, 30, 5)} />
          <button type="submit">Save</button>
        </form>
      );

      await screen.getByRole('button', { name: 'Save' }).click();

      const form = screen.getByRole('button', { name: 'Save' }).element().closest('form');

      expect(new FormData(form as HTMLFormElement).get('doors')).toBe('09:30:05');
    });
  });

  describe('the dial and the words', () => {
    const EVENING = new Date(2026, 6, 27, 21, 30);

    it('writes the time on the dial it was told to use, in the trigger and to a screen reader', async () => {
      const screen = await render(
        <PlTimePicker locale="en-US" hour12={false} defaultValue={EVENING} defaultOpen />
      );

      await expect.element(screen.getByRole('listbox', { name: 'Hour' })).toBeInTheDocument();
      expect(document.querySelector('[role="dialog"] [aria-live]')?.textContent).toBe('21:30');
      expect(document.querySelector('[aria-haspopup="dialog"]')?.textContent).toContain('21:30');
      expect(document.querySelector('[aria-haspopup="dialog"]')?.textContent).not.toContain('PM');
    });

    it('does the same the other way round', async () => {
      await render(<PlTimePicker locale="en-GB" hour12 defaultValue={EVENING} defaultOpen />);

      await expect
        .poll(() => document.querySelector('[role="dialog"] [aria-live]')?.textContent)
        .toMatch(/^0?9:30\s?pm$/i);
    });

    it('leaves a `format` as it was written', async () => {
      const screen = await render(
        <PlTimePicker
          locale="en-US"
          hour12={false}
          format={{ timeStyle: 'short' }}
          defaultValue={EVENING}
        />
      );

      await expect.element(screen.getByRole('button')).toHaveTextContent('9:30 PM');
    });
  });

  describe('a time the columns settle on', () => {
    const pick = async (
      props: React.ComponentProps<typeof PlTimePicker>,
      column: string,
      row: string
    ) => {
      const onValueChange = vi.fn<(value: Date | null) => void>();
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultOpen onValueChange={onValueChange} {...props} />
      );

      await screen
        .getByRole('listbox', { name: column })
        .getByRole('option', { name: row, exact: true })
        .click();
      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());

      const chosen = onValueChange.mock.calls[0][0]!;

      return [chosen.getHours(), chosen.getMinutes(), chosen.getSeconds()];
    };

    it('is on the hour when the hour is the first thing chosen', async () => {
      vi.useFakeTimers({ toFake: ['Date'], now: new Date(2026, 6, 27, 14, 37, 42) });

      try {
        expect(await pick({}, 'Hour', '09')).toEqual([9, 0, 0]);
      } finally {
        vi.useRealTimers();
      }
    });

    it('moves the minutes inside a bound that falls in the chosen hour', async () => {
      expect(
        await pick(
          { value: new Date(2026, 6, 27, 11, 0), minTime: NINE_THIRTY, minuteStep: 5 },
          'Hour',
          '09'
        )
      ).toEqual([9, 30, 0]);
    });

    it('moves the hour and the minutes when the other half of the day is out of bounds', async () => {
      expect(
        await pick(
          {
            locale: 'en-US',
            value: new Date(2026, 6, 27, 9, 45),
            maxTime: new Date(2026, 6, 27, 18, 30)
          },
          'AM/PM',
          'PM'
        )
      ).toEqual([18, 30, 0]);
    });

    it('steps over a minute a rule blocks', async () => {
      expect(
        await pick(
          {
            value: new Date(2026, 6, 27, 11, 0),
            shouldDisableTime: (at, unit) => unit === 'minute' && at.getMinutes() < 10,
            minuteStep: 5
          },
          'Hour',
          '09'
        )
      ).toEqual([9, 10, 0]);
    });

    it('draws a column for a step of nothing', async () => {
      const screen = await render(<PlTimePicker locale="en-GB" defaultOpen minuteStep={0} />);

      await expect
        .poll(
          () =>
            screen.getByRole('listbox', { name: 'Minute' }).element().querySelectorAll('button')
              .length
        )
        .toBe(60);
    });
  });

  describe('now', () => {
    it('is the last row the steps have, in every column', async () => {
      vi.useFakeTimers({ toFake: ['Date'], now: new Date(2026, 6, 27, 15, 37, 42) });

      try {
        const onValueChange = vi.fn<(value: Date | null) => void>();
        const screen = await render(
          <PlTimePicker
            locale="en-US"
            defaultOpen
            showSeconds
            hourStep={2}
            minuteStep={15}
            secondStep={30}
            onValueChange={onValueChange}
          />
        );

        await screen.getByRole('button', { name: 'Now' }).click();
        await vi.waitFor(() => expect(onValueChange).toHaveBeenCalled());
        expect(onValueChange.mock.calls[0][0]).toEqual(new Date(2026, 6, 27, 14, 30, 30));
      } finally {
        vi.useRealTimers();
      }
    });

    it('cannot be chosen when a rule blocks its hour', async () => {
      const screen = await render(
        <PlTimePicker locale="en-GB" defaultOpen shouldDisableTime={(_, unit) => unit === 'hour'} />
      );

      await expect.element(screen.getByRole('button', { name: 'Now' })).toBeDisabled();
    });
  });
});
