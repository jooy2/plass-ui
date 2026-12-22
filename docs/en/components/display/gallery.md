---
title: PlGallery
order: 23
---

# PlGallery

<p class="plass-lede">A set of pictures, arranged. Four layouts (a contact sheet, a masonry, a justified library and a quilt) with captions, a pointer treatment and an optional lightbox on all four.</p>

<Demo src="gallery/hero" :min-height="420" />

::: fw react

```tsx
import { PlGallery } from 'plass-ui';

<PlGallery
  items={[
    { src: '/harbour.jpg', alt: 'A harbour at dusk', ratio: 4 / 3 },
    { src: '/bridge.jpg', alt: 'A bridge over a river', ratio: 3 / 2 }
  ]}
  layout="masonry"
  preview
/>;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlGallery(
  items: <PlGalleryItem>[
    PlGalleryItem(
      image: const NetworkImage('/harbour.jpg'),
      semanticLabel: 'A harbour at dusk',
      ratio: 4 / 3,
    ),
  ],
  layout: PlGalleryLayout.masonry,
  preview: true,
);
```

A viewer lifts itself out of the tree, so a gallery with `preview` on needs an `Overlay` above it, `WidgetsApp` with a navigator and `MaterialApp` both provide one.

:::

The four layouts are the component: everything else (the captions, the pointer treatment, the viewer) is the same in all of them, and choosing between them is one prop rather than four components.

## Props

<PropsTable name="PlGallery" />

### PlGalleryItem

<PropsTable name="PlGalleryItem" />

::: fw react

Every native `<ul>` attribute passes straight through. `children` is excluded because the pictures are `items`, and `onSelect` because the component's is `onItemSelect` and reports an item rather than an event.

A `className` lands on the list. `classNames` reaches the five parts inside it: `item`, `image`, `caption`, `title` and `description`.

:::

What the shared axes mean across the library is in [prop conventions](../../design/prop-conventions).

## Examples

### layout

`grid` is a contact sheet: every tile the same shape, whatever shape the files are. `masonry` keeps each picture's own proportion and stacks the columns. `justified` keeps the proportions **and** fills every row to the edge, the arrangement a photograph library uses, and the only one where no tile is cropped and no space is left over. `quilted` is a grid whose tiles may take more than one cell.

<Demo src="gallery/layouts" :min-height="460">

::: fw react

<<< @/.vitepress/demos/gallery/layouts.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/layouts.dart

:::

</Demo>

A masonry deals **across before it deals down**. CSS `columns` fills the first column top to bottom before it starts the second, so a set numbered 1 to 12 reads down the left edge and the first three pictures a reader meets are stacked on top of each other. Dealt this way the first row is items 1, 2 and 3, which is the order they were given in.

::: fw react

The tiles stay in one list, in the order they were given, and CSS Grid draws each one into its lane. The Tab order and a screen reader follow that order, and a tile that moves to another lane when the column count changes keeps its picture as it was. A picture that runs past the end of a tile in another lane is drawn taller by one gap at each such edge, and by that tile's caption with `caption="below"`. `fit` decides how the picture fills the extra height.

The deal is worked out for every column count `columns` names, and the stylesheet draws the one for the width of the window. A masonry rendered on a server therefore has the right number of lanes at every width before the page's JavaScript runs, and a resize redraws it without a render.

:::

::: fw flutter

The tiles stay in one list, in the order they were given, and each one is drawn down the lane it was dealt into. The Tab order and a screen reader follow that order rather than going down one lane before the next, and a tile that moves to another lane when the column count changes keeps its picture and the focus as they were.

:::

### ratio

Every layout is laid out from the item's own `ratio` rather than from anything measured, which is why a wall of forty photographs is right in the first frame and does not reflow as the files arrive. A set without one falls back to the gallery's `ratio` and comes out as a grid of squares in a masonry's clothing.

```tsx
{ src: '/dunes.jpg', alt: 'Dunes at first light', ratio: 2 }
{ src: '/terrace.jpg', alt: 'A stepped terrace', ratio: '2 / 3' }
```

::: fw react

A number or the way CSS writes one, `2` and `'2 / 3'` both work, because that is how a ratio is written and this library does not make a caller translate it.

:::

::: fw flutter

A `double`: width over height. There is no string form, because Dart has no CSS to be consistent with.

**Two of the layouts measure here and neither does on React.** CSS does a justified row with `flex-grow` and a quilt with `grid-auto-flow: dense`; there is no such thing in Flutter, so those two pack themselves inside a `LayoutBuilder`. The arrangement is the same; what differs is who computed it.

:::

### fit

How every picture fills its tile, and `letterbox` for what fills a tile where the picture leaves space. They take the same values as on [`PlImage`](./image), and reach every tile.

<Demo src="gallery/fit" :min-height="420">

::: fw react

<<< @/.vitepress/demos/gallery/fit.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/fit.dart

:::

</Demo>

