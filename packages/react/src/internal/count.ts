/**
 * How many of something to draw, from a `count` or a `lines` a caller handed
 * over.
 *
 * A fraction is a caller who divided something, and it is taken down to a whole
 * number. What is not a finite number at all is an average or a ratio over
 * nothing, and `Array.from` answers that with no items or by throwing. Both land
 * on one, because a control or a placeholder with nothing in it says nothing.
 */
export function wholeCount(count: number) {
  return Number.isFinite(count) ? Math.max(1, Math.floor(count)) : 1;
}
