import { describe, expect, it, vi } from 'vitest';
import { render } from 'vitest-browser-react';
import { PlDataTable, PlassProvider, type PlDataTableColumn } from 'plass-ui';

interface Invoice {
  id: string;
  customer: string;
  total: number;
}

const columns: PlDataTableColumn<Invoice>[] = [
  { key: 'id', header: 'Invoice' },
  { key: 'customer', header: 'Customer', sortable: true },
  { key: 'total', header: 'Total', align: 'end', sortable: true, render: (row) => `$${row.total}` }
];

const rows: Invoice[] = [
  { id: 'INV-03', customer: 'Initech', total: 90 },
  { id: 'INV-01', customer: 'Acme', total: 340 },
  { id: 'INV-02', customer: 'Globex', total: 120 }
];

const key = (row: Invoice) => row.id;

/** The customer column, top to bottom, as the reader sees it. */
function customers(): string[] {
  return Array.from(document.querySelectorAll('tbody tr')).map(
    (row) => row.querySelectorAll('td')[1]?.textContent ?? ''
  );
}

/** Every row's first cell, for a table drawn without a tick column. */
function invoices(): string[] {
  return Array.from(document.querySelectorAll('tbody tr')).map(
    (row) => row.querySelectorAll('td')[0]?.textContent ?? ''
  );
}

