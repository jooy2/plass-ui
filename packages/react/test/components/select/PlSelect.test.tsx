import { useState } from 'react';
import { describe, expect, it, vi } from 'vitest';
import { userEvent } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { PlSelect, type PlSelectOption, type PlSelectValue } from 'plass-ui';
import { press } from '../../support/keys';

const items: PlSelectOption[] = [
  { value: 'seoul', label: 'Seoul' },
  { value: 'lisbon', label: 'Lisbon' },
  { value: 'quito', label: 'Quito', disabled: true }
];

/** Four cities, the third unavailable, for a set to be built from. */
const cities: PlSelectOption[] = [
  { value: 'seoul', label: 'Seoul' },
  { value: 'lisbon', label: 'Lisbon' },
  { value: 'quito', label: 'Quito', disabled: true },
  { value: 'reykjavik', label: 'Reykjavík' }
];

/**
 * What a row draws to say it is chosen, read from its shape: a tick is a plain
 * glyph, a box holds a tick drawn on along its length, and a ring holds a dot.
 * `null` is a row that draws nothing.
 */
function indicatorOf(option: Element): 'check' | 'checkbox' | 'radio' | null {
  const marker = option.querySelector(':scope > [aria-hidden="true"]');

  if (!marker) {
    return null;
  }

  if (marker.querySelector('path[pathLength]')) {
    return 'checkbox';
  }

  return marker.querySelector('svg') ? 'check' : 'radio';
}

/** Every row of the open list, by what it draws. */
async function indicators(screen: Awaited<ReturnType<typeof render>>) {
  const options = await vi.waitFor(() => {
    const found = screen.getByRole('option').elements();

    expect(found.length).toBeGreaterThan(0);
    return found;
  });

  return options.map(indicatorOf);
}

