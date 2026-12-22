---
title: PlFilePicker
order: 9
---

# PlFilePicker

<p class="plass-lede">A box files are chosen into. It checks what arrives against <code>accept</code>, <code>maxSize</code> and <code>maxFiles</code>, and tells you about everything it turned away.</p>

<Demo src="file-picker/hero" :min-height="260" />

::: fw react

```tsx
import { PlFilePicker } from 'plass-ui';

<PlFilePicker label="Attachments" multiple maxFiles={4} value={files} onFilesChange={setFiles} />;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlFilePicker(
  label: const Text('Attachments'),
  multiple: true,
  maxFiles: 4,
  value: files,
  onBrowse: () async => myPickerPlugin.pick(),
  onFilesChanged: (List<PlFile> next) => setState(() => files = next),
);
```

**The picker does not pick.** This package has no dependencies, and reaching the file system is a plugin's job in every Flutter app that does it, so `onBrowse` is where the app's own picker runs. What the component owns is everything after that: the rules, the list, the removal, and the box itself.

:::

## Props

<PropsTable name="PlFilePicker" />

::: fw react

Every native `<div>` attribute passes straight through to the wrapper, except `aria-label`, `aria-labelledby` and `aria-describedby`, which go to the browse button. `color`, `defaultValue`, `title` and `children` are excluded because all four are Plass props here.

The wrapper is also the drop area: a file let go anywhere over the field, its label and its messages included, lands in the picker, and a drag event dispatched on the element a `data-testid` finds reaches it. `onDragEnter`, `onDragOver`, `onDragLeave` and `onDrop` still reach the caller, after the picker has handled the event.

A file let go a few pixels beside the box is the browser's, which opens it in place of the page or downloads it. `preventDocumentDrop` stops that while the picker is mounted and usable: the rest of the page shows the no-drop pointer to a dragged file, and nothing is dropped there. A drop target that takes files itself is left alone.

`formatFileSize` is exported alongside the component, so a caller writing their own list can print sizes in the same units.

:::

::: fw flutter

**Controlled**: `value` and `onFilesChanged` are how a picker is driven, always.

### PlFile

<PropsTable name="PlFile" />

A `PlFile` is deliberately **not** a `dart:io` `File` and not an abstraction over one. What the box draws is a name and a size, and what its rules read is a name, a size and a kind, so that is what it asks for; `source` carries the app's own object through untouched, so the caller gets it back on the other side.

`readableSize` prints `1.4 MB` in the units a person reading a file list expects, and `matches` is the `accept` check, so a caller writing their own list can use both.

:::

What the shared axes (`variant` `size` `color` `density` `elevation`) mean across the library is in [prop conventions](../../design/prop-conventions).

## Examples

### variant

All three take a **dashed** edge, and it is the one place the library draws a line that is not solid. It is not decoration: a dashed rectangle is the established sign for "this area accepts a drop", and a dropzone that looks like a `PlCard` is a `PlCard` nobody tries to drop on.

The edge is neutral at rest and takes the colour family only once the pointer is on it. The same arrangement a `glass` `PlButton` has.

<Demo src="file-picker/variants" :min-height="200">

::: fw react

<<< @/.vitepress/demos/file-picker/variants.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/variants.dart

:::

</Demo>

### accept · maxSize · maxFiles

<Fw react="`accept` is set on the input, and applied to drops as well. The browser enforces the attribute on its own dialog and on nothing else, so a dropzone that only sets it accepts anything the moment a file arrives by drag." flutter="`accept` is applied to whatever `onBrowse` hands back, whether or not the plugin that found it was told the same thing. A rule the component states and does not enforce is not a rule." />

`maxFiles` is counted against what is already held rather than against one drop. The difference between "you may drop five files" and "you may end up with five files", and only the second is what the prop means.

The box says why files were turned away, one line per reason, counted. `showRejections={false}` turns that off for an app that says the same thing somewhere of its own. The message is not the field's `error`: what was turned away never reached the value, so the value is not wrong and nothing is marked invalid.

<Fw react="onReject" flutter="onRejected" code /> is the other half, and it fires either way. It is what an app wires to log the refusal, to say more than the component can, or to retry.

<Demo src="file-picker/rejections" :min-height="280">

::: fw react

<<< @/.vitepress/demos/file-picker/rejections.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/rejections.dart

:::

</Demo>

### <Fw react="onAdd" flutter="onAdded" />

<Fw react="onAdd" flutter="onAdded" code /> is called once per batch, after <Fw react="onReject" flutter="onRejected" code /> and <Fw react="onFilesChange" flutter="onFilesChanged" code />, with what the batch kept and what it turned away together. A rule that needs both halves belongs here, such as an error that only appears when nothing in a batch could be used.

::: fw react

A batch is one drop or one pick from the dialog, and `source` says which. A drag that carried no file, and a removal, call nothing.

:::

::: fw flutter

A batch is one pick that `onBrowse` hands back, as a `PlFileBatch`. A pick that found nothing, and a removal, call nothing.

:::

