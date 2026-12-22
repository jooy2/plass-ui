---
title: PlCombobox
order: 5
---

# PlCombobox

<p class="plass-lede">A field you can type into and also choose from. The text filters the list, and (unless you say otherwise) it can become the value itself.</p>

<Demo src="combobox/hero" :min-height="180" />

::: fw react

```tsx
import { PlCombobox } from 'plass-ui';

<PlCombobox
  label="Framework"
  placeholder="Search…"
  items={[
    { value: 'react', label: 'React' },
    { value: 'vue', label: 'Vue' }
  ]}
/>;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlCombobox<String>(
  label: const Text('Framework'),
  placeholder: 'Search…',
  value: framework,
  onChanged: (String? next) => setState(() => framework = next),
  options: const <PlComboboxOption<String>>[
    PlComboboxOption<String>(value: 'react', label: 'React'),
    PlComboboxOption<String>(value: 'vue', label: 'Vue'),
  ],
);
```

The list lifts itself out of the tree, so a combobox needs an `Overlay` above it, `WidgetsApp` with a navigator and `MaterialApp` both provide one.

:::

## Props

<PropsTable name="PlCombobox" />

::: fw react

Every native `<div>` attribute passes straight through to the field wrapper, except `id`, `aria-label`, `aria-labelledby` and `aria-describedby`, which go to the input. `color` is excluded because it collides with the `color` in the table above, `defaultValue` because the combobox spells it as a value rather than a DOM attribute, and `children` because the options are `items`.

A `className` lands on the stack that holds the label, the control and the two lines under it. `classNames` reaches the four parts inside it: `label`, `control`, the field's shell, chips and all, `description` and `error`.

`onValueChange`, `onInputValueChange` and `onOpenChange` each receive Base UI's event details as their second argument, typed `PlComboboxChangeEventDetails`. Its `reason` says what caused the change, such as `'item-press'`, `'chip-remove-press'`, `'clear-press'` or `'escape-key'`, and `cancel()` turns the change away, so the field keeps what it held.

:::

::: fw flutter

The combobox is generic in its value's type (`PlCombobox<String>`, `PlCombobox<Tag>`), and it is **controlled**, like every other input in the package. Holding a set is a second constructor, `PlCombobox.multiple`, which takes a `List<T>` as `value` and reports one: one widget with a `multiple` flag would have to hold both shapes of value and neither would be typed.

`onCreate` is what React spells as `allowCustom`, and it is a callback rather than a flag for a reason React does not have: there a value is always a `string` or a `number`, so the field can build one out of the query on its own. Here it is a `T`, and only the caller knows how to make one, so the permission and the recipe are the same parameter. For a `PlCombobox<String>` that is `(String query) => query`.

:::

### PlComboboxOption

<PropsTable name="PlComboboxOption" />

What the shared axes (`variant` `size` `color` `density` `elevation`) mean across the library is in [prop conventions](../../design/prop-conventions).

## Built on PlTextField

To the pixel, and so is [`PlSelect`](./select)'s trigger. The three have to be indistinguishable in a form or the form looks assembled rather than designed, which is why the shell lives in `internal/styles` and not in any one of them.

What is different is what the text does. On a select the text is the value; here it filters the list, and it can become the value.

## Examples

### Choosing and typing

A [`PlSelect`](./select) is for a closed set you pick from. This is for a set you _search_, and (with `allowCustom` on, which is the default) one you can add to.

The typed text is offered as its own row at the end of the list, so committing it is a choice the user makes rather than something that happens to them on blur. Turn `allowCustom` off for a field whose values really are a closed set; you then have a searchable select.

<Demo src="combobox/custom" :min-height="260">

::: fw react

<<< @/.vitepress/demos/combobox/custom.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/custom.dart

:::

</Demo>

### multiple

The chosen values become [`PlChip`](../display/chip)s inside the field, and the input goes on filtering after each one. A chosen row taken again is taken back out.

::: fw react

A row taken from a filtered list closes the list and empties the text, which is how the primitive underneath behaves. A row taken with nothing typed leaves the list open for the next one.

:::

::: fw flutter

The list stays open after every row and the text empties, so a set of tags is built without the list ever closing.

:::

The field then has no fixed height, the chips wrap, so its padding is `(control height − chip height) / 2` instead, which makes a one-row combobox exactly as tall as the field beside it.

<Demo src="combobox/multiple" :min-height="180">

::: fw react

<<< @/.vitepress/demos/combobox/multiple.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/multiple.dart

:::

</Demo>

### filter · autoHighlight

A list a server has already searched can hold rows whose labels do not contain the query, such as a city found by its English name and labelled in its own language. The default filter would hide them again. <Fw react="filter={null}" flutter="filter: (_, _) => true" code /> keeps every row as given, and a function of your own decides which rows a query keeps.