describe('PlSelect', () => {
  describe('rendering', () => {
    it('renders a combobox trigger', async () => {
      const screen = await render(<PlSelect items={items} label="City" />);

      await expect.element(screen.getByRole('combobox', { name: 'City' })).toBeInTheDocument();
    });

    it('shows the placeholder while nothing is chosen', async () => {
      const screen = await render(<PlSelect items={items} placeholder="Pick a city" />);

      await expect.element(screen.getByText('Pick a city')).toBeInTheDocument();
    });

    it('shows the chosen option by its label, not its value', async () => {
      const screen = await render(<PlSelect items={items} defaultValue="seoul" />);

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Seoul');
    });

    it('renders the width samples only when it is sized by its labels', async () => {
      const narrow = await render(<PlSelect items={items} placeholder="Pick a city" />);
      const samples = narrow.container.querySelectorAll('[data-sample]');

      // Three options and the placeholder hold an inline trigger open, a line
      // each in one element.
      expect(samples).toHaveLength(1);
      expect(samples[0].getAttribute('data-sample')).toBe('Seoul\nLisbon\nQuito\nPick a city');

      const wide = await render(<PlSelect items={items} placeholder="Pick a city" fullWidth />);

      // A full-width trigger is as wide as its container, whatever it says.
      expect(wide.container.querySelectorAll('[data-sample]')).toHaveLength(0);
    });

    it('samples a label that is an element by its words, and draws none of its pictures', async () => {
      const flagged: PlSelectOption[] = [
        {
          value: 'kr',
          label: (
            <>
              <img alt="" src="data:image/gif;base64,R0lGODlhAQABAAAAACw=" /> South Korea
            </>
          )
        },
        {
          value: 'pt',
          label: (
            <>
              <img alt="" src="data:image/gif;base64,R0lGODlhAQABAAAAACw=" /> Portugal
            </>
          )
        }
      ];
      const screen = await render(
        <PlSelect items={flagged} placeholder={<em>Pick a country</em>} />
      );

      // Nothing is chosen, so the trigger shows the placeholder and no flag at
      // all: a picture in a width sample would be a request for every option.
      // The space the flag left in front of each name is not laid out, as it
      // would not be at the start of a line.
      expect(screen.container.querySelectorAll('img')).toHaveLength(0);
      expect(
        [...screen.container.querySelectorAll('[data-sample]')].map((sample) =>
          sample.getAttribute('data-sample')
        )
      ).toEqual(['South Korea\nPortugal\nPick a country']);
    });

    it('renders the label, the description and the error', async () => {
      const screen = await render(
        <PlSelect items={items} label="City" description="Where the team sits." error="Pick one." />
      );

      await expect.element(screen.getByText('Where the team sits.')).toBeInTheDocument();
      await expect.element(screen.getByText('Pick one.')).toBeInTheDocument();
    });

    it('marks the trigger invalid when there is an error', async () => {
      const screen = await render(<PlSelect items={items} error="Pick one." />);

      expect(screen.getByRole('combobox').element()).toHaveAttribute('aria-invalid', 'true');
    });

    it('marks the trigger invalid from `invalid` alone', async () => {
      const screen = await render(<PlSelect items={items} invalid />);

      expect(screen.getByRole('combobox').element()).toHaveAttribute('aria-invalid', 'true');
    });

    it('reflects a changed value on re-render', async () => {
      const screen = await render(
        <PlSelect items={items} value="seoul" onValueChange={() => {}} />
      );

      await screen.rerender(<PlSelect items={items} value="lisbon" onValueChange={() => {}} />);

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Lisbon');
    });

    it('keeps caller-supplied class names alongside its own', async () => {
      await render(<PlSelect items={items} className="my-own-class" />);

      expect(document.querySelector('.my-own-class')).not.toBeNull();
    });
  });

  describe('naming', () => {
    it('names the trigger with an `aria-label` when there is no visible label', async () => {
      const screen = await render(<PlSelect items={items} aria-label="City" />);

      await expect
        .element(screen.getByRole('combobox', { name: 'City', exact: true }))
        .toBeInTheDocument();
    });

    it("points the trigger at the caller's element with an `aria-labelledby`, over a label and an `aria-label`", async () => {
      const screen = await render(
        <>
          <span id="select-heading">Office city</span>
          <PlSelect
            items={items}
            label="City"
            aria-label="Office"
            aria-labelledby="select-heading"
          />
        </>
      );

      const trigger = screen.getByRole('combobox', { name: 'Office city', exact: true });

      await expect.element(trigger).toHaveAttribute('aria-labelledby', 'select-heading');
    });

    it("names the trigger with an `aria-label` in a visible label's place", async () => {
      const screen = await render(<PlSelect items={items} label="City" aria-label="Office city" />);

      await expect
        .element(screen.getByRole('combobox', { name: 'Office city', exact: true }))
        .toBeInTheDocument();
    });
  });

  describe('choosing', () => {
    it('opens the list and picks an option', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect items={items} placeholder="Pick" onValueChange={onValueChange} />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalledWith('lisbon'));
      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Lisbon');
    });

    it('lists every option once the popup is open', async () => {
      const screen = await render(<PlSelect items={items} placeholder="Pick" />);

      await screen.getByRole('combobox').click();

      await vi.waitFor(() => expect(screen.getByRole('option').elements()).toHaveLength(3));
    });

    it('fades the popup in and never slides it', async () => {
      const screen = await render(<PlSelect items={items} placeholder="Pick" />);

      await screen.getByRole('combobox').click();

      const popup = await vi.waitFor(() => screen.getByRole('listbox').element());

      expect(popup.className).toContain('data-[starting-style]:opacity-0');
      expect(popup.className).not.toContain('translate');
    });

    it('marks a disabled option as such', async () => {
      const screen = await render(<PlSelect items={items} placeholder="Pick" />);

      await screen.getByRole('combobox').click();

      await expect
        .element(screen.getByRole('option', { name: 'Quito' }))
        .toHaveAttribute('aria-disabled', 'true');
    });

    it('obeys `value` rather than the click when controlled', async () => {
      const screen = await render(
        <PlSelect items={items} value="seoul" onValueChange={() => {}} />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Seoul');
    });
  });

  describe('states', () => {
    it('disables the trigger', async () => {
      const screen = await render(<PlSelect items={items} disabled />);

      expect(screen.getByRole('combobox').element()).toBeDisabled();
    });

    it('keeps a read-only select focusable but unopenable', async () => {
      const screen = await render(<PlSelect items={items} readOnly defaultValue="seoul" />);
      const trigger = screen.getByRole('combobox').element() as HTMLElement;

      expect(trigger).not.toBeDisabled();

      await screen.getByRole('combobox').click();

      expect(screen.getByRole('option').query()).toBeNull();
    });

    it('does not spring open when the read-only is lifted', async () => {
      const screen = await render(<PlSelect items={items} readOnly defaultValue="seoul" />);

      // The click the lock swallowed must not be remembered: unlocking the
      // field is not the reader asking for the list. Settled before the lock
      // lifts and again after it, so the request is refused while the field is
      // still locked. A request that arrives after the lock lifts is the next
      // test.
      await screen.getByRole('combobox').click();
      await new Promise((resolve) => setTimeout(resolve, 50));

      expect(screen.getByRole('option').query()).toBeNull();

      await screen.rerender(<PlSelect items={items} defaultValue="seoul" />);
      await new Promise((resolve) => setTimeout(resolve, 50));

      expect(screen.getByRole('option', { name: 'Seoul' }).query()).toBeNull();
    });

    it('does not open for a locked press when the lock lifts before its request lands', async () => {
      // Base UI asks to open on the frame after a press, so a press made while
      // the field is locked can ask after the lock has lifted. Lifting it on
      // the press itself puts the request there in every browser, rather than
      // only when the test happens to resume before the next frame.
      function UnlockedByThePress() {
        const [locked, setLocked] = useState(true);

        return (
          <div onMouseDown={() => setLocked(false)}>
            <PlSelect items={items} readOnly={locked} defaultValue="seoul" />
          </div>
        );
      }

      const screen = await render(<UnlockedByThePress />);

      await screen.getByRole('combobox').click();
      await new Promise((resolve) => requestAnimationFrame(() => setTimeout(resolve, 50)));

      expect(screen.getByRole('combobox').element()).not.toHaveAttribute('aria-readonly');
      expect(screen.getByRole('option', { name: 'Seoul' }).query()).toBeNull();

      // Unlocked now, so the next press is a request like any other.
      await screen.getByRole('combobox').click();

      await expect.element(screen.getByRole('option', { name: 'Seoul' })).toBeInTheDocument();
    });

    it('opens again once the read-only is lifted', async () => {
      const screen = await render(<PlSelect items={items} readOnly defaultValue="seoul" />);

      await screen.getByRole('combobox').click();
      expect(screen.getByRole('option').query()).toBeNull();

      await screen.rerender(<PlSelect items={items} defaultValue="seoul" />);
      await screen.getByRole('combobox').click();

      await expect.element(screen.getByRole('option', { name: 'Seoul' })).toBeInTheDocument();
    });
  });

  describe('forms', () => {
    it('submits the chosen value under `name`', async () => {
      const onSubmit = vi.fn((event: React.FormEvent<HTMLFormElement>) => {
        event.preventDefault();
      });
      const screen = await render(
        <form onSubmit={onSubmit}>
          <PlSelect items={items} name="city" defaultValue="lisbon" />
          <button type="submit">Save</button>
        </form>
      );

      await screen.getByRole('button', { name: 'Save' }).click();

      const form = screen.getByRole('button', { name: 'Save' }).element().closest('form');

      expect(new FormData(form as HTMLFormElement).get('city')).toBe('lisbon');
    });
  });
  describe('hotKeys', () => {
    it('answers a chord pressed on the trigger', async () => {
      const clear = vi.fn();
      const screen = await render(
        <PlSelect label="City" items={items} hotKeys={{ Escape: clear }} />
      );

      press(screen.getByRole('combobox').element(), 'Escape');

      expect(clear).toHaveBeenCalledTimes(1);
    });
  });

  describe('labelPlacement', () => {
    it("puts the label in the trigger's edge when notched", async () => {
      const screen = await render(
        <PlSelect items={items} label="City" labelPlacement="notch" placeholder="Pick one" />
      );
      const trigger = screen.getByRole('combobox', { name: /City/ }).element() as HTMLElement;
      const legend = document.querySelector('legend');

      // A trigger is a `<button>` and cannot contain a fieldset, so the edge is
      // laid over it rather than drawn by it.
      expect(legend?.textContent).toBe('City');
      expect(trigger.contains(legend)).toBe(false);
      expect(trigger.style.borderColor).toBe('transparent');
    });
  });

  describe('multiple', () => {
    it('collects several values, stays open, and reports arrays in the order they were chosen', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect multiple items={cities} placeholder="Pick" onValueChange={onValueChange} />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Reykjavík' }).click();
      await screen.getByRole('option', { name: 'Seoul' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalledTimes(2));
      expect(onValueChange).toHaveBeenNthCalledWith(1, ['reykjavik']);
      expect(onValueChange).toHaveBeenNthCalledWith(2, ['reykjavik', 'seoul']);
      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
    });

    it('takes a value off on a second press, and writes the rest in the order they were chosen', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect multiple items={cities} placeholder="Pick" onValueChange={onValueChange} />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Reykjavík' }).click();
      await screen.getByRole('option', { name: 'Seoul' }).click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await expect
        .element(screen.getByRole('combobox'))
        .toHaveTextContent('Reykjavík, Seoul, Lisbon');

      await screen.getByRole('option', { name: 'Seoul' }).click();

      await vi.waitFor(() =>
        expect(onValueChange).toHaveBeenLastCalledWith(['reykjavik', 'lisbon'])
      );
      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Reykjavík, Lisbon');
    });

    it('shows the placeholder for an empty array, and the joined labels for a full one', async () => {
      const screen = await render(
        <PlSelect multiple items={cities} placeholder="Pick" value={[]} onValueChange={() => {}} />
      );

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Pick');

      await screen.rerender(
        <PlSelect
          multiple
          items={cities}
          placeholder="Pick"
          value={['lisbon', 'seoul']}
          onValueChange={() => {}}
        />
      );

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Lisbon, Seoul');
    });

    it('treats a controlled `null` as the empty set', async () => {
      const screen = await render(
        <PlSelect
          multiple
          items={cities}
          placeholder="Pick"
          value={null}
          onValueChange={() => {}}
        />
      );

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Pick');
      await screen.getByRole('combobox').click();

      await vi.waitFor(() =>
        expect(
          screen
            .getByRole('option')
            .elements()
            .map((option) => option.getAttribute('aria-selected'))
        ).toEqual(['false', 'false', 'false', 'false'])
      );
    });

    it('shows exactly the array it is given when controlled', async () => {
      const screen = await render(
        <PlSelect multiple items={cities} value={['seoul']} onValueChange={() => {}} />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Seoul');
      expect(screen.getByRole('combobox').element().textContent).not.toContain('Lisbon');
    });

    it('keeps a value no option holds, and leaves it out of the words', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect
          multiple
          items={cities}
          defaultValue={['atlantis', 'lisbon']}
          onValueChange={onValueChange}
        />
      );

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Lisbon');
      expect(screen.getByRole('combobox').element().textContent).not.toContain('atlantis');

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Seoul' }).click();

      await vi.waitFor(() =>
        expect(onValueChange).toHaveBeenCalledWith(['atlantis', 'lisbon', 'seoul'])
      );
    });

    it('draws a label that is an element in place, with the same comma between', async () => {
      const screen = await render(
        <PlSelect
          multiple
          items={[
            { value: 'kr', label: <em>Korea</em> },
            { value: 'pt', label: <em>Portugal</em> }
          ]}
          defaultValue={['pt', 'kr']}
        />
      );

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Portugal, Korea');
      expect(screen.getByRole('combobox').element().querySelectorAll('em')).toHaveLength(2);
    });

    it('writes the new labels once the options change, and keeps the values', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect
          multiple
          items={cities}
          defaultValue={['seoul', 'lisbon']}
          onValueChange={onValueChange}
        />
      );

      await screen.rerender(
        <PlSelect
          multiple
          items={[
            { value: 'seoul', label: '서울' },
            { value: 'lisbon', label: 'Lisboa' }
          ]}
          defaultValue={['seoul', 'lisbon']}
          onValueChange={onValueChange}
        />
      );

      await expect.element(screen.getByRole('combobox')).toHaveTextContent('서울, Lisboa');
      expect(onValueChange).not.toHaveBeenCalled();
    });

    it('cannot take a value off an unavailable row it already holds', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect multiple items={cities} defaultValue={['quito']} onValueChange={onValueChange} />
      );

      await screen.getByRole('combobox').click();

      const quito = screen.getByRole('option', { name: 'Quito' });

      await expect.element(quito).toHaveAttribute('aria-selected', 'true');
      await quito.click({ force: true });
      await new Promise((resolve) => setTimeout(resolve, 50));

      expect(onValueChange).not.toHaveBeenCalled();
      await expect.element(quito).toHaveAttribute('aria-selected', 'true');
    });

    it('opens on a list where nothing can be chosen when every option is unavailable', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect
          multiple
          items={cities.map((city) => ({ ...city, disabled: true }))}
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Seoul' }).click({ force: true });
      await new Promise((resolve) => setTimeout(resolve, 50));

      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
      expect(onValueChange).not.toHaveBeenCalled();
    });

    it('toggles the lit row on Enter and on Space, and stays open', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect multiple items={cities} placeholder="Pick" onValueChange={onValueChange} />
      );

      await screen.getByRole('combobox').click();
      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();

      await userEvent.keyboard('{ArrowDown}');
      await expect
        .element(screen.getByRole('option', { name: 'Seoul' }))
        .toHaveAttribute('data-highlighted');
      await userEvent.keyboard('{Enter}');
      await vi.waitFor(() => expect(onValueChange).toHaveBeenLastCalledWith(['seoul']));

      await userEvent.keyboard('{ArrowDown}');
      await expect
        .element(screen.getByRole('option', { name: 'Lisbon' }))
        .toHaveAttribute('data-highlighted');
      await userEvent.keyboard(' ');
      await vi.waitFor(() => expect(onValueChange).toHaveBeenLastCalledWith(['seoul', 'lisbon']));

      await userEvent.keyboard('{Enter}');
      await vi.waitFor(() => expect(onValueChange).toHaveBeenLastCalledWith(['seoul']));
      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
    });

    it('chooses nothing by typing on the closed trigger', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect multiple items={cities} placeholder="Pick" onValueChange={onValueChange} />
      );

      (screen.getByRole('combobox').element() as HTMLElement).focus();
      await userEvent.keyboard('l');
      await new Promise((resolve) => setTimeout(resolve, 50));

      expect(onValueChange).not.toHaveBeenCalled();
      await expect.element(screen.getByRole('combobox')).toHaveTextContent('Pick');
    });

    it('lights the first chosen row in the order of the list as it opens', async () => {
      const screen = await render(
        <PlSelect multiple items={cities} defaultValue={['reykjavik', 'lisbon']} />
      );

      (screen.getByRole('combobox').element() as HTMLElement).focus();
      await userEvent.keyboard('{Enter}');

      await expect
        .element(screen.getByRole('option', { name: 'Lisbon' }))
        .toHaveAttribute('data-highlighted');
      expect(screen.getByRole('option', { name: 'Reykjavík' }).element()).not.toHaveAttribute(
        'data-highlighted'
      );
    });

    it('submits one entry per value under `name`', async () => {
      const screen = await render(
        <form onSubmit={(event) => event.preventDefault()}>
          <PlSelect multiple items={cities} name="cities" defaultValue={['lisbon', 'seoul']} />
          <button type="submit">Save</button>
        </form>
      );

      await screen.getByRole('button', { name: 'Save' }).click();

      const form = screen.getByRole('button', { name: 'Save' }).element().closest('form');

      expect(new FormData(form as HTMLFormElement).getAll('cities')).toEqual(['lisbon', 'seoul']);
    });

    it('asks for at least one value when `required`', async () => {
      const screen = await render(
        <form onSubmit={(event) => event.preventDefault()}>
          <PlSelect multiple required items={cities} name="cities" />
        </form>
      );
      const form = screen.container.querySelector('form') as HTMLFormElement;

      expect(form.checkValidity()).toBe(false);

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Seoul' }).click();

      await vi.waitFor(() => expect(form.checkValidity()).toBe(true));
    });

    it('does not open when read-only, as a single select does not', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect
          multiple
          readOnly
          items={cities}
          defaultValue={['seoul']}
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('combobox').click();
      await new Promise((resolve) => setTimeout(resolve, 50));

      expect(screen.getByRole('option').query()).toBeNull();
      expect(onValueChange).not.toHaveBeenCalled();
    });

    it('neither opens nor takes the focus when disabled', async () => {
      const screen = await render(<PlSelect multiple disabled items={cities} />);

      expect(screen.getByRole('combobox').element()).toBeDisabled();
    });

    it('is typed by `multiple`', () => {
      // Type checks only, made by `npm run typecheck`. Nothing is rendered.
      const takesAnArray = (
        <PlSelect
          multiple
          items={cities}
          value={['seoul']}
          onValueChange={(next: PlSelectValue[]) => next.length}
        />
      );
      const refusesOne = (
        // @ts-expect-error A `multiple` select holds an array.
        <PlSelect multiple items={cities} value="seoul" />
      );
      const singleTakesOne = (
        <PlSelect
          items={cities}
          value="seoul"
          onValueChange={(next: PlSelectValue | null) => next}
        />
      );

      expect([takesAnArray, refusesOne, singleTakesOne]).toHaveLength(3);
    });
  });

  describe('closeOnSelect', () => {
    it('closes a `multiple` select after a press, and puts the focus back on the trigger', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect
          multiple
          closeOnSelect
          items={cities}
          placeholder="Pick"
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenCalledWith(['lisbon']));
      await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
      await vi.waitFor(() =>
        expect(document.activeElement).toBe(screen.getByRole('combobox').element())
      );

      // And opens again for the next one, which a stale open state would refuse.
      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Seoul' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenLastCalledWith(['lisbon', 'seoul']));
      await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
    });

    it('keeps a single select open, and moves the choice on each press', async () => {
      const onValueChange = vi.fn();
      const screen = await render(
        <PlSelect
          closeOnSelect={false}
          items={cities}
          placeholder="Pick"
          onValueChange={onValueChange}
        />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();
      await screen.getByRole('option', { name: 'Seoul' }).click();

      await vi.waitFor(() => expect(onValueChange).toHaveBeenLastCalledWith('seoul'));
      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
      await expect
        .element(screen.getByRole('option', { name: 'Seoul' }))
        .toHaveAttribute('aria-selected', 'true');
      await expect
        .element(screen.getByRole('option', { name: 'Lisbon' }))
        .toHaveAttribute('aria-selected', 'false');

      // A press on the row already chosen keeps it chosen.
      await screen.getByRole('option', { name: 'Seoul' }).click();
      await expect
        .element(screen.getByRole('option', { name: 'Seoul' }))
        .toHaveAttribute('aria-selected', 'true');

      await userEvent.keyboard('{Escape}');

      await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
    });

    describe('still closes a `multiple` select that stays open', () => {
      async function openSet() {
        const screen = await render(
          <>
            <PlSelect multiple items={cities} placeholder="Pick" />
            {/* In a corner of its own, so the open list cannot cover it. */}
            <button type="button" style={{ position: 'fixed', right: 0, bottom: 0 }}>
              Outside
            </button>
          </>
        );

        await screen.getByRole('combobox').click();
        await screen.getByRole('option', { name: 'Lisbon' }).click();
        await expect.element(screen.getByRole('listbox')).toBeInTheDocument();

        return screen;
      }

      it('on Tab', async () => {
        const screen = await openSet();

        await userEvent.keyboard('{Tab}');

        await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
      });

      it('on a press outside', async () => {
        const screen = await openSet();

        // Forced, because the open list lays its backdrop over the page and
        // the press is meant to land on whatever is there.
        await screen.getByText('Outside').click({ force: true });

        await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
      });

      it('on a press on the trigger', async () => {
        const screen = await openSet();

        await screen.getByRole('combobox').click({ force: true });

        await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
      });
    });

    it('still closes a single select by default', async () => {
      const screen = await render(<PlSelect items={cities} placeholder="Pick" />);

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
    });
  });

  describe('open', () => {
    it('starts open with `defaultOpen`', async () => {
      const screen = await render(<PlSelect items={cities} placeholder="Pick" defaultOpen />);

      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
    });

    it('reports each opening and closing, and shows what a controlled `open` says', async () => {
      const onOpenChange = vi.fn();

      function Controlled() {
        const [open, setOpen] = useState(false);

        return (
          <PlSelect
            items={cities}
            placeholder="Pick"
            open={open}
            onOpenChange={(next) => {
              onOpenChange(next);
              setOpen(next);
            }}
          />
        );
      }

      const screen = await render(<Controlled />);

      await screen.getByRole('combobox').click();
      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
      expect(onOpenChange).toHaveBeenLastCalledWith(true);

      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await vi.waitFor(() => expect(onOpenChange).toHaveBeenLastCalledWith(false));
      await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
      expect(onOpenChange).toHaveBeenCalledTimes(2);
    });

    it('stays open while a controlled `open` says so', async () => {
      const onOpenChange = vi.fn();
      const screen = await render(
        <PlSelect items={cities} placeholder="Pick" open onOpenChange={onOpenChange} />
      );

      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();

      await userEvent.keyboard('{Escape}');

      await vi.waitFor(() => expect(onOpenChange).toHaveBeenCalledWith(false));
      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
    });

    it('reports no close for a press that leaves a `multiple` list open', async () => {
      const onOpenChange = vi.fn();
      const screen = await render(
        <PlSelect multiple items={cities} placeholder="Pick" onOpenChange={onOpenChange} />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();
      await screen.getByRole('option', { name: 'Seoul' }).click();
      await userEvent.keyboard('{Enter}');

      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
      expect(onOpenChange.mock.calls).toEqual([[true]]);

      await userEvent.keyboard('{Escape}');

      await vi.waitFor(() => expect(onOpenChange.mock.calls).toEqual([[true], [false]]));
    });

    it('nor for one that `closeOnSelect` keeps from closing a single list', async () => {
      const onOpenChange = vi.fn();
      const screen = await render(
        <PlSelect
          items={cities}
          placeholder="Pick"
          closeOnSelect={false}
          onOpenChange={onOpenChange}
        />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
      expect(onOpenChange.mock.calls).toEqual([[true]]);
    });

    it('reports the close of a `multiple` list that `closeOnSelect` shuts', async () => {
      const onOpenChange = vi.fn();
      const screen = await render(
        <PlSelect
          multiple
          closeOnSelect
          items={cities}
          placeholder="Pick"
          onOpenChange={onOpenChange}
        />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Lisbon' }).click();

      await vi.waitFor(() => expect(onOpenChange.mock.calls).toEqual([[true], [false]]));
    });

    it('closes when it is made read-only, and says so', async () => {
      const onOpenChange = vi.fn();
      const screen = await render(
        <PlSelect items={cities} placeholder="Pick" onOpenChange={onOpenChange} />
      );

      await screen.getByRole('combobox').click();
      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();

      await screen.rerender(
        <PlSelect items={cities} placeholder="Pick" readOnly onOpenChange={onOpenChange} />
      );

      await vi.waitFor(() => expect(screen.getByRole('listbox').query()).toBeNull());
      expect(onOpenChange.mock.calls).toEqual([[true], [false]]);

      // And stays shut as the lock lifts.
      await screen.rerender(
        <PlSelect items={cities} placeholder="Pick" onOpenChange={onOpenChange} />
      );

      expect(screen.getByRole('listbox').query()).toBeNull();
      expect(onOpenChange.mock.calls).toEqual([[true], [false]]);
    });

    it('keeps a read-only select shut whatever `open` says, and reports nothing', async () => {
      const onOpenChange = vi.fn();
      const screen = await render(
        <PlSelect
          items={cities}
          placeholder="Pick"
          readOnly
          defaultOpen
          onOpenChange={onOpenChange}
        />
      );

      expect(screen.getByRole('listbox').query()).toBeNull();

      await screen.getByRole('combobox').click();

      expect(screen.getByRole('listbox').query()).toBeNull();
      expect(onOpenChange).not.toHaveBeenCalled();

      await screen.rerender(
        <PlSelect items={cities} placeholder="Pick" readOnly open onOpenChange={onOpenChange} />
      );

      expect(screen.getByRole('listbox').query()).toBeNull();
    });
  });

  describe('indicator', () => {
    it('ticks the chosen row only on a single select', async () => {
      const screen = await render(<PlSelect items={cities} defaultValue="lisbon" />);

      await screen.getByRole('combobox').click();

      expect(await indicators(screen)).toEqual([null, 'check', null, null]);
    });

    it('draws a box on every row of a `multiple` select', async () => {
      const screen = await render(<PlSelect multiple items={cities} defaultValue={['lisbon']} />);

      await screen.getByRole('combobox').click();

      expect(await indicators(screen)).toEqual(['checkbox', 'checkbox', 'checkbox', 'checkbox']);
    });

    it('draws a ring on every row with `indicator="radio"`', async () => {
      const screen = await render(
        <PlSelect indicator="radio" items={cities} defaultValue="lisbon" />
      );

      await screen.getByRole('combobox').click();

      expect(await indicators(screen)).toEqual(['radio', 'radio', 'radio', 'radio']);
    });

    it('ticks only the chosen rows with `indicator="check"` and `multiple`', async () => {
      const screen = await render(
        <PlSelect multiple indicator="check" items={cities} defaultValue={['seoul', 'reykjavik']} />
      );

      await screen.getByRole('combobox').click();

      expect(await indicators(screen)).toEqual(['check', null, null, 'check']);
    });

    it('refuses a box on a single select, and draws a ring', async () => {
      const screen = await render(
        <PlSelect
          items={cities}
          // @ts-expect-error A box says "any of these", and this list takes one.
          indicator="checkbox"
        />
      );

      await screen.getByRole('combobox').click();

      expect(await indicators(screen)).toEqual(['radio', 'radio', 'radio', 'radio']);
    });

    it('refuses a ring on a `multiple` select, and draws a box', async () => {
      const screen = await render(
        <PlSelect
          multiple
          items={cities}
          // @ts-expect-error A ring says "one of these", and this list takes several.
          indicator="radio"
        />
      );

      await screen.getByRole('combobox').click();

      expect(await indicators(screen)).toEqual(['checkbox', 'checkbox', 'checkbox', 'checkbox']);
    });

    it('leaves the words of a row with a box as they are when it is chosen', async () => {
      const screen = await render(<PlSelect multiple items={cities} defaultValue={['lisbon']} />);

      await screen.getByRole('combobox').click();

      const lisbon = await vi.waitFor(() =>
        screen.getByRole('option', { name: 'Lisbon' }).element()
      );

      expect(lisbon.className).not.toContain('font-semibold');
    });
  });

  describe('accessibility of a set', () => {
    it('marks the list multiselectable in `multiple` mode', async () => {
      const screen = await render(<PlSelect multiple items={cities} />);

      await screen.getByRole('combobox').click();

      await expect
        .element(screen.getByRole('listbox'))
        .toHaveAttribute('aria-multiselectable', 'true');
    });

    it('and not without it', async () => {
      const screen = await render(<PlSelect items={cities} />);

      await screen.getByRole('combobox').click();

      await expect.element(screen.getByRole('listbox')).toBeInTheDocument();
      expect(screen.getByRole('listbox').element()).not.toHaveAttribute('aria-multiselectable');
    });

    it('says which rows are chosen with `aria-selected`', async () => {
      const screen = await render(
        <PlSelect multiple items={cities} defaultValue={['seoul', 'reykjavik']} />
      );

      await screen.getByRole('combobox').click();
      await screen.getByRole('option', { name: 'Seoul' }).click();

      await vi.waitFor(() =>
        expect(
          screen
            .getByRole('option')
            .elements()
            .map((option) => option.getAttribute('aria-selected'))
        ).toEqual(['false', 'false', 'false', 'true'])
      );
    });

    it.each([
      { name: 'box', element: <PlSelect multiple items={cities} /> },
      { name: 'ring', element: <PlSelect indicator="radio" items={cities} /> }
    ])('hides the $name from assistive technology', async ({ element }) => {
      const screen = await render(element);

      await screen.getByRole('combobox').click();

      for (const option of await vi.waitFor(() => screen.getByRole('option').elements())) {
        const marker = option.querySelector(':scope > [aria-hidden="true"]');

        expect(marker).not.toBeNull();
        expect(marker?.querySelector('[role], [tabindex], input, button')).toBeNull();
      }

      // Named by the label alone, with nothing of the control read into it.
      await expect
        .element(screen.getByRole('option', { name: 'Seoul', exact: true }))
        .toBeInTheDocument();
    });
  });

  it('is described by what a caller points at as well as by its own words', async () => {
    const screen = await render(
      <>
        <p id="note">Sent to the courier</p>
        <PlSelect items={items} label="City" description="Nearest one" aria-describedby="note" />
      </>
    );

    await expect
      .element(screen.getByRole('combobox', { name: 'City' }))
      .toHaveAccessibleDescription('Sent to the courier Nearest one');
  });
});
