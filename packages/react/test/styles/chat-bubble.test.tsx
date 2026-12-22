/**
 * What the words on a `PlChatBubble`'s link card are drawn with, which only the
 * stylesheet can answer.
 *
 * On `solid` the ink clears 4.5:1 on the fill with little to spare. So the
 * words take all of it and nothing of it is laid behind them, and what is
 * asserted is just that, not a shade.
 */
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlChatBubble } from 'plass-ui';
import standaloneCss from '../../src/standalone.css?inline';

let sheet: HTMLStyleElement;

beforeAll(() => {
  sheet = document.createElement('style');
  sheet.textContent = standaloneCss;
  document.head.append(sheet);
});

afterAll(() => {
  sheet.remove();
});

const preview = { url: '/notes', title: 'Notes', site: 'example.com', description: 'A summary.' };

/** The alpha of a computed colour, whichever of the two ways it is written. */
function alpha(color: string) {
  const parts = color.match(/[\d.]+(?=\))/);

  return color.startsWith('rgb(') ? 1 : Number(parts?.[0] ?? 1);
}

describe('the link card of a chat bubble', () => {
  for (const linked of [true, false]) {
    it(`draws its words at full strength on a fill, ${linked ? 'as a link' : 'as a card'}`, async () => {
      const screen = await render(
        <PlChatBubble
          variant="solid"
          preview={{ ...preview, url: linked ? preview.url : 'javascript:alert(1)' }}
        >
          Look
        </PlChatBubble>
      );

      const card = screen.getByText('Notes', { exact: true }).element().parentElement!
        .parentElement!;

      for (const words of ['example.com', 'A summary.']) {
        for (
          let node: Element = screen.getByText(words).element();
          node !== card;
          node = node.parentElement!
        ) {
          expect(getComputedStyle(node).opacity, words).toBe('1');
        }
      }

      expect(alpha(getComputedStyle(card).backgroundColor)).toBe(0);
      expect(alpha(getComputedStyle(card).borderTopColor)).toBeGreaterThan(0.3);
    });
  }

  it('keeps its wash on glass, where there is contrast to spare', async () => {
    const screen = await render(<PlChatBubble preview={preview}>Look</PlChatBubble>);

    expect(
      alpha(getComputedStyle(screen.getByRole('link').element()).backgroundColor)
    ).toBeGreaterThan(0);
  });
});
