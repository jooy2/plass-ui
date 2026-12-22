/**
 * The room a sheet leaves for the hardware.
 *
 * A module of its own because its sides are physical, and it is the one place a
 * component's spacing has to be. A camera cutout is on the left of a phone that
 * was turned to the left, whichever way the page reads, and `env()` names the
 * edge it is on. Everything else in the library is laid out in logical sides.
 */

import type { PlassSide } from '../types.js';

/**
 * 1rem between a floating sheet and the window, and the safe area on top of it,
 * so a page drawn to the edges of the screen does not put a sheet's actions
 * under a home indicator or its corner under a camera cutout.
 */
export const safeViewportPaddingClasses = /* @__PURE__ */ [
  'pt-[calc(1rem+env(safe-area-inset-top,0px))]',
  'pr-[calc(1rem+env(safe-area-inset-right,0px))]',
  'pb-[calc(1rem+env(safe-area-inset-bottom,0px))]',
  'pl-[calc(1rem+env(safe-area-inset-left,0px))]'
].join(' ');

/**
 * The safe area on each edge a sheet is flush against, inside the sheet: its
 * surface goes on to the edge of the screen and what is on it stands clear.
 *
 * The block edges are added to `--p-inset-y`, the sheet's own padding, which
 * `sheetInsetYClasses` sets and a sheet with no block padding leaves out. The
 * sheet has none on the inline edges, where its sections carry it.
 */
export const safeSheetClasses: Record<PlassSide, string> = {
  top: 'pt-[calc(var(--p-inset-y,0px)+env(safe-area-inset-top,0px))]',
  right: 'pr-[env(safe-area-inset-right,0px)]',
  bottom: 'pb-[calc(var(--p-inset-y,0px)+env(safe-area-inset-bottom,0px))]',
  left: 'pl-[env(safe-area-inset-left,0px)]'
};
