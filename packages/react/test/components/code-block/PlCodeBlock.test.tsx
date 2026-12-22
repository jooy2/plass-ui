import { describe, expect, it, vi } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlCodeBlock, registerLanguage } from 'plass-ui';
import { markedLines } from '../../../src/components/code-block/PlCodeBlock';

const code = `const answer = 42;\nconsole.log(answer);`;

const lines = () =>
  Array.from(document.querySelectorAll<HTMLElement>('.plass-code-line')).map(
    (node) => node.textContent
  );

describe('PlCodeBlock', () => {
  describe('rendering', () => {
    it('draws the code one line at a time', async () => {
      await render(<PlCodeBlock code={code} highlight={false} />);

      expect(lines()).toEqual(['const answer = 42;', 'console.log(answer);']);
    });

    it('trims the trailing blank a template literal leaves behind', async () => {
      await render(<PlCodeBlock code={'a\nb\n\n  '} highlight={false} />);

      expect(lines()).toEqual(['a', 'b']);
    });

    it('normalises the carriage returns a file written on Windows carries', async () => {
      await render(<PlCodeBlock code={'a\r\nb'} highlight={false} />);

      expect(lines()).toEqual(['a', 'b']);
    });

    it('keeps a blank line in the middle', async () => {
      await render(<PlCodeBlock code={'a\n\nb'} highlight={false} />);

      expect(lines()).toEqual(['a', '', 'b']);
    });

    it('is a focusable region named after the language', async () => {
      const screen = await render(<PlCodeBlock code={code} language="ts" highlight={false} />);

      await expect.element(screen.getByRole('region', { name: 'typescript' })).toBeInTheDocument();
    });

    it('is named after the title when there is one', async () => {
      const screen = await render(
        <PlCodeBlock code={code} title="src/index.ts" highlight={false} />
      );

      await expect
        .element(screen.getByRole('region', { name: 'src/index.ts' }))
        .toBeInTheDocument();
    });

    it('is named after a title given as an element', async () => {
      const screen = await render(
        <PlCodeBlock code={code} title={<strong>src/index.ts</strong>} highlight={false} />
      );

      await expect
        .element(screen.getByRole('region', { name: 'src/index.ts' }))
        .toBeInTheDocument();
    });

    it('keeps a string title as its name with the bar off', async () => {
      const screen = await render(
        <PlCodeBlock code={code} title="src/index.ts" toolbar={false} highlight={false} />
      );

      await expect
        .element(screen.getByRole('region', { name: 'src/index.ts' }))
        .toBeInTheDocument();
    });

    it('falls back past an element title the bar does not draw', async () => {
      const screen = await render(
        <PlCodeBlock
          code={code}
          language="ts"
          title={<strong>src/index.ts</strong>}
          toolbar={false}
          highlight={false}
        />
      );

      await expect.element(screen.getByRole('region', { name: 'typescript' })).toBeInTheDocument();
    });

    it('falls back to the word for code', async () => {
      const screen = await render(<PlCodeBlock code={code} highlight={false} />);

      await expect.element(screen.getByRole('region', { name: 'Code' })).toBeInTheDocument();
    });

    it('carries the theme it was given', async () => {
      await render(<PlCodeBlock code={code} theme="dracula" highlight={false} />);

      expect(document.querySelector('.plass-code')).toHaveAttribute('data-code-theme', 'dracula');
    });

    it('takes a theme nobody registered', async () => {
      await render(<PlCodeBlock code={code} theme="ours" highlight={false} />);

      expect(document.querySelector('.plass-code')).toHaveAttribute('data-code-theme', 'ours');
    });

    it('reflects a changed code on re-render', async () => {
      const screen = await render(<PlCodeBlock code="first" highlight={false} />);

      expect(lines()).toEqual(['first']);

      await screen.rerender(<PlCodeBlock code="second" highlight={false} />);

      expect(lines()).toEqual(['second']);
    });

    it('keeps caller-supplied class names alongside its own', async () => {
      await render(<PlCodeBlock code={code} className="my-own-class" highlight={false} />);

      expect(document.querySelector('.plass-code')).toHaveClass('my-own-class');
    });
  });

  describe('the bar', () => {
    it('names the language', async () => {
      const screen = await render(<PlCodeBlock code={code} language="tsx" highlight={false} />);

      await expect.element(screen.getByText('typescript')).toBeInTheDocument();
    });

    it('draws a title beside it', async () => {
      const screen = await render(
        <PlCodeBlock code={code} language="ts" title="src/index.ts" highlight={false} />
      );

      await expect.element(screen.getByText('src/index.ts')).toBeInTheDocument();
      await expect.element(screen.getByText('typescript')).toBeInTheDocument();
    });

    it('drops the whole bar when it is turned off', async () => {
      const screen = await render(
        <PlCodeBlock code={code} language="ts" toolbar={false} highlight={false} />
      );

      expect(screen.getByRole('button').query()).toBeNull();
      expect(screen.getByText('typescript').query()).toBeNull();
    });

    it('offers the raw toggle only when it was asked for', async () => {
      const screen = await render(<PlCodeBlock code={code} language="ts" />);

      expect(screen.getByRole('button', { name: 'Raw' }).query()).toBeNull();

      await screen.rerender(<PlCodeBlock code={code} language="ts" rawToggle />);

      await expect.element(screen.getByRole('button', { name: 'Raw' })).toBeInTheDocument();
    });

    it('presses the raw toggle down', async () => {
      const screen = await render(<PlCodeBlock code={code} language="ts" rawToggle />);
      const toggle = screen.getByRole('button', { name: 'Raw' });

      expect(toggle.element()).toHaveAttribute('aria-pressed', 'false');

      await toggle.click();

      await expect.element(toggle).toHaveAttribute('aria-pressed', 'true');
    });

    it('has no raw toggle to offer when nothing is coloured', async () => {
      const screen = await render(
        <PlCodeBlock code={code} language="ts" rawToggle highlight={false} />
      );

      expect(screen.getByRole('button', { name: 'Raw' }).query()).toBeNull();
    });
  });

  describe('copying', () => {
    it('puts the code on the clipboard and says so', async () => {
      const write = vi.fn().mockResolvedValue(undefined);

      vi.spyOn(navigator.clipboard, 'writeText').mockImplementation(write);

      const onCopy = vi.fn();
      const screen = await render(<PlCodeBlock code={code} highlight={false} onCopy={onCopy} />);

      await screen.getByRole('button').click();

      expect(write).toHaveBeenCalledWith('const answer = 42;\nconsole.log(answer);');
      expect(onCopy).toHaveBeenCalledWith('const answer = 42;\nconsole.log(answer);');
      await expect.element(screen.getByRole('button')).toHaveTextContent('Copied');

      vi.restoreAllMocks();
    });

    it('says so when the clipboard refused', async () => {
      vi.spyOn(navigator.clipboard, 'writeText').mockRejectedValue(new Error('denied'));
      vi.spyOn(document, 'execCommand').mockReturnValue(false);

      const onCopy = vi.fn();
      const screen = await render(<PlCodeBlock code={code} highlight={false} onCopy={onCopy} />);

      await screen.getByRole('button').click();

      await expect.element(screen.getByRole('button')).toHaveTextContent('Could not copy');
      expect(onCopy).not.toHaveBeenCalled();

      vi.restoreAllMocks();
    });

    it('takes its own words for the button', async () => {
      const screen = await render(
        <PlCodeBlock code={code} highlight={false} copyLabel="Take it" />
      );

      await expect.element(screen.getByRole('button')).toHaveTextContent('Take it');
    });

    it('offers no button when it is not copyable', async () => {
      const screen = await render(<PlCodeBlock code={code} highlight={false} copyable={false} />);

      expect(screen.getByRole('button').query()).toBeNull();
    });
  });

  describe('the gutter', () => {
    it('numbers nothing by default', async () => {
      await render(<PlCodeBlock code={code} highlight={false} />);

      expect(document.querySelector('.plass-code-line[data-line]')).toBeNull();
    });

    it('numbers the lines when it is asked', async () => {
      await render(<PlCodeBlock code={code} highlight={false} lineNumbers />);

      const numbers = Array.from(document.querySelectorAll<HTMLElement>('.plass-code-line')).map(
        (node) => node.dataset.line
      );

      expect(numbers).toEqual(['1', '2']);
    });

    it('starts where it was told to', async () => {
      await render(<PlCodeBlock code={code} highlight={false} lineNumbers startLine={286} />);

      const numbers = Array.from(document.querySelectorAll<HTMLElement>('.plass-code-line')).map(
        (node) => node.dataset.line
      );

      expect(numbers).toEqual(['286', '287']);
    });

    it('widens the gutter to the last number', async () => {
      await render(<PlCodeBlock code={'a\nb\nc'} highlight={false} lineNumbers startLine={99} />);

      expect(
        (document.querySelector('.plass-code') as HTMLElement).style.getPropertyValue(
          '--p-code-gutter'
        )
      ).toBe('3ch');
    });
  });

  describe('marked lines', () => {
    const marks = () =>
      Array.from(document.querySelectorAll<HTMLElement>('.plass-code-line')).map((node) =>
        node.hasAttribute('data-mark')
      );

    it('marks one line from a number', async () => {
      await render(<PlCodeBlock code={'a\nb\nc'} highlight={false} highlightLines={2} />);

      expect(marks()).toEqual([false, true, false]);
    });

    it('marks a range from a string', async () => {
      await render(<PlCodeBlock code={'a\nb\nc\nd'} highlight={false} highlightLines="2-3" />);

      expect(marks()).toEqual([false, true, true, false]);
    });

    it('marks a list of lines and ranges', async () => {
      await render(<PlCodeBlock code={'a\nb\nc\nd\ne'} highlight={false} highlightLines="1,3-4" />);

      expect(marks()).toEqual([true, false, true, true, false]);
    });

    it('reads a range written the wrong way round', async () => {
      await render(<PlCodeBlock code={'a\nb\nc\nd'} highlight={false} highlightLines="3-2" />);

      expect(marks()).toEqual([false, true, true, false]);
    });

    it('drops what it cannot read rather than throwing', async () => {
      await render(
        <PlCodeBlock code={'a\nb\nc'} highlight={false} highlightLines={['nonsense', 2]} />
      );

      expect(marks()).toEqual([false, true, false]);
    });

    it('marks a range that runs past the last line up to that line', async () => {
      await render(<PlCodeBlock code={'a\nb\nc'} highlight={false} highlightLines="2-1000" />);

      expect(marks()).toEqual([false, true, true]);
    });

    // The parser on its own, because a block handed a range this long before
    // the fix never finished drawing, and a test of that would never finish.
    it('walks only the lines the block has', () => {
      expect(markedLines('2-100000000', 1, 3)).toEqual(new Set([2, 3]));
      expect(markedLines('1-100000000', 99999999, 100000001)).toEqual(
        new Set([99999999, 100000000])
      );
    });

    it('reads a number too large to be a line as past the last one', () => {
      expect(markedLines(['99999999999999999999', '2-99999999999999999999'], 1, 3)).toEqual(
        new Set([2, 3])
      );
    });

    it('counts the way the gutter counts', async () => {
      await render(
        <PlCodeBlock
          code={'a\nb\nc'}
          highlight={false}
          lineNumbers
          startLine={286}
          highlightLines={287}
        />
      );

      expect(marks()).toEqual([false, true, false]);
    });
  });

  describe('the prompt', () => {
    it('puts one in front of every line that has something on it', async () => {
      await render(<PlCodeBlock code={'npm i\n\nnpm test'} highlight={false} prompt="$" />);

      const prompts = Array.from(document.querySelectorAll<HTMLElement>('.plass-code-line')).map(
        (node) => node.dataset.prompt
      );

      expect(prompts).toEqual(['$', undefined, '$']);
    });

    it('leaves it out of what the clipboard is given', async () => {
      const write = vi.fn().mockResolvedValue(undefined);

      vi.spyOn(navigator.clipboard, 'writeText').mockImplementation(write);

      const screen = await render(<PlCodeBlock code="npm i" highlight={false} prompt="$" />);

      await screen.getByRole('button').click();

      expect(write).toHaveBeenCalledWith('npm i');

      vi.restoreAllMocks();
    });
  });

  describe('highlighting', () => {
    it('colours the code once the grammar has landed', async () => {
      await render(<PlCodeBlock code={code} language="ts" />);

      await expect.poll(() => document.querySelector('.hljs-keyword')?.textContent).toBe('const');
    });

    it('draws a language nothing knows plain rather than refusing it', async () => {
      await render(<PlCodeBlock code={code} language="brainfuck" />);

      expect(lines()).toEqual(['const answer = 42;', 'console.log(answer);']);
    });

    it('understands a file extension', async () => {
      await render(<PlCodeBlock code={'final int a = 1;'} language="dart" />);

      await expect.poll(() => document.querySelectorAll('.hljs-keyword').length).toBeGreaterThan(0);
    });

    it('colours a language registered under a name that is also an alias', async () => {
      // `vue` is read as `xml` until something registers it.
      registerLanguage('vue', () => ({
        name: 'Vue',
        contains: [{ className: 'keyword', begin: /\btemplate\b/ }]
      }));

      const screen = await render(<PlCodeBlock code="template" language="vue" />);

      await expect.element(screen.getByText('vue')).toBeInTheDocument();
      await expect
        .poll(() => document.querySelector('.hljs-keyword')?.textContent)
        .toBe('template');
    });

    it('drops the colouring while raw is pressed', async () => {
      const screen = await render(<PlCodeBlock code={code} language="ts" rawToggle />);

      await expect.poll(() => document.querySelector('.hljs-keyword')).not.toBeNull();

      await screen.getByRole('button', { name: 'Raw' }).click();

      await expect.poll(() => document.querySelector('.hljs-keyword')).toBeNull();
      expect(lines()).toEqual(['const answer = 42;', 'console.log(answer);']);
    });

    it('never draws the last code under new code while the new grammar loads', async () => {
      const screen = await render(<PlCodeBlock code={code} language="ts" title="a.ts" />);

      await expect.poll(() => document.querySelector('.hljs-keyword')?.textContent).toBe('const');

      // Every frame the block goes through on its way to the new colours.
      const frames: string[] = [];
      const observer = new MutationObserver(() => frames.push(screen.container.textContent ?? ''));

      observer.observe(screen.container, { subtree: true, childList: true, characterData: true });
      await screen.rerender(<PlCodeBlock code="def f(): pass" language="python" title="b.py" />);
      await expect.poll(() => document.querySelector('.hljs-keyword')?.textContent).toBe('def');
      observer.disconnect();

      expect(frames.filter((frame) => frame.includes('b.py') && frame.includes('answer'))).toEqual(
        []
      );
    });

    it('keeps a token that spans two lines coloured on both', async () => {
      await render(<PlCodeBlock code={'/* one\n   two */\nconst a = 1;'} language="ts" />);

      await expect.poll(() => document.querySelectorAll('.hljs-comment').length).toBeGreaterThan(1);
    });
  });

  describe('a language that is the name of something every object has', () => {
    it.each(['__proto__', 'constructor', 'toString'])('draws %s plain', async (language) => {
      const screen = await render(<PlCodeBlock code={code} language={language} rawToggle />);

      await expect
        .element(screen.getByRole('region', { name: language.toLowerCase() }))
        .toBeInTheDocument();
      expect(lines()).toEqual(['const answer = 42;', 'console.log(answer);']);
    });
  });

  describe('a raw toggle with no colouring to drop', () => {
    it.each([undefined, 'brainfuck'])('is not drawn for a language of %s', async (language) => {
      const screen = await render(<PlCodeBlock code={code} language={language} rawToggle />);

      await expect.element(screen.getByRole('button', { name: 'Copy' })).toBeInTheDocument();
      expect(screen.getByRole('button').all()).toHaveLength(1);
    });
  });

  describe('a name of the caller’s own', () => {
    it('names the code by an `aria-label`, in place of the title and the language', async () => {
      const screen = await render(
        <PlCodeBlock code={code} title="a.ts" language="ts" aria-label="Install command" />
      );
      const region = screen.getByRole('region', { name: 'Install command' });

      await expect.element(region).toBeInTheDocument();
      expect(document.querySelectorAll('[aria-label="Install command"]')).toHaveLength(1);
    });

    it('names the code by the element an `aria-labelledby` points at', async () => {
      const screen = await render(
        <>
          <h2 id="install">Install it</h2>
          <PlCodeBlock code={code} title="a.ts" aria-labelledby="install" />
        </>
      );

      await expect.element(screen.getByRole('region', { name: 'Install it' })).toBeInTheDocument();
    });
  });

  it('reads left to right on a page that runs the other way', async () => {
    const screen = await render(
      <div dir="rtl">
        <PlCodeBlock code={code} highlight={false} />
      </div>
    );
    const region = screen.getByRole('region').element();

    expect(getComputedStyle(region).direction).toBe('ltr');
    // The bar over it is the page's, and follows the page.
    expect(getComputedStyle(region.closest('.plass-code')!).direction).toBe('rtl');
  });

  describe('layout', () => {
    it('says when it is wrapping', async () => {
      await render(<PlCodeBlock code={code} highlight={false} wrap />);

      expect(document.querySelector('.plass-code')).toHaveAttribute('data-code-wrap', 'true');
    });

    it('bounds its own height', async () => {
      await render(<PlCodeBlock code={code} highlight={false} maxHeight={120} />);

      expect((document.querySelector('[role="region"]') as HTMLElement).style.maxHeight).toBe(
        '120px'
      );
    });

    it('takes a typeface and a size of its own', async () => {
      await render(<PlCodeBlock code={code} highlight={false} fontFamily="Menlo" fontSize={11} />);

      const block = document.querySelector('.plass-code') as HTMLElement;

      expect(block.style.fontFamily).toBe('Menlo');
      expect(block.style.fontSize).toBe('11px');
    });
  });
});