By default the first row lights up as the query changes, and in a list that is still empty at that moment, the first of the rows that arrive is lit as they do, so <kbd>Enter</kbd> takes it. <Fw react='autoHighlight="always"' flutter="PlComboboxHighlight.always" code /> also lights the first row whenever the open list has rows and none is lit, as when it opens with nothing typed.

A chosen value keeps the label it was last listed with, so its chip, or the text of a single field, still reads right once a later query's rows leave it out.

::: fw flutter

`filter` is a function here and has no `null` of its own, because in Dart a parameter left out and one passed `null` are the same thing. `autoHighlight` is a `PlComboboxHighlight` of `none`, `query` or `always`, since Dart has no union type for `boolean | 'always'`.

:::

<Demo src="combobox/search" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/search.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/search.dart

:::

</Demo>

### content

An option's `content` is drawn in its row in place of the label: a picture, a glyph, a second piece of text. The label is still what the filter reads, what the input shows once the row is taken and what the chip says.

A screen reader reads the content's text for the row, so keep the label's words in it, and hide a picture that only repeats them.

<Demo src="combobox/content" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/content.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/content.dart

:::

</Demo>

### size

The same height ladder as every other control. With `multiple` the number is a minimum rather than a height, for the reason above.

<Demo src="combobox/sizes" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/sizes.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/sizes.dart

:::

</Demo>

### readOnly · disabled · error

`error` also turns the combobox invalid, which re-points the whole colour family at `danger`, the edge, the ring, the caret and the message turn over together. `invalid` does the same without a message.

A `readOnly` combobox keeps its value and its focus but cannot be typed into, and its chips lose their ×. Its list still opens to be looked through, and choosing a row there changes nothing. A `disabled` one leaves the tab order.

An option may be `disabled` on its own: it stays in the list, because an option that vanishes when it cannot be picked is an option the reader will look for.

<Demo src="combobox/states" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/states.dart

:::

</Demo>

### Controlled

Pass `value` with `onValueChange`. The value is a `string` or a `number`, an array of them with `multiple`, and never an object: a combobox is a form control, and its value is what the form submits. Keep the identifier here and look the object up on the other side.

## Accessibility

::: fw react

- Base UI renders the `combobox`/`listbox` pair, keeps `aria-expanded` and `aria-activedescendant` in step, and owns the filtering and its collator.
- `label`, `description` and `error` are wired to the input by Base UI's Field, so no `htmlFor` is needed. Without a visible `label`, give the combobox an `aria-label`. Beside a visible `label`, an `aria-label` names the input in its place, and an `aria-labelledby` outranks both.
- Include the visible label's words in an `aria-label`, so a reader who says them to a voice-control tool still reaches the combobox.
- The keyboard is the primitive's: <kbd>↑</kbd> <kbd>↓</kbd> move through the list, <kbd>Enter</kbd> takes the highlighted row and <kbd>Esc</kbd> closes. With `multiple`, <kbd>←</kbd> <kbd>→</kbd> walk the chips and <kbd>Backspace</kbd> removes one.
- With no row lit, <kbd>Enter</kbd> closes the list and lets a form round the field be sent. On a list with no rows at all, still waiting for them or matching nothing, it does nothing: the list stays open, the query stays in the input, and the form is not sent.
- With the list closed, <kbd>Esc</kbd> leaves the value alone and goes on to whatever the field sits in, such as a modal. With `clearOnEscape` it empties a field that holds a value instead. Emptying the text of a single-value field empties its value as well.
- The first match lights up as you type, so <kbd>Enter</kbd> commits without an arrow key first. That is also what makes the "add this" row reachable from the keyboard at all: a value the list does not have is the only match there is. So do the first of the rows that arrive after the query changed. `autoHighlight="always"` also lights the first row whenever the list has rows and none is lit, and `autoHighlight={false}` lights none.
- The "add this" row is a **real option**, not a special case in the key handling, so a click, <kbd>Enter</kbd> and the arrow keys all reach it the way every other row is reached.
- Rows light on `data-highlighted` rather than on `:hover`, so the pointer and the arrow keys illuminate the same row.
- Each chip's × is named after its chip (`Remove Seoul`, not `Remove`), because a screen reader reading a row of six identical buttons has told the reader nothing. Removing a chip with its × moves the focus to the input.
- The clear × is drawn at the size of the text, and a press anywhere in a 24px square around it reaches it, which is the minimum target size in WCAG 2.5.8. The chevron keeps the size it is drawn at, and a press on the input opens the list as well.
- With `name`, Base UI renders the hidden input that makes the value part of a native form submission.
- The popup is portalled to the end of `<body>` and its positioner carries `.plass-portal`, which is where a host that scopes a CSS reset can hang the same reset.

:::

::: fw flutter

