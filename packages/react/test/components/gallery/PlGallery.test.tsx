import { describe, expect, it, vi } from 'vitest';
import { act } from 'react';
import { hydrateRoot } from 'react-dom/client';
import { renderToString } from 'react-dom/server';
import { userEvent } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { PlGallery, PlassProvider, type PlGalleryItem } from 'plass-ui';

const items: PlGalleryItem[] = [
  { src: '/a.jpg', alt: 'A harbour', title: 'Harbour', description: 'Busan' },
  { src: '/b.jpg', alt: 'A bridge', ratio: 1.5 },
  { src: '/c.jpg', alt: 'A hillside', ratio: 0.75 },
  { src: '/d.jpg', alt: 'A market' }
];

const tiles = () => Array.from(document.querySelectorAll<HTMLElement>('.plass-gallery li'));

/** Each picture's box, as the aspect ratio it was laid out at. */
const shapes = () =>
  Array.from(document.querySelectorAll<HTMLElement>('.plass-gallery li span')).flatMap((node) =>
    node.style.aspectRatio ? [node.style.aspectRatio] : []
  );

const rungs = ['xs', 'sm', 'md', 'lg', 'xl'];

/**
 * The lane a masonry tile is dealt into at one rung of the breakpoint ladder,
 * read from the slots the stylesheet places it with, `row-start / column /
 * row-end`. A rung that changed nothing is not written, and the stylesheet
 * carries the one below up through it, so this does as well.
 */
function lane(tile: HTMLElement, rung = 'xs'): string | undefined {
  for (let at = rungs.indexOf(rung); at >= 0; at -= 1) {
    const area = tile.style.getPropertyValue(`--p-lane-area-${rungs[at]}`);

    if (area !== '') {
      return area.split(' / ')[1];
    }
  }

  return undefined;
}

const pictures = () =>
  Array.from(document.querySelectorAll<HTMLImageElement>('.plass-gallery img')).map(
    (node) => node.alt
  );