describe('PlDataTable', () => {
  describe('rendering', () => {
    it('renders a real table with one column header per column', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      await expect.element(screen.getByRole('table')).toBeInTheDocument();
      expect(screen.getByRole('columnheader').elements()).toHaveLength(3);
    });

    it('reads a cell off the row by key and uses `render` where there is one', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      await expect.element(screen.getByRole('cell', { name: 'Globex' })).toBeInTheDocument();
      await expect.element(screen.getByRole('cell', { name: '$340' })).toBeInTheDocument();
    });

    it('leaves the rows in the order they arrived in until it is asked', async () => {
      await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      expect(customers()).toEqual(['Initech', 'Acme', 'Globex']);
    });

    it('names the table with a caption a screen reader can reach', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} caption="Open invoices" />
      );

      await expect
        .element(screen.getByRole('table', { name: 'Open invoices' }))
        .toBeInTheDocument();
    });

    it('says so when there is nothing to show', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={[]} getRowKey={key} />);

      await expect.element(screen.getByText('Nothing here')).toBeInTheDocument();
    });
  });

  describe('sorting', () => {
    it('sorts a column ascending on the first press', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      await screen.getByRole('button', { name: /Customer/ }).click();

      expect(customers()).toEqual(['Acme', 'Globex', 'Initech']);
    });

    it('turns it round on the second and puts it back on the third', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);
      const heading = screen.getByRole('button', { name: /Customer/ });

      await heading.click();
      await heading.click();
      expect(customers()).toEqual(['Initech', 'Globex', 'Acme']);

      await heading.click();
      expect(customers()).toEqual(['Initech', 'Acme', 'Globex']);
    });

    it('keeps a blank cell last when the column is turned round', async () => {
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={[{ id: 'INV-04', customer: '', total: 10 }, ...rows]}
          getRowKey={key}
        />
      );
      const heading = screen.getByRole('button', { name: /Customer/ });

      await heading.click();
      expect(customers()).toEqual(['Acme', 'Globex', 'Initech', '']);

      await heading.click();
      expect(customers()).toEqual(['Initech', 'Globex', 'Acme', '']);
    });

    it('sorts numbers as numbers rather than as the text `render` drew', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      await screen.getByRole('button', { name: /Total/ }).click();

      // 90 before 120 before 340, which sorting `$90` as a string would not do.
      expect(customers()).toEqual(['Initech', 'Globex', 'Acme']);
    });

    it('announces the direction on the heading rather than on the button', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      await screen.getByRole('button', { name: /Customer/ }).click();

      // A screen reader reads the heading when it enters a cell in the column;
      // a state on the button would only be heard by a reader who landed on it.
      await expect
        .element(screen.getByRole('columnheader', { name: /Customer/ }))
        .toHaveAttribute('aria-sort', 'ascending');
    });

    it('leaves a column that did not ask to be sortable out of it', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      expect(screen.getByRole('button', { name: /Invoice/ }).elements()).toHaveLength(0);
      await expect
        .element(screen.getByRole('columnheader', { name: 'Invoice' }))
        .not.toHaveAttribute('aria-sort');
    });

    it('uses a column comparator when it has one, and reverses what it said', async () => {
      const byLength: PlDataTableColumn<Invoice>[] = [
        {
          key: 'customer',
          header: 'Customer',
          sortable: true,
          compare: (a, b) => a.customer.length - b.customer.length
        }
      ];
      const screen = await render(<PlDataTable columns={byLength} rows={rows} getRowKey={key} />);
      const heading = screen.getByRole('button', { name: /Customer/ });

      await heading.click();
      expect(invoices()).toEqual(['Acme', 'Globex', 'Initech']);

      await heading.click();
      expect(invoices()).toEqual(['Initech', 'Globex', 'Acme']);
    });

    it('reports the sort and draws what it is told when it is controlled', async () => {
      const onSortChange = vi.fn();
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={rows}
          getRowKey={key}
          sort={{ key: 'customer', direction: 'desc' }}
          onSortChange={onSortChange}
        />
      );

      expect(customers()).toEqual(['Initech', 'Globex', 'Acme']);

      await screen.getByRole('button', { name: /Customer/ }).click();

      expect(onSortChange).toHaveBeenCalledWith(null);
      // Still descending: the sort belongs to whoever passed it.
      expect(customers()).toEqual(['Initech', 'Globex', 'Acme']);
    });

    it('leaves the rows alone when the sort is being done elsewhere', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} manual={['sort']} />
      );

      await screen.getByRole('button', { name: /Customer/ }).click();

      expect(customers()).toEqual(['Initech', 'Acme', 'Globex']);
    });
  });

  describe('search', () => {
    it('narrows the rows to what was typed', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} searchable />
      );

      await screen.getByRole('textbox').fill('glob');

      expect(customers()).toEqual(['Globex']);
    });

    it('ignores case and accents', async () => {
      const screen = await render(
        <PlDataTable
          columns={[{ key: 'customer', header: 'Customer' }]}
          rows={[{ id: '1', customer: 'José', total: 1 }]}
          getRowKey={key}
          searchable
        />
      );

      await screen.getByRole('textbox').fill('JOSE');

      expect(invoices()).toEqual(['José']);
    });

    it('matches a column on its `value` rather than on what was drawn', async () => {
      const screen = await render(
        <PlDataTable
          columns={[
            { key: 'customer', header: 'Customer' },
            { key: 'total', header: 'Total', value: (row) => row.total, render: () => 'paid' }
          ]}
          rows={rows}
          getRowKey={key}
          searchable
        />
      );

      await screen.getByRole('textbox').fill('340');

      expect(invoices()).toEqual(['Acme']);
    });

    it('keeps an unsearchable column out of the match', async () => {
      const screen = await render(
        <PlDataTable
          columns={[
            { key: 'id', header: 'Invoice', unsearchable: true },
            { key: 'customer', header: 'Customer' }
          ]}
          rows={rows}
          getRowKey={key}
          searchable
        />
      );

      await screen.getByRole('textbox').fill('INV-01');

      // The identifier is on the screen and is not what the row is found by.
      await expect.element(screen.getByText('Nothing here')).toBeInTheDocument();
    });

    it('says so when nothing matched', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} searchable />
      );

      await screen.getByRole('textbox').fill('nobody');

      await expect.element(screen.getByText('Nothing here')).toBeInTheDocument();
    });

    it('draws no field at all unless it was asked for', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      expect(screen.getByRole('textbox').elements()).toHaveLength(0);
    });
  });

  describe('selection', () => {
    it('draws no tick column until there is a selection to make', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={rows} getRowKey={key} />);

      expect(screen.getByRole('checkbox').elements()).toHaveLength(0);
    });

    it('ticks a row and hands back its key and its row', async () => {
      const onSelectedChange = vi.fn();
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={rows}
          getRowKey={key}
          selection="multiple"
          onSelectedChange={onSelectedChange}
        />
      );

      await screen.getByRole('checkbox', { name: 'Select row' }).first().click();

      expect(onSelectedChange).toHaveBeenCalledWith(['INV-03'], [rows[0]]);
    });

    it('says on the row itself which rows are chosen', async () => {
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={rows}
          getRowKey={key}
          selection="multiple"
          defaultSelected={['INV-01']}
        />
      );

      const chosen = screen.getByRole('row', { selected: true }).elements();

      expect(chosen).toHaveLength(1);
      expect(chosen[0].textContent).toContain('Acme');
    });

    it('keeps one row at a time in single mode', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} selection="single" />
      );
      const ticks = screen.getByRole('checkbox', { name: 'Select row' });

      await ticks.first().click();
      await ticks.nth(1).click();

      expect(screen.getByRole('row', { selected: true }).elements()).toHaveLength(1);
    });

    it('ticks everything from the header, and unticks it again', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} selection="multiple" />
      );
      const all = screen.getByRole('checkbox', { name: 'Select all' });

      await all.click();
      expect(screen.getByRole('row', { selected: true }).elements()).toHaveLength(3);

      await all.click();
      expect(screen.getByRole('row', { selected: true }).elements()).toHaveLength(0);
    });

    it('says the header box is neither ticked nor empty when some rows are', async () => {
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={rows}
          getRowKey={key}
          selection="multiple"
          defaultSelected={['INV-01']}
        />
      );

      await expect
        .element(screen.getByRole('checkbox', { name: 'Select all' }))
        .toHaveAttribute('data-indeterminate');
    });

    it('leaves a row that cannot be chosen out of the tick-all', async () => {
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={rows}
          getRowKey={key}
          selection="multiple"
          isRowSelectable={(row) => row.customer !== 'Globex'}
        />
      );

      await screen.getByRole('checkbox', { name: 'Select all' }).click();

      expect(screen.getByRole('row', { selected: true }).elements()).toHaveLength(2);
    });

    it('takes the range between two rows when shift is held', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} selection="multiple" />
      );
      const ticks = screen.getByRole('checkbox', { name: 'Select row' });

      await ticks.first().click();
      // The rows the reader can see, from the one they pressed to this one.
      await ticks.nth(2).click({ modifiers: ['Shift'] });

      expect(screen.getByRole('row', { selected: true }).elements()).toHaveLength(3);
    });

    it('measures the range down the sorted order rather than the original one', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} selection="multiple" />
      );

      await screen.getByRole('button', { name: /Customer/ }).click();

      const ticks = screen.getByRole('checkbox', { name: 'Select row' });

      await ticks.first().click();
      await ticks.nth(1).click({ modifiers: ['Shift'] });

      // Acme and Globex, which are adjacent only once the table is sorted.
      const chosen = screen.getByRole('row', { selected: true }).elements();

      expect(chosen.map((row) => row.textContent)).toEqual([
        expect.stringContaining('Acme'),
        expect.stringContaining('Globex')
      ]);
    });

    it('keys a row by its place in `rows` without `getRowKey`, after a sort', async () => {
      const onSelectedChange = vi.fn();
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={rows}
          selection="multiple"
          onSelectedChange={onSelectedChange}
        />
      );

      await screen.getByRole('button', { name: /Customer/ }).click();
      // Acme, drawn first and second in `rows`.
      await screen.getByRole('checkbox', { name: 'Select row' }).first().click();

      expect(onSelectedChange).toHaveBeenCalledWith([1], [rows[1]]);

      const chosen = screen.getByRole('row', { selected: true }).elements();

      expect(chosen).toHaveLength(1);
      expect(chosen[0].textContent).toContain('Acme');
    });

    it('keys a row by its place in `rows` without `getRowKey`, on page two', async () => {
      const many = Array.from({ length: 15 }, (_, index) => ({
        id: `INV-${index}`,
        customer: `Customer ${index}`,
        total: index
      }));
      const onSelectedChange = vi.fn();
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={many}
          selection="multiple"
          paging="pages"
          pageSize={10}
          onSelectedChange={onSelectedChange}
        />
      );

      await screen.getByRole('button', { name: 'Page 2' }).click();
      await screen.getByRole('checkbox', { name: 'Select row' }).first().click();

      expect(onSelectedChange).toHaveBeenCalledWith([10], [many[10]]);

      // The first row of page one sits in the same place and is not the one
      // that was ticked.
      await screen.getByRole('button', { name: 'Page 1' }).click();

      expect(screen.getByRole('row', { selected: true }).elements()).toHaveLength(0);
    });

    it('hands every callback the row’s place in `rows` rather than on the screen', async () => {
      const onRowClick = vi.fn();
      const isRowSelectable = vi.fn(() => true);
      const drawn: number[] = [];
      const screen = await render(
        <PlDataTable
          columns={[
            {
              key: 'customer',
              header: 'Customer',
              sortable: true,
              render: (row, index) => {
                drawn.push(index);

                return row.customer;
              }
            }
          ]}
          rows={rows}
          getRowKey={key}
          selection="multiple"
          isRowSelectable={isRowSelectable}
          onRowClick={onRowClick}
        />
      );

      await screen.getByRole('button', { name: /Customer/ }).click();
      drawn.length = 0;
      isRowSelectable.mockClear();

      // A re-render, so the ticked row is drawn again.
      await screen.getByRole('checkbox', { name: 'Select row' }).first().click();
      (document.querySelector('tbody tr') as HTMLElement).click();

      expect(onRowClick).toHaveBeenCalledWith(rows[1], 1);
      expect(isRowSelectable).toHaveBeenCalledWith(rows[1], 1);
      // Acme: first on the screen, second in `rows`, and the only row the tick
      // changed, so the only one drawn again.
      expect(drawn).toEqual([1]);
    });

    it('does not activate the row when the tick is what was pressed', async () => {
      const onRowClick = vi.fn();
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={rows}
          getRowKey={key}
          selection="multiple"
          onRowClick={onRowClick}
        />
      );

      await screen.getByRole('checkbox', { name: 'Select row' }).first().click();

      expect(onRowClick).not.toHaveBeenCalled();
    });
  });

  describe('paging', () => {
    const many = Array.from({ length: 25 }, (_, index) => ({
      id: `INV-${index}`,
      customer: `Customer ${index}`,
      total: index
    }));

    it('hands out a page at a time', async () => {
      await render(
        <PlDataTable columns={columns} rows={many} getRowKey={key} paging="pages" pageSize={10} />
      );

      expect(customers()).toHaveLength(10);
    });

    it('steps to the next page', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={many} getRowKey={key} paging="pages" pageSize={10} />
      );

      await screen.getByRole('button', { name: 'Page 2' }).click();

      expect(customers()[0]).toBe('Customer 10');
    });

    it('goes back to the first page when the rows underneath change', async () => {
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={many}
          getRowKey={key}
          paging="pages"
          pageSize={10}
          searchable
        />
      );

      await screen.getByRole('button', { name: 'Page 2' }).click();
      await screen.getByRole('textbox').fill('Customer 1');

      // Page nine of a different set of rows is not where the reader was.
      expect(customers()[0]).toBe('Customer 1');
    });

    it('draws every row and no pager when it is scrolling', async () => {
      const screen = await render(<PlDataTable columns={columns} rows={many} getRowKey={key} />);

      expect(customers()).toHaveLength(25);
      expect(screen.getByRole('navigation').elements()).toHaveLength(0);
    });

    it('counts against `rowCount` when the pages are being cut elsewhere', async () => {
      const screen = await render(
        <PlDataTable
          columns={columns}
          rows={many.slice(0, 10)}
          getRowKey={key}
          paging="pages"
          pageSize={10}
          manual={['pages']}
          rowCount={90}
        />
      );

      // Nine pages from a table holding ten rows: the other eighty are the
      // server's, and the pager has to say they are there.
      await expect.element(screen.getByRole('button', { name: 'Page 9' })).toBeInTheDocument();
    });

    it('keys a row by its place in the whole set when the pages arrive one at a time', async () => {
      const onSelectedChange = vi.fn();
      const table = (page: number) => (
        <PlDataTable
          columns={columns}
          rows={many.slice((page - 1) * 10, page * 10)}
          paging="pages"
          pageSize={10}
          page={page}
          manual={['pages']}
          rowCount={25}
          selection="multiple"
          onSelectedChange={onSelectedChange}
        />
      );
      const screen = await render(table(1));

      await screen.getByRole('checkbox', { name: 'Select row' }).first().click();

      expect(onSelectedChange).toHaveBeenLastCalledWith([0], [many[0]]);

      await screen.rerender(table(2));

      // The first row of page two is not the row ticked on page one, although
      // both are the first row of the `rows` they arrived in.
      await expect.element(screen.getByRole('cell', { name: 'Customer 10' })).toBeInTheDocument();
      expect(screen.getByRole('row', { selected: true }).elements()).toHaveLength(0);

      await screen.getByRole('checkbox', { name: 'Select row' }).first().click();

      expect(onSelectedChange).toHaveBeenLastCalledWith([0, 10], [many[10]]);
    });
  });

  describe('a grid wider than its sheet', () => {
    /** Three plain columns of 300px, which a 200px sheet cannot hold, and none
        of which takes the focus. */
    const wide: PlDataTableColumn<Invoice>[] = columns.map((column) => ({
      ...column,
      sortable: false,
      width: 300
    }));
    const scrollerOf = () => document.querySelector('.table-under-test table')!.parentElement!;

    it('is a tab stop named by the caption while it scrolls', async () => {
      await render(
        <PlDataTable
          className="table-under-test"
          style={{ width: 200 }}
          columns={wide}
          rows={rows}
          getRowKey={key}
          caption="Open invoices"
        />
      );

      await expect.poll(() => scrollerOf().getAttribute('tabindex')).toBe('0');
      expect(scrollerOf()).toHaveAttribute('role', 'group');
      expect(scrollerOf()).toHaveAccessibleName('Open invoices');
    });

    it('is named by `label` when there is no caption, and so is the table', async () => {
      const screen = await render(
        <PlDataTable
          className="table-under-test"
          style={{ width: 200 }}
          columns={wide}
          rows={rows}
          getRowKey={key}
          label="Open invoices"
        />
      );

      await expect.poll(() => scrollerOf().getAttribute('tabindex')).toBe('0');
      expect(scrollerOf()).toHaveAccessibleName('Open invoices');
      await expect
        .element(screen.getByRole('table', { name: 'Open invoices' }))
        .toBeInTheDocument();
      expect(document.querySelector('.table-under-test')).not.toHaveAttribute('label');
    });

    it('names the table by `label` while everything fits', async () => {
      const screen = await render(
        <PlDataTable
          className="table-under-test"
          style={{ width: 1200 }}
          columns={wide}
          rows={rows}
          getRowKey={key}
          label="Open invoices"
        />
      );

      await expect
        .element(screen.getByRole('table', { name: 'Open invoices' }))
        .toBeInTheDocument();
      expect(scrollerOf()).not.toHaveAttribute('tabindex');
      expect(scrollerOf()).not.toHaveAttribute('aria-label');
    });

    it('keeps the caption as the name of a table that has a `label` too', async () => {
      const screen = await render(
        <PlDataTable
          className="table-under-test"
          columns={wide}
          rows={rows}
          getRowKey={key}
          caption="Open invoices"
          label="Something else"
        />
      );

      const table = screen.getByRole('table', { name: 'Open invoices' });

      await expect.element(table).toBeInTheDocument();
      expect(table.element()).not.toHaveAttribute('aria-label');
    });

    it('stops being one once everything fits', async () => {
      const table = (width: number) => (
        <PlDataTable
          className="table-under-test"
          style={{ width }}
          columns={wide}
          rows={rows}
          getRowKey={key}
          caption="Open invoices"
        />
      );
      const screen = await render(table(200));

      await expect.poll(() => scrollerOf().getAttribute('tabindex')).toBe('0');

      await screen.rerender(table(1200));

      await expect.poll(() => scrollerOf().getAttribute('tabindex')).toBeNull();
      expect(scrollerOf()).not.toHaveAttribute('role');
    });
  });

  describe('a thousand rows', () => {
    const many: Invoice[] = Array.from({ length: 1000 }, (_, index) => ({
      id: `INV-${index}`,
      customer: `Customer ${index}`,
      total: index
    }));

    it('draws again only the row a tick changed', async () => {
      let drawn = 0;
      const screen = await render(
        <PlDataTable
          columns={[
            {
              key: 'customer',
              header: 'Customer',
              render: (row) => {
                drawn += 1;

                return row.customer;
              }
            }
          ]}
          rows={many}
          getRowKey={key}
          selection="multiple"
        />
      );
      const ticks = screen.getByRole('checkbox', { name: 'Select row' });

      drawn = 0;
      await ticks.nth(500).click();

      await expect.element(ticks.nth(500)).toBeChecked();
      expect(drawn).toBe(1);

      drawn = 0;
      await ticks.nth(500).click();

      await expect.element(ticks.nth(500)).not.toBeChecked();
      expect(drawn).toBe(1);
    });

    it('draws no row again when its parent draws the same columns written inline', async () => {
      let drawn = 0;
      const customer = (row: Invoice) => {
        drawn += 1;

        return row.customer;
      };
      // A new array of new objects on every call, as `columns` written inline
      // in a parent's render is.
      const table = () => (
        <PlDataTable
          columns={[
            { key: 'id', header: <b>Invoice</b>, value: (row) => row.id },
            { key: 'customer', header: 'Customer', align: 'end', render: customer }
          ]}
          rows={many}
          getRowKey={key}
        />
      );
      const screen = await render(table());

      expect(drawn).toBe(many.length);

      drawn = 0;
      await screen.rerender(table());

      expect(drawn).toBe(0);
    });

    it('draws every row again when a column’s `render` is a new function', async () => {
      let drawn = 0;
      const table = (prefix: string) => (
        <PlDataTable
          columns={[
            {
              key: 'customer',
              header: 'Customer',
              render: (row) => {
                drawn += 1;

                return `${prefix}${row.customer}`;
              }
            }
          ]}
          rows={many}
          getRowKey={key}
        />
      );
      const screen = await render(table('A '));

      drawn = 0;
      await screen.rerender(table('B '));

      expect(drawn).toBe(many.length);
      expect(invoices()[999]).toBe('B Customer 999');
    });

    it('draws every row again when a column’s `align` changes', async () => {
      const customer = (row: Invoice) => row.customer;
      const table = (align: 'start' | 'end') => (
        <PlDataTable
          columns={[{ key: 'customer', header: 'Customer', align, render: customer }]}
          rows={many}
          getRowKey={key}
        />
      );
      const screen = await render(table('start'));

      await screen.rerender(table('end'));

      const cells = document.querySelectorAll<HTMLElement>('tbody td');

      expect(cells[0].style.textAlign).toBe('end');
      expect(cells[999].style.textAlign).toBe('end');
    });

    it('folds each row for the search once, however many keys are typed', async () => {
      let folded = 0;
      const screen = await render(
        <PlDataTable
          columns={[
            {
              key: 'customer',
              header: 'Customer',
              value: (row) => {
                folded += 1;

                return row.customer;
              }
            }
          ]}
          rows={many}
          getRowKey={key}
          searchable
        />
      );
      const field = screen.getByRole('textbox');

      await field.fill('9');
      await field.fill('99');
      await field.fill('999');

      expect(invoices()).toEqual(['Customer 999']);
      expect(folded).toBe(many.length);
    });
  });

  describe('loading', () => {
    it('marks the grid busy and draws bars in place of the rows', async () => {
      const screen = await render(
        <PlDataTable columns={columns} rows={rows} getRowKey={key} loading />
      );

      await expect.element(screen.getByRole('table')).toHaveAttribute('aria-busy', 'true');
      expect(screen.getByRole('cell', { name: 'Acme' }).elements()).toHaveLength(0);
    });
  });

  describe('the provider', () => {
    it('takes its words from the labels in scope', async () => {
      const screen = await render(
        <PlassProvider labels={{ selectAll: '전체 선택' }}>
          <PlDataTable columns={columns} rows={rows} getRowKey={key} selection="multiple" />
        </PlassProvider>
      );

      await expect.element(screen.getByRole('checkbox', { name: '전체 선택' })).toBeInTheDocument();
    });
  });

  describe('a ticked row that cannot be changed', () => {
    const table = (selected: React.Key[], onSelectedChange?: (keys: React.Key[]) => void) => (
      <PlDataTable
        columns={columns}
        rows={rows}
        getRowKey={key}
        selection="multiple"
        selected={selected}
        onSelectedChange={onSelectedChange}
        isRowSelectable={(row) => row.customer !== 'Globex'}
      />
    );

    it('is not counted as one of the rows the header box ticks', async () => {
      const onSelectedChange = vi.fn();
      const screen = await render(table(['INV-02', 'INV-01'], onSelectedChange));
      const all = screen.getByRole('checkbox', { name: 'Select all' });

      // Two rows are ticked and two can be, but one of those two is not.
      await expect.element(all).toHaveAttribute('data-indeterminate');

      await all.click();
      expect(onSelectedChange.mock.calls[0][0]).toEqual(['INV-02', 'INV-03', 'INV-01']);
    });

    it('does not keep the header box from saying every row is ticked', async () => {
      const screen = await render(table(['INV-01', 'INV-02', 'INV-03']));

      await expect.element(screen.getByRole('checkbox', { name: 'Select all' })).toBeChecked();
    });
  });
});