<Demo src="file-picker/batch" :min-height="240">

::: fw react

<<< @/.vitepress/demos/file-picker/batch.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/batch.dart

:::

</Demo>

### One file at a time

Without `multiple` the box holds exactly one file, and a new one replaces it rather than being turned away for `count`. That is what an avatar picker wants.

<Demo src="file-picker/single" :min-height="240">

::: fw react

<<< @/.vitepress/demos/file-picker/single.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/single.dart

:::

</Demo>

### size

Moves the box's padding and the text inside it. The padding has its own ladder rather than the sheet's, because a dropzone is sized by the gesture it has to catch: a target the height of one line of text is a target you miss.

<Demo src="file-picker/sizes" :min-height="420">

::: fw react

<<< @/.vitepress/demos/file-picker/sizes.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/sizes.dart

:::

</Demo>

### disabled · error

<Demo src="file-picker/states" :min-height="220">

::: fw react

<<< @/.vitepress/demos/file-picker/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/states.dart

:::

</Demo>

## Accessibility

::: fw react

- The pressable area is a real `<button>`, so it is in the tab order and answers <kbd>Enter</kbd> and <kbd>Space</kbd>. Drag-and-drop is an addition to that, never the only way in.
- The button is named by `label` first and by its own `title` and `hint` after, so two pickers on one screen are not read out the same. An `aria-label` takes the label's place in that name, visible `label` or not, and an `aria-labelledby` outranks both.
- Include the visible label's words in an `aria-label`, so a reader who says them to a voice-control tool still reaches the picker.
- The `<input type="file">` stays in the DOM, clipped off-screen rather than `display: none`. The latter is unfocusable in some browsers and would take the input out of native form validation.
- The input holds the list as it is shown, so a form with `name` submits the dropped files and not the removed or rejected ones.
- `description` and `error` are wired to the button with `aria-describedby`; the error also sets `aria-invalid`.
- Why files were turned away is a `role="status"`, so it is read after whatever the reader was already being told rather than cutting in. It sets no `aria-invalid`: what was rejected never reached the value.
- The file list is a real `<ul>` outside the browse button, because a remove button cannot be nested inside another button. It is still inside the drop area, so a file let go over the list lands in the picker rather than in the page.
- Each remove button carries an accessible name that includes the file it removes, so a screen reader hears three different buttons rather than three called "Remove".
- While a file is over it the zone takes the family's wash, its dashed edge takes the ring colour, and a soft halo spreads outside the box. Nothing grows and nothing lifts: a target that moves while you are aiming at it is a target you miss.

:::

::: fw flutter

- The box is announced as a button, so it is in the focus order and answers <kbd>Enter</kbd> and <kbd>Space</kbd>. Whatever drop handling an app adds is an addition to that, never the only way in.
- The button is named by `label` first and by its own `title` and `hint` after, so two pickers on one screen are not read out the same. A `semanticLabel` takes the label's place in that name, visible `label` or not, and the drawn label is then not read a second time.
- Include the visible label's words in a `semanticLabel`, so a reader who says them to a voice-control tool still reaches the picker.
- The file list is outside the box, because a remove button inside a button is a press that fires twice.
- Each remove button carries a name that includes the file it removes, so a screen reader hears three different buttons rather than three called "Remove".
- Why files were turned away is a live region, so it is read after whatever the reader was already being told rather than cutting in. It does not mark the field invalid: what was rejected never reached the value.
- While `dragging` is set the box takes the family's wash, its dashed edge takes the ring colour, and a soft halo spreads outside it. Nothing grows and nothing lifts: a target that moves while you are aiming at it is a target you miss.
- `error` re-points the whole family at `danger`, so the edge, the ring and the message all turn over together.

:::

::: fw flutter

## Differences from the React build

| React | Flutter | Why |
| --- | --- | --- |
| opens the file dialog itself | `onBrowse` runs the app's picker | There is no file dialog in Flutter without a plugin, and this package has no dependencies. The rules stay here; the picker is the app's. |
| drag and drop | `dragging`, which the app sets | There is no OS-level drag either. The look of the state is the component's; the detection is the app's. |
| `preventDocumentDrop` | — | With no OS-level drag there is no page a stray file could replace. |
| `File` | `PlFile` | A name, a size, a kind and the app's own object carried through. The package opens nothing. |
| `formatFileSize`, exported | `PlFile.readableSize` | The same number, on the thing that has it. |
| `value` / `defaultValue` / `onFilesChange` | `value` / `onFilesChanged` | Flutter's own controls are controlled, and its name for the callback. |
| `icon={null}` | `showIcon: false` | Dart has no value that is neither `null` nor a widget, so "take it away" gets its own name. |
| the hidden input, `name`, `required` | — | There is no native form submission to be part of. |
| `aria-label` | `semanticLabel` | Flutter's name. |
| `id`, `aria-describedby`, `aria-invalid` | — | Nothing points at anything by id here; the label and the messages are part of the component. |
| `className`, `style`, native attributes | — | There is no class list and no style attribute to pass through. |

:::