describe('PlGallery', () => {
  describe('rendering', () => {
    it('is a named list of pictures', async () => {
      const screen = await render(<PlGallery items={items} />);

      await expect.element(screen.getByRole('list', { name: 'Gallery' })).toBeInTheDocument();
      expect(pictures()).toEqual(['A harbour', 'A bridge', 'A hillside', 'A market']);
    });

    it('takes a name of its own', async () => {
      const screen = await render(<PlGallery items={items} label="Trip photos" />);

      await expect.element(screen.getByRole('list', { name: 'Trip photos' })).toBeInTheDocument();
    });

    it('draws nothing at all for an empty set', async () => {
      await render(<PlGallery items={[]} />);

      expect(tiles()).toHaveLength(0);
    });

    it('draws what it was given instead, when there is one', async () => {
      const screen = await render(<PlGallery items={[]} empty={<p>No pictures yet</p>} />);

      await expect.element(screen.getByText('No pictures yet')).toBeInTheDocument();
      expect(document.querySelector('.plass-gallery')).toBeNull();
    });

    it('reflects a changed set on re-render', async () => {
      const screen = await render(<PlGallery items={items.slice(0, 2)} />);

      expect(pictures()).toHaveLength(2);

      await screen.rerender(<PlGallery items={items} />);

      expect(pictures()).toHaveLength(4);
    });

    it('keeps caller-supplied class names alongside its own', async () => {
      await render(<PlGallery items={items} className="my-own-class" />);

      expect(document.querySelector('.plass-gallery')).toHaveClass('my-own-class');
    });

    it('reaches the parts a className does not', async () => {
      await render(
        <PlGallery
          items={items}
          caption="below"
          classNames={{ item: 'my-item', caption: 'my-caption', title: 'my-title' }}
        />
      );

      expect(document.querySelector('.my-item')).not.toBeNull();
      expect(document.querySelector('.my-caption')).not.toBeNull();
      expect(document.querySelector('.my-title')).not.toBeNull();
    });
  });

  describe('the layouts', () => {
    it('grids by default', async () => {
      await render(<PlGallery items={items} />);

      const list = document.querySelector('.plass-gallery')!;

      expect(list).toHaveClass('plass-gallery-grid');
      expect(tiles()).toHaveLength(4);
    });

    it('gives every grid tile the gallery own ratio, whatever shape the file is', async () => {
      await render(<PlGallery items={items} ratio={1.5} />);

      // The second and third items declare 1.5 and 0.75 of their own; a contact
      // sheet is a contact sheet and takes neither.
      expect(shapes()).toEqual(['1.5 / 1', '1.5 / 1', '1.5 / 1', '1.5 / 1']);
    });

    it('keeps each picture own shape in a masonry', async () => {
      await render(<PlGallery items={items} layout="masonry" ratio={1} columns={1} />);

      expect(shapes()).toEqual(['1 / 1', '1.5 / 1', '0.75 / 1', '1 / 1']);
    });

    it('places a masonry in lanes without taking a tile out of the list', async () => {
      await render(<PlGallery items={items} layout="masonry" columns={2} />);

      // One list, in the order the pictures were given, with the lane each
      // one is dealt into written as its column.
      const direct = Array.from(document.querySelectorAll<HTMLElement>('.plass-gallery > li'));

      expect(direct).toHaveLength(4);
      expect(pictures()).toEqual(['A harbour', 'A bridge', 'A hillside', 'A market']);
      expect(direct.map((tile) => lane(tile))).toEqual(['1', '2', '2', '1']);
    });

    it('walks a masonry in the order it was given rather than lane by lane', async () => {
      await render(
        <PlGallery items={items} layout="masonry" columns={2} onItemSelect={() => {}} />
      );

      const names = Array.from(document.querySelectorAll('.plass-gallery button')).map((button) =>
        button.getAttribute('aria-label')
      );

      expect(names).toEqual([
        'A harbour — 1 of 4',
        'A bridge — 2 of 4',
        'A hillside — 3 of 4',
        'A market — 4 of 4'
      ]);
    });

    it('keeps every masonry tile when the lane count changes', async () => {
      const screen = await render(<PlGallery items={items} layout="masonry" columns={2} />);

      const before = Array.from(document.querySelectorAll('.plass-gallery img'));

      // With a third lane the hillside and the market both move lane.
      await screen.rerender(<PlGallery items={items} layout="masonry" columns={3} />);

      expect(before.every((node) => node.isConnected)).toBe(true);
      expect(tiles().map((tile) => lane(tile))).toEqual(['1', '2', '3', '2']);
    });

    it('deals a masonry for every lane count its columns name', async () => {
      await render(<PlGallery items={items} layout="masonry" columns={{ xs: 2, md: 3 }} />);

      const list = document.querySelector('.plass-gallery') as HTMLElement;

      // Both deals are in the markup, and the stylesheet draws the one for the
      // width the window is, so nothing has to be measured before it is right.
      expect(tiles().map((tile) => lane(tile, 'sm'))).toEqual(['1', '2', '2', '1']);
      expect(tiles().map((tile) => lane(tile, 'xl'))).toEqual(['1', '2', '3', '2']);
      expect(list.style.getPropertyValue('--p-lane-rows-xs')).not.toBe('');
      expect(list.style.getPropertyValue('--p-lane-rows-md')).not.toBe('');
      // A rung where the count does not change is left to the one below it.
      expect(list.style.getPropertyValue('--p-lane-rows-sm')).toBe('');
      expect(tiles().every((tile) => tile.style.getPropertyValue('--p-lane-area-sm') === '')).toBe(
        true
      );
    });

    it('writes the columns it deals into, so the two cannot disagree', async () => {
      await render(<PlGallery items={items} layout="masonry" columns={{ xs: 1.6, lg: 0 }} />);

      const list = document.querySelector('.plass-gallery') as HTMLElement;

      // A count is a whole number of lanes and at least one, in the column
      // slot and in the deal alike.
      expect(list.style.getPropertyValue('--p-cols-xs')).toBe('2');
      expect(list.style.getPropertyValue('--p-cols-lg')).toBe('1');
      expect(tiles().map((tile) => lane(tile, 'xs'))).toEqual(['1', '2', '2', '1']);
      expect(tiles().map((tile) => lane(tile, 'lg'))).toEqual(['1', '1', '1', '1']);
    });

    it('grows a justified tile in proportion to its own picture', async () => {
      await render(<PlGallery items={items} layout="justified" rowHeight={200} />);

      const second = tiles()[1];

      expect(second.style.flexGrow).toBe('1.5');
      expect(second.style.flexBasis).toBe('300px');
    });

    it('spans a quilted tile over the cells it asked for', async () => {
      await render(
        <PlGallery
          items={[{ src: '/a.jpg', alt: 'A harbour', cols: 2, rows: 2 }, items[1]]}
          layout="quilted"
        />
      );

      expect(tiles()[0].style.gridColumn).toBe('span 2');
      expect(tiles()[0].style.gridRow).toBe('span 2');
      expect(tiles()[1].style.gridColumn).toBe('span 1');
    });

    it('writes the column count into the cascade', async () => {
      await render(<PlGallery items={items} columns={{ xs: 1, md: 3 }} />);

      const list = document.querySelector('.plass-gallery') as HTMLElement;

      expect(list.style.getPropertyValue('--p-cols-xs')).toBe('1');
      expect(list.style.getPropertyValue('--p-cols-md')).toBe('3');
    });

    it('takes the gap as a step, a number or a length', async () => {
      const screen = await render(<PlGallery items={items} gap="lg" />);

      expect((document.querySelector('.plass-gallery') as HTMLElement).style.gap).toBe('0.75rem');

      await screen.rerender(<PlGallery items={items} gap={20} />);
      expect((document.querySelector('.plass-gallery') as HTMLElement).style.gap).toBe('20px');

      await screen.rerender(<PlGallery items={items} gap="2ch" />);
      expect((document.querySelector('.plass-gallery') as HTMLElement).style.gap).toBe('2ch');
    });
  });

  describe('captions', () => {
    // Exact, every time. None of these `src` values resolves, so each tile
    // eventually falls back to its own alt text — and a loose `Harbour` matches
    // `A harbour` as well, which makes the query a race against the image.
    it('says nothing by default', async () => {
      const screen = await render(<PlGallery items={items} />);

      expect(screen.getByText('Harbour', { exact: true }).query()).toBeNull();
    });

    it('writes the two lines under the picture', async () => {
      const screen = await render(<PlGallery items={items} caption="below" />);

      await expect.element(screen.getByText('Harbour', { exact: true })).toBeInTheDocument();
      await expect.element(screen.getByText('Busan', { exact: true })).toBeInTheDocument();
    });

    it('writes them across the foot of it instead', async () => {
      const screen = await render(<PlGallery items={items} caption="overlay" />);

      await expect.element(screen.getByText('Harbour', { exact: true })).toBeInTheDocument();
    });

    it('leaves the caption out of a tile that has no words', async () => {
      await render(<PlGallery items={items} caption="below" />);

      // Only the first item has a title or a description.
      expect(document.querySelectorAll('.plass-gallery li > div').length).toBe(1);
    });
  });

  describe('choosing', () => {
    it('is not a button unless something happens when it is pressed', async () => {
      const screen = await render(<PlGallery items={items} />);

      expect(screen.getByRole('button').query()).toBeNull();
    });

    it('reports the tile that was chosen', async () => {
      const onItemSelect = vi.fn();
      const screen = await render(<PlGallery items={items} onItemSelect={onItemSelect} />);

      await screen.getByRole('button', { name: /A bridge/ }).click();

      expect(onItemSelect).toHaveBeenCalledWith(items[1], 1);
    });

    it('names a tile by its picture and its place in the set', async () => {
      const screen = await render(<PlGallery items={items} onItemSelect={() => {}} />);

      await expect
        .element(screen.getByRole('button', { name: 'A harbour — 1 of 4' }))
        .toBeInTheDocument();
    });

    it('describes a tile by the caption it draws, and keeps its name', async () => {
      const screen = await render(
        <PlGallery
          items={[
            items[0],
            { src: '/b.jpg', alt: 'A bridge', description: 'Over the river' },
            items[2]
          ]}
          caption="hover"
          onItemSelect={() => {}}
        />
      );

      // A `hover` caption describes the tile before the pointer has shown it,
      // and only the lines a tile has are linked.
      await expect
        .element(screen.getByRole('button', { name: 'A harbour — 1 of 3' }))
        .toHaveAccessibleDescription('Harbour Busan');
      await expect
        .element(screen.getByRole('button', { name: 'A bridge — 2 of 3' }))
        .toHaveAccessibleDescription('Over the river');
      expect(
        screen.getByRole('button', { name: 'A hillside — 3 of 3' }).element()
      ).not.toHaveAttribute('aria-describedby');
    });

    it('describes nothing with a caption that is not drawn', async () => {
      await render(<PlGallery items={items} onItemSelect={() => {}} />);

      expect(document.querySelector('.plass-gallery button')).not.toHaveAttribute(
        'aria-describedby'
      );
    });

    it('takes its own way of saying where in the set a tile is', async () => {
      const screen = await render(
        <PlGallery
          items={items}
          onItemSelect={() => {}}
          itemLabel={(index, total) => `${index}번째 / 전체 ${total}`}
        />
      );

      await expect
        .element(screen.getByRole('button', { name: 'A harbour — 1번째 / 전체 4' }))
        .toBeInTheDocument();
    });

    it('says where a tile is in the words of the label pack', async () => {
      const screen = await render(
        <PlassProvider labels={{ galleryItem: (index, total) => `${total}장 중 ${index}번째` }}>
          <PlGallery items={items} preview />
        </PlassProvider>
      );

      // The tile's name and the viewer's counter used to be an English
      // template inside the component, whatever pack the page was reading.
      await screen.getByRole('button', { name: 'A hillside — 4장 중 3번째' }).click();

      await expect.element(screen.getByText('4장 중 3번째')).toBeInTheDocument();
    });
  });

  describe('turned and fitted pictures', () => {
    const OK =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
    const turned: PlGalleryItem[] = [
      { src: '/a.jpg', alt: 'A harbour', ratio: 2, rotate: 90 },
      { src: '/b.jpg', alt: 'A bridge', ratio: '3 / 2' },
      { src: '/c.jpg', alt: 'A hillside', ratio: 1 }
    ];

    /** A picture's own `<img>`, rather than a copy drawn under it. */
    const picture = (alt: string) => document.querySelector<HTMLImageElement>(`img[alt="${alt}"]`)!;

    it('lays a turned picture out on its side in a masonry', async () => {
      await render(<PlGallery items={turned} layout="masonry" columns={1} />);

      const [first, second, third] = shapes();

      // Two wide by one tall, on its side: one wide by two tall.
      expect(Number.parseFloat(first)).toBeCloseTo(0.5);
      // Every other ratio reaches the picture as it was written.
      expect([second, third]).toEqual(['3 / 2', '1 / 1']);
    });

    it('deals a masonry by the height a turned picture really has', async () => {
      await render(
        <PlGallery
          items={[
            { src: '/a.jpg', alt: 'A harbour', ratio: 2, rotate: 90 },
            { src: '/b.jpg', alt: 'A bridge', ratio: 2 },
            { src: '/c.jpg', alt: 'A hillside', ratio: 2 }
          ]}
          layout="masonry"
          columns={2}
        />
      );

      // On its side the first picture is four times as tall as the second, so
      // the third goes under the second rather than under the first.
      expect(tiles().map((tile) => lane(tile))).toEqual(['1', '2', '2']);
    });

    it('grows a turned justified tile by the width it is shown at', async () => {
      await render(<PlGallery items={turned} layout="justified" rowHeight={200} />);

      expect(Number.parseFloat(tiles()[0].style.flexGrow)).toBeCloseTo(0.5);
      expect(tiles()[0].style.flexBasis).toBe('100px');
      expect(tiles()[1].style.flexGrow).toBe('1.5');
    });

    it('keeps the gallery’s shape for a turned grid tile', async () => {
      await render(<PlGallery items={turned} ratio={1.5} />);

      expect(shapes()).toEqual(['1.5 / 1', '1.5 / 1', '1.5 / 1']);
    });

    it('hands each item’s own turn, mirror, position and stand-in to its picture', async () => {
      await render(
        <PlGallery
          items={[
            {
              src: OK,
              alt: 'A harbour',
              ratio: 1,
              rotate: 180,
              flip: 'horizontal',
              position: 'top',
              placeholder: { src: OK, blur: true }
            }
          ]}
        />
      );

      const shown = picture('A harbour');

      expect(shown.style.rotate).toBe('180deg');
      expect(shown.style.scale).toBe('-1 1');
      expect(shown.style.objectPosition).toBe('50% 100%');
      expect(shown.parentElement!.querySelector('img[aria-hidden="true"]')).not.toBeNull();
    });

    it('hands the gallery’s fit, letterbox and loading to every picture', async () => {
      await render(
        <PlGallery items={turned} fit="contain" letterbox="rgb(16, 20, 24)" loading="eager" />
      );

      for (const alt of ['A harbour', 'A bridge', 'A hillside']) {
        expect(picture(alt)).toHaveClass('object-contain');
        expect(picture(alt).getAttribute('loading')).toBe('eager');
        expect(picture(alt).parentElement!.style.background).toContain('rgb(16, 20, 24)');
      }
    });

    it('covers and loads lazily by default', async () => {
      await render(<PlGallery items={turned} />);

      expect(picture('A bridge')).toHaveClass('object-cover');
      expect(picture('A bridge').getAttribute('loading')).toBe('lazy');
    });

    it('zooms with a transform, so a mirrored picture still zooms', async () => {
      await render(<PlGallery items={turned} hover="zoom" />);

      // The frame the picture is clipped to, which is what carries the hover.
      const classes = tiles()[1].querySelector('span')!.className;

      expect(classes).toContain('[&_img]:[transform:scale(1.06)]');
      expect(classes).not.toContain('scale-106');
    });

    it('opens a turned picture turned, in a frame of the turned shape', async () => {
      const screen = await render(<PlGallery items={turned} preview />);

      await screen.getByRole('button', { name: /A harbour/ }).click();
      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();

      const opened = document.querySelector<HTMLImageElement>('[role="dialog"] img')!;
      const frame = opened.parentElement!;

      expect(opened.style.rotate).toBe('90deg');
      expect(opened.style.width).toBe('100cqh');
      expect(frame.style.containerType).toBe('size');
      expect(Number.parseFloat(frame.style.aspectRatio)).toBeCloseTo(0.5);
      // `calc(80vh * 0.5)`, which the browser writes back worked out.
      expect(frame.style.width).toBe('min(90vw, 40vh)');
    });

    it('opens a mirrored picture mirrored, and an upright one as it was', async () => {
      const screen = await render(
        <PlGallery
          items={[
            { src: '/a.jpg', alt: 'A harbour', flip: 'vertical' },
            { src: '/b.jpg', alt: 'A bridge' }
          ]}
          preview
        />
      );

      await screen.getByRole('button', { name: /A harbour/ }).click();
      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();

      expect(document.querySelector<HTMLImageElement>('[role="dialog"] img')!.style.scale).toBe(
        '1 -1'
      );

      document
        .querySelector('[role="dialog"]')!
        .dispatchEvent(
          new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true })
        );

      await expect
        .poll(() => document.querySelector<HTMLImageElement>('[role="dialog"] img')?.alt)
        .toBe('A bridge');
      expect(document.querySelector<HTMLImageElement>('[role="dialog"] img')!.style.scale).toBe('');
      expect(
        document.querySelector<HTMLImageElement>('[role="dialog"] img')!.parentElement!.style
          .containerType
      ).toBe('');
    });
  });

  describe('the viewer', () => {
    it('is not there until a tile is pressed', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      expect(screen.getByRole('dialog').query()).toBeNull();
    });

    it('leaves the viewer out of a server’s markup until a tile is pressed', async () => {
      const element = <PlGallery items={items} preview />;
      const markup = renderToString(element);
      const host = document.createElement('div');
      const onRecoverableError = vi.fn();

      // A boundary the server could not finish is written as a comment that
      // starts `<!--$`, and hydrating it is a client render React reports.
      expect(markup).not.toContain('<!--$');

      host.innerHTML = markup;
      document.body.append(host);

      let root: ReturnType<typeof hydrateRoot> | undefined;

      try {
        await act(async () => {
          root = hydrateRoot(host, element, { onRecoverableError });
        });

        expect(onRecoverableError).not.toHaveBeenCalled();

        await act(async () => host.querySelector<HTMLButtonElement>('li button')!.click());
        await expect
          .poll(() => document.querySelector('[role="dialog"] img')?.getAttribute('alt'))
          .toBe('A harbour');
      } finally {
        await act(async () => root?.unmount());
        host.remove();
      }
    });

    it('closes again, and opens a second time', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A bridge/ }).click();
      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();

      await userEvent.keyboard('{Escape}');
      await expect.poll(() => screen.getByRole('dialog').query()).toBeNull();

      await screen.getByRole('button', { name: /A market/ }).click();
      await expect
        .poll(() => document.querySelector('[role="dialog"] img')?.getAttribute('alt'))
        .toBe('A market');
    });

    it('opens the picture that was chosen', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A bridge/ }).click();

      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();
      await expect
        .poll(() => document.querySelector('[role="dialog"] img')?.getAttribute('alt'))
        .toBe('A bridge');
    });

    it('prefers the larger file when there is one', async () => {
      const screen = await render(
        <PlGallery items={[{ src: '/small.jpg', full: '/big.jpg', alt: 'A harbour' }]} preview />
      );

      await screen.getByRole('button', { name: /A harbour/ }).click();

      await expect
        .poll(() => document.querySelector('[role="dialog"] img')?.getAttribute('src'))
        .toBe('/big.jpg');
    });

    it('walks the set with the arrow keys', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A harbour/ }).click();
      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();

      const dialog = document.querySelector('[role="dialog"]')!;

      dialog.dispatchEvent(
        new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true })
      );

      await expect
        .poll(() => document.querySelector('[role="dialog"] img')?.getAttribute('alt'))
        .toBe('A bridge');

      dialog.dispatchEvent(
        new KeyboardEvent('keydown', { key: 'ArrowLeft', bubbles: true, cancelable: true })
      );

      await expect
        .poll(() => document.querySelector('[role="dialog"] img')?.getAttribute('alt'))
        .toBe('A harbour');
    });

    it('stops at the ends rather than wrapping', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A harbour/ }).click();
      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();

      await expect.element(screen.getByRole('button', { name: 'Previous' })).toBeDisabled();
      await expect.element(screen.getByRole('button', { name: 'Next' })).toBeEnabled();
    });

    it('hands the focus to the other arrow when one reaches an end', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A hillside/ }).click();

      const next = screen.getByRole('button', { name: 'Next' });
      const previous = screen.getByRole('button', { name: 'Previous' });

      next.element().focus();
      await expect.element(next).toHaveFocus();
      await userEvent.keyboard('{Enter}');

      await expect.element(screen.getByText('4 of 4')).toBeInTheDocument();
      await expect.element(previous).toHaveFocus();

      // Still inside the overlay, so the arrow keys still walk the set.
      await userEvent.keyboard('{ArrowLeft}');
      await expect.element(screen.getByText('3 of 4')).toBeInTheDocument();

      await userEvent.keyboard('{Enter}{Enter}');
      await expect.element(screen.getByText('1 of 4')).toBeInTheDocument();
      await expect.element(next).toHaveFocus();
    });

    it('says where in the set it is', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A hillside/ }).click();

      await expect.element(screen.getByText('3 of 4')).toBeInTheDocument();
    });

    it('offers no arrows for a set of one', async () => {
      const screen = await render(
        <PlGallery items={[{ src: '/a.jpg', alt: 'A harbour' }]} preview />
      );

      await screen.getByRole('button', { name: /A harbour/ }).click();
      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();

      expect(screen.getByRole('button', { name: 'Next' }).query()).toBeNull();
    });
  });

  describe('a set that changes under the viewer', () => {
    it('goes to the last picture left when the open one is gone', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A market/ }).click();
      await expect.element(screen.getByText('4 of 4')).toBeInTheDocument();

      await screen.rerender(<PlGallery items={items.slice(0, 2)} preview />);

      await expect.element(screen.getByText('2 of 2')).toBeInTheDocument();
      expect(document.querySelector('[role="dialog"] img')?.getAttribute('alt')).toBe('A bridge');
    });

    it('closes when there is no picture left, and stays closed', async () => {
      const screen = await render(<PlGallery items={items} preview />);

      await screen.getByRole('button', { name: /A market/ }).click();
      await expect.element(screen.getByRole('dialog')).toBeInTheDocument();

      await screen.rerender(<PlGallery items={[]} preview />);
      await expect.poll(() => document.querySelector('[role="dialog"]')).toBeNull();

      await screen.rerender(<PlGallery items={items} preview />);
      expect(document.querySelector('[role="dialog"]')).toBeNull();
    });

    it('does not render the tiles again for a step through the viewer', async () => {
      let reads = 0;
      const counted: PlGalleryItem = {
        src: '/z.jpg',
        get alt() {
          reads += 1;

          return 'A lighthouse';
        }
      };
      const screen = await render(<PlGallery items={[...items, counted]} preview />);

      await screen.getByRole('button', { name: /A harbour/ }).click();
      await expect.element(screen.getByText('1 of 5')).toBeInTheDocument();

      reads = 0;
      document
        .querySelector('[role="dialog"]')!
        .dispatchEvent(
          new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true })
        );
      await expect.element(screen.getByText('2 of 5')).toBeInTheDocument();
      expect(reads).toBe(0);
    });
  });

  it('names a tile whose picture has no words by its place alone', async () => {
    const screen = await render(
      <PlGallery items={[{ src: '/a.jpg', alt: '' }, items[1]]} preview />
    );

    await expect
      .element(screen.getByRole('button', { name: '1 of 2', exact: true }))
      .toBeInTheDocument();
  });
});
