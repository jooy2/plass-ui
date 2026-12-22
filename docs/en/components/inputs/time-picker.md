---
title: PlTimePicker
order: 14
---

# PlTimePicker

<p class="plass-lede">A time of day, chosen from columns. Columns because they are the shape that answers what a time picker is actually asked.</p>

<Demo src="time-picker/hero" :min-height="200" />

::: fw react

```tsx
import { PlTimePicker } from 'plass-ui';

<PlTimePicker label="Doors" placeholder="Pick a time" minuteStep={15} />;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlTimePicker(
  label: const Text('Doors'),
  minuteStep: 15,
  value: doors,
  onChanged: (DateTime? next) => setState(() => doors = next),
);
```

The columns lift themselves out of the tree, so a picker needs an `Overlay` above it.

:::

## Props

<PropsTable name="PlTimePicker" />

::: fw react

Every native `<div>` attribute passes straight through to the field wrapper, except `id`, `aria-label`, `aria-labelledby` and `aria-describedby`, which go to the trigger. `color` is excluded because it collides with the `color` in the table above, `defaultValue` because the picker spells it as a value rather than a DOM attribute, and `children` because the columns are the component.

A `className` lands on the stack that holds the label, the control and the two lines under it. `classNames` reaches the four parts inside it: `label`, `control` (the trigger) `description` and `error`.

:::

::: fw flutter

The picker is **controlled**: `value` with `onChanged`, and `null` is a picker with nothing chosen.

:::

::: fw react

Everything a [`PlDatePicker`](./date-picker) says about `locale` and the absence of a date library holds here too. `Intl` is what decides whether the clock is on a 12-hour dial and what AM and PM are called.

:::

::: fw flutter

Everything a [`PlDatePicker`](./date-picker) says about the absence of a date library holds here too. What differs is that nothing decides the dial for you: `hour12` is a plain `false` by default, and the words it uses when it is on are `PlDateNames.am` and `.pm`.

:::

## Columns, not a dial

"Half past nine" is two glances at two columns. "Any time at all, on the hour" is a column you never touch. A clock face is prettier, needs a `transform` to read, and answers neither question faster, and this library does not put a `transform` on a control.

The chosen row in each column is scrolled into view once, on open. That is not decoration: a column of sixty minutes that opens at `00` while the value is `45` has hidden its own answer.

## The bounds

This is the detail that separates a working time picker from a frustrating one. A bound is checked against the **span a row stands for**, not against one instant inside it.

With a `minTime` of 09:30, the hour `9` covers 09:00:00–09:59:59, which overlaps what is allowed, so it stays available, and the minute column is where `00` through `25` grey out. Comparing the whole candidate instead hides the 9 and makes half past nine unreachable.

Choosing that `9` with the minutes at `00` gives 09:30. Every column under the one that was pressed moves to its nearest row that can be chosen, when the row it is on cannot be, so what the picker hands back is always inside the bounds and never a time `shouldDisableTime` blocks.

## The value

Not a string and not a number of minutes. Everything else in this library that carries a moment is a `Date`, and a bare time has nowhere to record that it crossed a daylight-saving boundary. `referenceDate` is the day a bare time is written onto, its own clock is not read, and it is held still for as long as the picker is mounted. A popup left open across midnight must not quietly move the value onto a new day.

## Examples

### hour12

::: fw react

Taken from the `locale` unless you say otherwise.

:::

::: fw flutter

`false` unless you say otherwise: there is no `Intl` to ask what this region does.

:::

A 12-hour dial reads `12, 1, 2 … 11` rather than `0, 1, 2`, and gains an AM/PM column; a 24-hour one runs `00` to `23` and has none. The trigger writes the time on the same dial, and so does the sentence a screen reader is told<Fw react=", unless a `format` says how the trigger writes it" flutter=", unless a `formatValue` says how the trigger writes it" />.

<Demo src="time-picker/dials" :min-height="160">

::: fw react

<<< @/.vitepress/demos/time-picker/dials.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/time_picker/dials.dart

:::

</Demo>

### The step intervals

