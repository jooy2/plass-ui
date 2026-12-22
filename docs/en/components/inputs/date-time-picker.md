---
title: PlDateTimePicker
order: 15
---

# PlDateTimePicker

<p class="plass-lede">A day and a time, in one popup. Not a date picker that grew a clock, and not a time picker that grew a calendar. The two panels are the same height on purpose.</p>

<Demo src="date-time-picker/hero" :min-height="200" />

::: fw react

```tsx
import { PlDateTimePicker } from 'plass-ui';

<PlDateTimePicker label="Starts" placeholder="Pick a moment" minDate={new Date()} />;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlDateTimePicker(
  label: const Text('Starts'),
  minDate: DateTime.now(),
  value: starts,
  onChanged: (DateTime? next) => setState(() => starts = next),
);
```

The panels lift themselves out of the tree, so a picker needs an `Overlay` above it.

:::

## Props

<PropsTable name="PlDateTimePicker" />

::: fw react

Every native `<div>` attribute passes straight through to the field wrapper, except `id`, `aria-label`, `aria-labelledby` and `aria-describedby`, which go to the trigger. `color` is excluded because it collides with the `color` in the table above, `defaultValue` because the picker spells it as a value rather than a DOM attribute, and `children` because the panels are the component.

A `className` lands on the stack that holds the label, the control and the two lines under it. `classNames` reaches the four parts inside it: `label`, `control` (the trigger) `description` and `error`.

:::

::: fw flutter

The picker is **controlled**: `value` with `onChanged`, and `null` is a picker with nothing chosen.

:::

The calendar is [`PlDatePicker`](./date-picker)'s and the columns are [`PlTimePicker`](./time-picker)'s, both unchanged: everything those two pages say about the words, the header, the columns and the absence of a date library holds here.

## One popup

The calendar's grid is seven rows counting its header. The clock's columns are seven of the same cell. They read the same cell ladder for exactly that reason, so the popup is one rectangle rather than two of different sizes pushed together, and switching the calendar to its month or year view does not change that.

## The bounds

`minDate` and `maxDate` are read at **full precision**, which is the one place this parts company with [`PlDatePicker`](./date-picker). There, a bound is about which days exist and the time of day on it is ignored. Here, a minimum of 09:30 on the 27th leaves the 27th selectable in the calendar and greys out the morning in the clock.

Picking that day keeps the clock that was already set, and moves it into the bounds when it falls outside them. With 08:00 set, or nothing set yet, picking the 27th gives 09:30. A bound between two whole minutes is rounded inward, so 09:30:15 gives 09:31, or the next whole second when `showSeconds` is on. Choosing an hour in the clock does the same with the minutes.

That is the behaviour a "not before now" rule actually needs, and a day-granular check cannot give it: it would either block the whole of today or allow this morning.

<Demo src="date-time-picker/precision" :min-height="200">

::: fw react

<<< @/.vitepress/demos/date-time-picker/precision.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/date_time_picker/precision.dart

:::

</Demo>

## Examples

### Choosing in either order

Picking a day changes the day and leaves the clock alone; picking an hour changes the clock and leaves the day alone. A picker that reset the time to midnight every time the date was corrected would make choosing a moment an ordered task, and nobody reads a popup in the order it was written.

With no day chosen yet the clock writes onto today, and picking a day afterwards keeps whatever time was set.

`closeOnSelect` is `false` here for the same reason: a moment is two answers, so the footer carries a **Done**.

### The step intervals

`hourStep`, `minuteStep` and `secondStep` are [`PlTimePicker`](./time-picker)'s, unchanged.

<Demo src="date-time-picker/steps" :min-height="200">

::: fw react

<<< @/.vitepress/demos/date-time-picker/steps.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/date_time_picker/steps.dart

:::

</Demo>

### Names and labels

::: fw react

One `locale` tag decides the month and weekday names, the order of the header's two buttons, whether the clock is on a 12-hour dial, what AM and PM are called, and how the trigger writes the whole moment.

:::

::: fw flutter

One `names` object carries the month and weekday names, the order of the header's two buttons and what AM and PM are called; `hour12` and `formatValue` are the two the framework cannot decide for you. See [`PlDatePicker`](./date-picker) for why.

:::

<Demo src="date-time-picker/locales" :min-height="220">

<<< @/.vitepress/demos/date-time-picker/locales.tsx

</Demo>

### readOnly · disabled · error

<Demo src="date-time-picker/states" :min-height="240">

::: fw react

<<< @/.vitepress/demos/date-time-picker/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/date_time_picker/states.dart

:::

</Demo>

## Accessibility

- The calendar is [`PlDatePicker`](./date-picker)'s in full (one roving tab stop, full dates as accessible names), and the columns are [`PlTimePicker`](./time-picker)'s, including the live region that reads the time back as one sentence.
- The trigger wears the **calendar glyph alone**, not both: a control cannot say two things at once, and the date is the part a reader scans for.
- A day or a row of the clock blocked by a full-precision bound stays where it is and is announced as unavailable. The arrow keys still land on a blocked day, and pass over a blocked row to the next one that can be chosen.
- With `clearable`, the × is a tab stop of its own after the trigger. Clearing the value from it hands the focus back to the trigger, so the reader stays on the field they emptied.

::: fw react

- An `aria-label` names the trigger in place of a visible `label`, and an `aria-labelledby` outranks both. The day and time the trigger holds are read after either.
- Include the visible label's words in an `aria-label`, so a reader who says them to a voice-control tool still reaches the picker.
- A blocked day and a blocked row both carry `aria-disabled` rather than the `disabled` attribute.
- With `name`, a hidden input carries the value as a local `YYYY-MM-DDTHH:MM`, the shape `<input type="datetime-local">` submits. Never `toISOString()`: a picker in Seoul would submit a different day.

:::

::: fw flutter

- Include the visible label's words in a `semanticLabel`, so a reader who says them to a voice-control tool still reaches the picker.

:::

::: fw flutter

## Differences from the React build

| React | Flutter | Why |
| --- | --- | --- |
| `locale` / `format` / a locale-decided `hour12` | `names` / `formatValue` / `hour12: false` | The same trade [`PlDatePicker`](./date-picker) and [`PlTimePicker`](./time-picker) explain: there is no `Intl` in the framework. |
| `value` / `defaultValue` / `onValueChange` | `value` / `onChanged` | Flutter's own controls are controlled. |
| the hidden input, `name` | — | There is no native form submission to be part of. |
| `aria-label` | `semanticLabel` | Flutter's name. |
| `className`, `style`, native attributes | — | There is no class list and no style attribute to pass through. |

:::