- The field is announced as a text field that says whether its list is open. Each row is announced as one of a mutually exclusive set, taken or not.
- Include the visible label's words in a `semanticLabel`, so a reader who says them to a voice-control tool still reaches the combobox.
- **The keys stay on the field**, and so does focus: <kbd>↑</kbd> <kbd>↓</kbd> move the highlight, <kbd>Enter</kbd> takes the highlighted row, or closes the list when no row is lit and leaves a list with no rows open with the query in it, and <kbd>Escape</kbd> or the system back closes without taking one. The list is the field's list, not a second place to be.
- Under `NavigationMode.directional`, a remote's D-pad, a closed list does not open on <kbd>↑</kbd> or <kbd>↓</kbd>: the arrows move the focus on to the next control that way, and <kbd>Enter</kbd> or the remote's Select opens the list. An open list keeps the arrows.
- With the list closed, <kbd>Escape</kbd> leaves the value alone and goes on to whatever the field sits in, such as a modal. With `clearOnEscape` it empties a field that holds a value instead. Emptying the text of a single-value field empties its value as well.
- The first match lights up as the query changes, so <kbd>Enter</kbd> commits without an arrow key first, which is also what makes the create row reachable from the keyboard at all. Emptying the text leaves the light where it was, or with `multiple` puts it on the first chosen row down the list. So does the first of the options that arrive after the query changed. `PlComboboxHighlight.always` also lights the first row whenever the list has rows and none is lit, and `PlComboboxHighlight.none` lights none.
- The highlight is one number rather than a hover state per row, which is what makes the pointer and the arrow keys light the same row. The pointer lights a row only by moving onto it, so a row the keys scroll under a resting pointer leaves the light where the keys put it. The pointer leaving a row puts its light out.
- The list opens with the chosen row lit, or with `multiple` the first chosen row down the list, and a row just taken, or taken back out, stays lit. With nothing chosen, <kbd>↓</kbd> opens the list on the first row that can be taken, <kbd>↑</kbd> on the last one, and a press opens it with no row lit.
- A row that cannot be taken stays in the list and is announced as unavailable. The highlight stops on it like any other row, and <kbd>Enter</kbd> there takes nothing.
- Each chip's × is named after its chip. Removing a chip with its × moves the focus to the field.
- With `multiple`, the chips and their ×s are out of the Tab order, as Base UI's are. <kbd>←</kbd> at the start of the text goes to the last chip, the arrows along the row walk the chips and go back to the text past either end, and <kbd>Backspace</kbd> or <kbd>Delete</kbd> on a chip takes it off and moves to the chip in its place. <kbd>Backspace</kbd> in an empty field takes the last chip off. Each chip says whether the field is disabled or read-only.
- The clear × is drawn at the size of the text, and a press anywhere in a 24px square around it reaches it, which is the minimum target size in WCAG 2.5.8. The chevron keeps the size it is drawn at, and a press on the field opens the list as well.
- Nothing is committed when the list closes or focus leaves: the query goes back to being the value, so the list opens on every row again, and a value the list does not have is only ever taken by taking its row.
- Under `NavigationMode.directional`, <kbd>←</kbd> and <kbd>→</kbd> leave the field once the caret is at the start or the end of the text.

:::

## Differences from the React build

| React | Flutter | Why |
| --- | --- | --- |
| `items` | `options` | The word the rest of the package uses for a list of choices. |
| a value of `string \| number` | a generic `T` | Nothing is submitted here, so the value can be the thing itself and the type checker can hold you to it. |
| `multiple` as a prop | `PlCombobox.multiple`, a second constructor | One widget with a flag would have to hold both shapes of value, and neither would be typed. |
| `allowCustom` (a `boolean`, on by default) | `onCreate` (a `T Function(String)`) | A `T` cannot be built out of a query by the field. The permission and the recipe are the same parameter. |
| `filter={null}` | `filter: (_, _) => true` | A Dart parameter left out and one passed `null` are the same thing. |
| `autoHighlight` of `boolean \| 'always'` | `autoHighlight` of `PlComboboxHighlight` | Dart has no union type. |
| `label` of `ReactNode`, filtering by Base UI's collator | a `Widget`, filtering by a case-folded `contains` | The label is still a `String`, for the same reason: the filter reads it and it is written into a field. |
| the hidden input, `name`, `required` | — | There is no native form submission to be part of. |
| the start adornment read before the input | adornments read after the field | The field is one node, holding its name, its text and the shell the adornments sit in, so a screen reader reaches the field in one step. An adornment inside it is a child of that node, and Flutter reads a node before its children. |
| `aria-label` | `semanticLabel` | Flutter's name. |
| `className`, `style`, native attributes | — | There is no class list and no style attribute to pass through. |
| event details as the second argument of `onValueChange`, `onInputValueChange` and `onOpenChange` | — | They are Base UI's, and the Flutter field is not built on Base UI. Its callbacks are a plain `ValueChanged`. |