An item takes `rotate`, `flip`, `position` and a picture `placeholder` of its own, which reach its picture as they would a `PlImage`. Its `ratio` stays the stored file's proportion, and a picture on its side is laid out on its side: `masonry` and `justified` use the turned proportion, and the viewer opens the picture turned. A `grid` tile keeps the gallery's `ratio`, because that is the shape of the layout, and `fit` decides how the turned picture fills it.

`zoom` on `hover` still works on a mirrored or turned picture, because the zoom and the turn are drawn separately.

::: fw react

`loading` is `lazy` by default, as on `PlImage`. Set it to `eager` for a gallery at the top of the page.

:::

::: fw flutter

A tile asks for its picture only once it is **within a screen of the view**, which is the same bargain a browser makes for the React build. A Flutter picture is decoded the moment it is mounted, so a board of sixty would otherwise ask for sixty decodes before one of them was on screen.

What it reads is the nearest `Scrollable` above it, because a gallery has none of its own: it sizes itself to its content and the app scrolls it. A gallery with no scroll view over it is as visible as it is ever going to be, so every tile is built at once, as before. Until a tile's turn comes it holds the same stand-in the picture itself draws while it loads, in the same box, so nothing moves when the picture arrives — and a picture that has been asked for is kept, so scrolling back past a tile does not start it again.

:::

### caption

`below` puts the two lines under the picture, `overlay` writes them across the foot of it on a wash dark enough to survive a pale photograph, and `hover` is `overlay` that arrives with the pointer.

<Demo src="gallery/captions" :min-height="520">

::: fw react

<<< @/.vitepress/demos/gallery/captions.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/captions.dart

:::

</Demo>

A tile with neither a `title` nor a `description` draws no caption at all, whatever `caption` says. A row of pictures with one caption under it and three gaps is worse than a row with none.

### hover

`lift` and `dim` are depth and colour, which is how everything else in the library answers a pointer. `zoom` is the one that scales, and it is the exception [the design language names](../../design/design-language): what moves is a photograph inside a frame that stays exactly where it was, with no text on it to resample.

### quilted

A tile takes `cols` columns and `rows` rows of the grid. The flow is **dense**: a tile too wide for the space left on a row does not push everything down, it drops to the next row that fits it and a later, narrower tile fills the hole.

<Demo src="gallery/quilted" :min-height="320">

::: fw react

<<< @/.vitepress/demos/gallery/quilted.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/quilted.dart

:::

</Demo>

A span wider than the grid is clamped rather than refused, which is what the caller meant by `cols: 99`.

The Tab order and a screen reader follow the order the pictures were given, so a tile that fills an earlier hole is still reached after every tile before it in the list.

### preview

Opens the picture full size, with the rest of the set an arrow key away. It is not a carousel: a carousel is a set somebody is being shown in order, and this is one picture with a way to the next, so there is no autoplay, no wrap, and the arrows stop at the ends rather than looping back to a photograph the reader has already seen.

`full` is the larger file, when the tile is a thumbnail. A set that has only one size of each picture needs nothing.

```tsx
{ src: '/thumb/harbour.jpg', full: '/full/harbour.jpg', alt: 'A harbour at dusk' }
```

Until the open picture's file has arrived, the viewer holds a frame in the shape of the item's `ratio`, or a square one without it. If `items` loses the picture that is open, the viewer goes to the last one left, and it closes when there is none.

::: fw react

The viewer is behind a `React.lazy`, so a wall of thumbnails costs nothing for a lightbox nobody opened. It is fetched the first time a reader points at, focuses or touches a tile. The same bargain [`PlImage`](image) makes with the same prop. If the viewer cannot be fetched, even on a second try, it does not open and nothing is thrown, and the next press on a tile asks for it again.

:::

::: fw flutter

Each tile decodes its picture at the size of the tile, as [`PlImage`](image) does. The viewer decodes the open picture, `full` when there is one, to fit the part of the screen it is shown in.

:::

## Accessibility

- A real `role="list"` with a name, and one `role="listitem"` per picture.
- A tile is only a button when something happens when it is pressed. Its name is **the picture's own words plus where it sits**: "A harbour at dusk — 1 of 6", so a reader tabbing a wall of thumbnails is told which one of how many they are on. A picture with an empty <Fw react="alt" flutter="semanticLabel" code /> is named by its place alone.
- When a pressable tile draws a caption, its `title` and `description` describe the button through <Fw react="aria-describedby" flutter="hint" code />, and the name stays as it is. A `hover` caption is read before the pointer has shown it, and a tile whose caption is `none` has nothing to read.
- The part that says where the tile sits comes from the label pack's `galleryItem`, so a translated page reads it in its own language, and `itemLabel` changes it for one gallery. Both are callbacks rather than strings with slots, because the word order differs between languages.
- The viewer's arrow keys are bound on the sheet rather than on its buttons: the focus is wherever the reader last put it, and a key that only worked from one place is a key that looks broken everywhere else.
- The viewer's counter is a live region, so an arrow key says where it landed to a reader who cannot see the picture it landed on.