`hourStep`, `minuteStep` and `secondStep` decide how far apart the rows are. A booking that only takes quarter hours should say so with `minuteStep={15}` rather than by rejecting 09:07 after the fact. **Now** takes the row that has already begun in each column, so at 09:44 on a clock of quarter hours it gives 09:30, and never a time still to come.

<Demo src="time-picker/steps" :min-height="160">

::: fw react

<<< @/.vitepress/demos/time-picker/steps.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/time_picker/steps.dart

:::

</Demo>

### minTime · maxTime · shouldDisableTime

`minTime` and `maxTime` read the clock only. The day on them is ignored. `shouldDisableTime` is called once per row per column with the instant that row would produce and the column it is in, so a rule may be as coarse as "no afternoons" or as fine as one minute.

<Demo src="time-picker/bounds" :min-height="160">

::: fw react

<<< @/.vitepress/demos/time-picker/bounds.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/time_picker/bounds.dart

:::

</Demo>

### closeOnSelect

`false` here, and `true` on a [`PlDatePicker`](./date-picker). A day is one answer; a time is two, and closing after the first would make choosing 9:30 a matter of opening the popup twice.

Because the popup stays up while the columns are being read, there has to be something to press that means _that is the one_, so the footer carries a **Done**. Turning `closeOnSelect` on takes it away, since there is then nothing for it to do.

### readOnly · disabled · error

<Demo src="time-picker/states" :min-height="160">

::: fw react

<<< @/.vitepress/demos/time-picker/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/time_picker/states.dart

:::

</Demo>

## Accessibility

- Each column is named after the unit it holds, and each row says whether it is the chosen one.
- A blocked row stays in its column and is announced as unavailable rather than being removed.
- Each column is one tab stop, on its chosen row or on its first row that can be chosen. <kbd>↑</kbd> and <kbd>↓</kbd> choose the next row that can be chosen and take the focus with them, and <kbd>Home</kbd> and <kbd>End</kbd> go to the ends of the column.
- With `clearable`, the × is a tab stop of its own after the trigger. Clearing the value from it hands the focus back to the trigger, so the reader stays on the field they emptied.

::: fw react

- An `aria-label` names the trigger in place of a visible `label`, and an `aria-labelledby` outranks both. The time the trigger holds is read after either.
- Include the visible label's words in an `aria-label`, so a reader who says them to a voice-control tool still reaches the picker.
- Each column is a `role="listbox"`, and each row an `option` carrying `aria-selected`; a blocked one carries `aria-disabled` rather than the attribute.
- Three unlabelled lists of numbers say nothing to a reader who is not looking at them, so a polite live region beside the columns reads the whole time back as one sentence whenever it changes.
- The chosen row in each column is brought into view **inside its own column**, by setting `scrollTop` rather than calling `scrollIntoView`, which walks every scrollable ancestor up to the document and, on the frame the popup opens, would scroll the page to the top to reveal a row that is about to move anyway.
- The trigger is held open at the width of the longest time it could show. Those samples are `aria-hidden` and drawn as generated content.
- With `name`, a hidden input carries the value as a local `HH:MM`, the shape `<input type="time">` submits, so a server that already parses those needs no new code.

:::

::: fw flutter

- Each column is a semantics container named after its unit, and each row is announced with the whole of what it means, `14 Hour`, not `14`.
- The trigger carries the time as its semantic **value** rather than folding it into its label.
- Include the visible label's words in a `semanticLabel`, so a reader who says them to a voice-control tool still reaches the picker.
- The live region beside the columns reads the whole time back whenever it changes.

:::

::: fw flutter

## Differences from the React build

| React | Flutter | Why |
| --- | --- | --- |
| `hour12` defaults to the locale's dial | it defaults to `false` | There is no `Intl` here to ask. `PlDateNames.am` / `.pm` supply the words. |
| `format: Intl.DateTimeFormatOptions` | `formatValue: String Function(DateTime)` | The same trade [`PlDatePicker`](./date-picker) explains. |
| `role="listbox"` and `option` | a named semantics container and rows that say what they mean | Flutter names the state on the node itself. |
| the hidden input, `name` | — | There is no native form submission to be part of. |
| `aria-label` | `semanticLabel` | Flutter's name. |
| `className`, `style`, native attributes | — | There is no class list and no style attribute to pass through. |

:::
