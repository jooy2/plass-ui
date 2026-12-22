'use client';

import * as React from 'react';
import { Field } from '@base-ui/react/field';
import { useDefaults } from '../../internal/defaults.js';
import {
  FormControl,
  leaveFormControl,
  useFormReport,
  useDisabled,
  useLabelReference
} from '../../internal/form.js';
import { glowPointerMove } from '../../internal/glow.js';
import { CloseIcon } from '../../internal/icons.js';
import { useLabels } from '../../internal/labels.js';
import { FieldNotch, notchShellStyle, resolveNotch } from '../../internal/notch.js';
import {
  controlTextLeadingClasses,
  disabledClasses,
  fieldSlots,
  focusRingClasses,
  gapClasses,
  glassClasses,
  hasContent,
  iconClasses,
  metaTextClasses,
  radiusClasses,
  readOnlyFilterClasses,
  sheetTitleClasses,
  stackGapClasses,
  targetClasses,
  transitionClasses
} from '../../internal/styles.js';
import type {
  PlassColor,
  PlassDensity,
  PlassElevation,
  PlassFieldLabelPlacement,
  PlassSize,
  PlassStyleProps,
  PlassVariant
} from '../../types.js';

/** Why a file was turned away. One reason per file, in the order they are checked. */
export type PlFileRejectionReason = 'type' | 'size' | 'count';

export interface PlFileRejection {
  file: File;
  reason: PlFileRejectionReason;
}

/** One drop, or one pick from the file dialog, as `onAdd` hands it over. */
export interface PlFileBatch {
  /** What the batch added to the list, in the order it arrived. */
  kept: File[];
  /** What it turned away, and why. */
  rejected: PlFileRejection[];
  /** Whether the files were dropped on the field or chosen in the dialog. */
  source: 'drop' | 'dialog';
}

export interface PlFilePickerProps
  extends
    PlassStyleProps,
    Omit<React.ComponentPropsWithoutRef<'div'>, 'color' | 'defaultValue' | 'title' | 'children'> {
  /** @default 'glass' */
  variant?: PlassStyleProps['variant'];
  /**
   * Drop shadow depth. `0` is the default — a dropzone is cut into the page
   * rather than floating over it.
   * @default 0
   */
  elevation?: PlassElevation;
  /**
   * Which files the browser's own picker offers, in the `accept` grammar —
   * `'image/*,.pdf'`. Dropped files are checked against it too, which the
   * attribute alone does not do.
   */
  accept?: string;
  /** Whether more than one file may be chosen. @default false */
  multiple?: boolean;
  /** The largest a single file may be, in bytes. */
  maxSize?: number;
  /**
   * How many files may be held at once. Implies `multiple`, and is checked
   * against what is already chosen rather than against one drop.
   */
  maxFiles?: number;
  /** The chosen files. Use with `onFilesChange` for a controlled picker. */
  value?: readonly File[];
  /** The initially chosen files, for an uncontrolled one. */
  defaultValue?: readonly File[];
  onFilesChange?: (files: File[]) => void;
  /**
   * Called with everything that was turned away, and why. Without it a rejected
   * file disappears silently, which is the single worst thing a dropzone does.
   */
  onReject?: (rejections: PlFileRejection[]) => void;
  /**
   * Called once per drop or dialog pick with what it kept and what it turned
   * away together, after `onReject` and `onFilesChange`. The place for a rule
   * that needs both halves, such as an error only when nothing in the batch
   * could be used. A batch with no file in it, and a removal, call nothing.
   */
  onAdd?: (batch: PlFileBatch) => void;
  /** The name of what the box collects. */
  label?: React.ReactNode;
  /**
   * Where the `label` goes — above the box, or in its top edge. `float` puts it
   * in the edge as well: the box always has words of its own where a floating
   * label would rest.
   * Falls back to the nearest `PlassProvider`, then to `top`.
   * @default 'top'
   */
  labelPlacement?: PlassFieldLabelPlacement;
  /** Helper text below the box. */
  description?: React.ReactNode;
  /** Error message below. Its presence also turns the picker invalid. */
  error?: React.ReactNode;
  /**
   * Forces the invalid state without a message — for when an external form
   * library owns the validity. Defaults to whether `error` has content.
   */
  invalid?: boolean;
  /** The line inside the box. Defaults to an English sentence. */
  title?: React.ReactNode;
  /** The line under it — what is accepted, how big, how many. */
  hint?: React.ReactNode;
  /** The glyph above the title. Pass `null` for a box with no picture in it. */
  icon?: React.ReactNode;
  /**
   * Lists the chosen files under the box, each with a way to remove it.
   * @default true
   */
  showList?: boolean;
  /**
   * Says under the box why files were turned away, one line per reason.
   *
   * On, because a dropzone that swallows a file without a word is the single
   * worst thing a dropzone does, and `onReject` alone leaves that to a caller
   * who has to remember. Turn it off when the app shows the same thing
   * somewhere of its own — `onReject` still fires either way.
   * @default true
   */
  showRejections?: boolean;
  /**
   * Accessible name of a file's remove button. Receives the file's name.
   * @default `Remove {name}`, from the label pack
   */
  removeLabel?: (name: string) => string;
  /**
   * Keeps a file let go beside the box from leaving the page. A browser opens a
   * file dropped where nothing takes it, in place of the page, or downloads
   * it, so a near miss throws away whatever the reader had filled in.
   *
   * While the picker is mounted and neither disabled nor read-only, a file
   * dragged over the rest of the page shows the no-drop pointer and is not
   * dropped. A drop target of the page that takes the file itself, another
   * picker or a native `<input type="file">` among them, is left alone, and so
   * is a drag that carries no file.
   * @default false
   */
  preventDocumentDrop?: boolean;
  /** Stretches to the width of the container. @default true */
  fullWidth?: boolean;
  /** Unavailable. */
  disabled?: boolean;
  /** The files are shown but cannot be added to or removed. */
  readOnly?: boolean;
  /** Whether a file must be chosen before the form is submitted. */
  required?: boolean;
  /** Identifies the field when a form is submitted. */
  name?: string;
  id?: string;
}

/**
 * The box's inner padding. Its own ladder rather than the sheet's, because a
 * dropzone is sized by the gesture it has to catch rather than by what is
 * written in it: a target the height of one line of text is a target you miss.
 */
const zonePaddingClasses: Record<PlassDensity, Record<PlassSize, string>> = {
  default: { xs: 'p-4', sm: 'p-5', md: 'p-6', lg: 'p-8', xl: 'p-10' },
  compact: { xs: 'p-2', sm: 'p-3', md: 'p-4', lg: 'p-5', xl: 'p-6' }
};

/**
 * The three materials, said the way a *container* says them — the sheet is
 * never dyed. What is dropped on it is other people's content.
 *
 * The dashed edge is the one thing all three share, and the one place the
 * library draws a line that is not solid. It is not decoration: a dashed
 * rectangle is the established sign for "this area accepts a drop", and a
 * dropzone that looks like a PlCard is a PlCard nobody tries to drop on.
 *
 * The edge is neutral at rest and takes the family only once the pointer is on
 * it, which is the same arrangement a `glass` PlButton has: the colour is what
 * happens when you engage with the thing, not what the thing is.
 */
const zoneRestClasses: Record<PlassVariant, string> = {
  solid: /* @__PURE__ */ [
    glassClasses,
    'border-2 border-dashed text-(--plass-fg) bg-(--plass-glass-press)',
    '[border-color:var(--plass-border)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]'
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'border-2 border-dashed text-(--plass-fg) bg-(--plass-glass)',
    '[border-color:var(--plass-border)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass)]'
  ].join(' '),
  ghost:
    'border-2 border-dashed text-(--plass-fg) bg-transparent [border-color:var(--plass-border)]'
};

const zoneHoverClasses: Record<PlassVariant, string> = {
  solid: 'hover:bg-(--plass-glass-hover) hover:[border-color:var(--p-line-hover)]',
  glass: 'hover:bg-(--plass-glass-hover) hover:[border-color:var(--p-line-hover)]',
  ghost: 'hover:bg-(--p-soft) hover:[border-color:var(--p-line-hover)]'
};

/**
 * The same edge again, for the notch to cut: 2px and dashed in all three
 * variants, which is what says "drop something here" before a word is read.
 *
 * A second copy of the border rules above rather than a share of them, because
 * what the notch draws is only the edge — the fill, the blur and the elevation
 * stay on the zone itself, and splitting the maps in two would leave every
 * future state to be remembered in two places anyway. These three lines are the
 * ones that have to agree, and a `PlFilePicker` test asserts that they do.
 */
const zoneEdgeClasses = /* @__PURE__ */ [
  'border-2 border-dashed [border-color:var(--plass-border)]',
  'group-hover/field:[border-color:var(--p-line-hover)]',
  'group-has-[:focus-visible]/field:[border-color:var(--p-ring)]'
].join(' ');

/** The same, while the box is locked: the edge stays and answers nothing. */
const zoneEdgeInertClasses = 'border-2 border-dashed [border-color:var(--plass-border)]';

/**
 * And while it is unavailable, dimmed to the degree the zone beside it is — the
 * edge is a sibling of the box rather than a child, so it does not inherit the
 * half-opacity `disabledClasses` puts on it.
 */
const zoneEdgeDisabledClasses = /* @__PURE__ */ [
  'border-2 border-dashed [border-color:var(--plass-border)] opacity-50',
  'forced-colors:[border-color:GrayText]'
].join(' ');

/** And while a file is over it, which is the one state a field does not have. */
const zoneEdgeOverClasses = 'border-2 border-dashed [border-color:var(--p-ring)]';

/**
 * While a file is over the box.
 *
 * A **replacement** for `zoneRestClasses`, variant for variant, rather than a
 * few utilities laid on top of it. Stacked, it did nothing at all: a plain
 * `bg-(--p-soft-hover)` and a plain `[border-color:var(--p-ring)]` are one
 * class each, exactly as the rest state's are, and two declarations of one
 * property at one specificity are settled by the order Tailwind emitted them
 * in — which put the rest state last and left the box with no answer to a file
 * being dragged onto it. `internal/notch` says the same thing about the edge,
 * and this is the other half of that rule.
 *
 * What it says: the sheet takes the family's wash, the dashed edge goes to the
 * ring colour, and a soft halo of the family spreads outside the box. The halo
 * is the one addition, and it is what makes the state readable from the corner
 * of the eye while somebody is looking at the file under their cursor rather
 * than at the box — a PlSlider's thumb marks being dragged the same way.
 *
 * Colour and depth only. A dropzone that grows or lifts under the pointer moves
 * the target while the reader is aiming at it.
 */
const zoneOverClasses: Record<PlassVariant, string> = {
  solid: /* @__PURE__ */ [
    glassClasses,
    'border-2 border-dashed text-(--plass-fg) bg-(--p-soft-hover)',
    '[border-color:var(--p-ring)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass),0_0_0_4px_var(--p-soft)]'
  ].join(' '),
  glass: /* @__PURE__ */ [
    glassClasses,
    'border-2 border-dashed text-(--plass-fg) bg-(--p-soft-hover)',
    '[border-color:var(--p-ring)]',
    '[box-shadow:var(--p-elev),var(--plass-gloss-glass),0_0_0_4px_var(--p-soft)]'
  ].join(' '),
  ghost: /* @__PURE__ */ [
    'border-2 border-dashed text-(--plass-fg) bg-(--p-soft-hover)',
    '[border-color:var(--p-ring)]',
    '[box-shadow:0_0_0_4px_var(--p-soft)]'
  ].join(' ')
};

function UploadIcon() {
  return (
    <svg viewBox="0 0 16 16" fill="none" aria-hidden="true">
      <path
        d="M8 10.5V2.75m0 0L5.25 5.5M8 2.75 10.75 5.5"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <path
        d="M2.75 9.75v1.75a1.75 1.75 0 0 0 1.75 1.75h7a1.75 1.75 0 0 0 1.75-1.75V9.75"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
    </svg>
  );
}

/**
 * `1.4 MB`, in the units a person reading a file list expects.
 *
 * Base 1000 rather than 1024, and `MB` rather than `MiB`: it is the number
 * every operating system's file browser shows, and a picker that disagrees with
 * the Finder about how big the file is has picked a fight it cannot win.
 */
export function formatFileSize(bytes: number): string {
  if (bytes < 1000) {
    return `${bytes} B`;
  }

  const units = ['kB', 'MB', 'GB', 'TB'];
  let value = bytes / 1000;
  let unit = 0;

  // Asked of the number that will be written: 999.6 kB is written as 1000, which
  // is a megabyte.
  while (Math.round(value) >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit += 1;
  }

  const short = value.toFixed(1);

  return `${Number(short) < 10 ? short : Math.round(value)} ${units[unit]}`;
}

/**
 * Whether a file matches an `accept` string.
 *
 * The browser applies `accept` to its own picker and to nothing else, so a file
 * that arrives by drag has never been checked against it. This is that check:
 * the same three forms the attribute takes — `.ext`, `type/subtype`, `type/*`.
 */
function matchesAccept(file: File, accept: string): boolean {
  const name = file.name.toLowerCase();
  const type = file.type.toLowerCase();

  return accept
    .split(',')
    .map((entry) => entry.trim().toLowerCase())
    .filter(Boolean)
    .some((entry) => {
      if (entry.startsWith('.')) {
        return name.endsWith(entry);
      }
      if (entry.endsWith('/*')) {
        return type.startsWith(entry.slice(0, -1));
      }
      return type === entry;
    });
}

/**
 * A box you drop files on, or click to open the file dialog.
 *
 * There is no Base UI primitive under this, and the fallback the library allows
 * — plain React and DOM — is the right one: a dropzone is a `<div>` listening
 * for four drag events and an `<input type="file">` it clicks for you. There is
 * no popup to position, no focus to trap and no roving anything.
 *
 * What that leaves is the part every hand-rolled dropzone gets wrong. The drag
 * counter is one: `dragenter` and `dragleave` both fire as the pointer crosses
 * a *child* of the zone, so a zone that toggles a boolean flickers the whole
 * time a file is dragged across its own contents. Counting them is the fix. The
 * other is `accept`, which the browser enforces on its own dialog and never on
 * a drop, so a dropzone that only sets the attribute accepts anything the
 * moment a file arrives by drag.
 *
 * The shell is a `<div>` and the pressable area inside it is a real `<button>`,
 * with the file list outside that button — the remove buttons cannot be nested
 * inside the browse button.
 */
export const PlFilePicker = /* @__PURE__ */ React.forwardRef<HTMLInputElement, PlFilePickerProps>(
  function PlFilePicker(
    {
      variant = 'glass',
      size: sizeProp,
      color: colorProp,
      density: densityProp,
      elevation = 0,
      accept,
      multiple = false,
      maxSize,
      maxFiles,
      value,
      defaultValue,
      onFilesChange,
      onReject,
      onAdd,
      label,
      labelPlacement: labelPlacementProp,
      description,
      error,
      invalid,
      title,
      hint,
      icon,
      showList = true,
      showRejections = true,
      removeLabel: removeLabelProp,
      preventDocumentDrop = false,
      fullWidth = true,
      disabled: disabledProp = false,
      readOnly = false,
      required = false,
      name,
      id,
      className,
      style,
      onDragEnter,
      onDragOver,
      onDragLeave,
      onDrop,
      'aria-label': ariaLabel,
      'aria-labelledby': ariaLabelledBy,
      'aria-describedby': ariaDescribedBy,
      ...props
    },
    ref
  ) {
    const defaults = useDefaults();
    const disabled = useDisabled(disabledProp);
    const labels = useLabels();
    const removeLabel = removeLabelProp ?? labels.removeItem;
    const size = sizeProp ?? defaults.size ?? 'md';
    const color = colorProp ?? defaults.color ?? 'primary';
    const density = densityProp ?? defaults.density ?? 'default';
    const labelPlacement = labelPlacementProp ?? defaults.labelPlacement ?? 'top';
    const { notched } = resolveNotch(labelPlacement, label, true);

    const inputRef = React.useRef<HTMLInputElement>(null);
    const buttonRef = React.useRef<HTMLButtonElement>(null);
    const controlRef = React.useRef<HTMLInputElement>(null);
    React.useImperativeHandle(ref, () => inputRef.current as HTMLInputElement);

    const [uncontrolled, setUncontrolled] = React.useState<File[]>(() => [...(defaultValue ?? [])]);
    // The copy is what stops a caller's array being the one held here, and it
    // has to be memoised: the handlers below close over this list, and a fresh
    // array every render would rebuild all of them every render.
    const files = React.useMemo(() => (value ? [...value] : uncontrolled), [value, uncontrolled]);

    // `dragenter`/`dragleave` fire for every child the pointer crosses, so a
    // boolean flickers the whole time a file is over the box. The depth counter
    // is the only thing that survives a zone with content in it.
    const dragDepth = React.useRef(0);
    const [over, setOver] = React.useState(false);

    /*
     * A drag can end without telling the box. Cancelled with Escape while it is
     * over the box, it sends no `dragleave` there in any engine, and a file
     * dragged in from outside the page sends no `dragend` either, so the count
     * stayed at one and the box stayed lit until the next drag left it.
     *
     * So while a file is over it, the box also listens for whatever means the
     * drag is over: a drop or a `dragend` anywhere in the page, the window
     * losing focus, and the pointer moving, which no engine reports while a
     * drag is under way. Not a `dragleave` with no `relatedTarget`: Chromium
     * and WebKit send one for a pointer that moves onto the page's own root,
     * which is still inside the window.
     */
    React.useEffect(() => {
      if (!over) {
        return undefined;
      }

      const end = () => {
        dragDepth.current = 0;
        setOver(false);
      };

      window.addEventListener('drop', end, true);
      window.addEventListener('dragend', end, true);
      window.addEventListener('pointermove', end, true);
      window.addEventListener('blur', end);

      return () => {
        window.removeEventListener('drop', end, true);
        window.removeEventListener('dragend', end, true);
        window.removeEventListener('pointermove', end, true);
        window.removeEventListener('blur', end);
      };
    }, [over]);

    /*
     * What the last batch turned away, grouped by reason.
     *
     * Held rather than derived, because a rejection is an event and not a
     * property of the value: the same list of files is a perfectly good list
     * whether or not somebody just tried to add a tenth one to it. It is
     * cleared by the next thing the reader does, below.
     */
    const [rejected, setRejected] = React.useState<Record<PlFileRejectionReason, number>>({
      type: 0,
      size: 0,
      count: 0
    });

    const hasError = hasContent(error);
    const isInvalid = invalid ?? hasError;
    // Invalid re-points the whole slot family at `danger`, so the edge, the ring
    // and the message all turn over together — the same wiring PlTextField uses.
    const family: PlassColor = isInvalid ? 'danger' : color;
    const inert = disabled || readOnly;
    const descriptionId = React.useId();
    const errorId = `${descriptionId}-error`;
    const labelId = `${descriptionId}-label`;
    const zoneId = id ?? `${descriptionId}-zone`;
    // What the zone's name starts with: a caller's `aria-labelledby`, else the
    // caller's `aria-label`, in the visible label's place, else the label. The
    // `aria-label` is read out of a hidden copy rather than set on the button,
    // where it would also stand in for the button's own words at the end of
    // the name. Both go to the button rather than to the wrapper the other
    // props land on, because a `<div>` with no role names nothing.
    const reference = useLabelReference(ariaLabel, ariaLabelledBy);
    const nameFrom = reference.labelledBy ?? (hasContent(label) ? labelId : undefined);

    /*
     * `preventDocumentDrop`. On the document and in the bubbling phase, so a
     * drop target the file reached first has had its say: the picker's own
     * listeners, another picker's, or anything else that cancels the event to
     * take the file, which leaves it `defaultPrevented`. A native file input
     * takes a dropped file by the browser's default action instead, which this
     * would cancel, so it is left out by name.
     *
     * `dropEffect = 'none'` is what turns the pointer into the no-drop sign,
     * and a drag whose last `dragover` answered `none` ends with no `drop` at
     * all. The `drop` listener is there for one that arrives anyway.
     */
    React.useEffect(() => {
      if (!preventDocumentDrop || inert) {
        return undefined;
      }

      const stray = (event: DragEvent) =>
        !event.defaultPrevented &&
        Boolean(event.dataTransfer?.types.includes('Files')) &&
        !(event.target instanceof HTMLInputElement && event.target.type === 'file');

      const refuse = (event: DragEvent) => {
        if (stray(event)) {
          event.preventDefault();
          event.dataTransfer!.dropEffect = 'none';
        }
      };

      const cancel = (event: DragEvent) => {
        if (stray(event)) {
          event.preventDefault();
        }
      };

      document.addEventListener('dragover', refuse);
      document.addEventListener('drop', cancel);

      return () => {
        document.removeEventListener('dragover', refuse);
        document.removeEventListener('drop', cancel);
      };
    }, [preventDocumentDrop, inert]);

    /*
     * The list is what a form submits. The input's own `files` only ever held
     * the last pick from the dialog: a dropped file was missing from it, a
     * removed or rejected one was still sent, and a second pick replaced the
     * first. So the list is written back into the input whenever it changes.
     * Setting `files` fires no `change`, so this does not feed itself.
     */
    const writeInput = React.useCallback((list: File[]) => {
      const input = inputRef.current;

      if (!input || typeof DataTransfer === 'undefined') {
        return;
      }

      const transfer = new DataTransfer();

      for (const file of list) {
        transfer.items.add(file);
      }

      input.files = transfer.files;
    }, []);

    React.useEffect(() => {
      writeInput(files);
    }, [files, writeInput]);

    // The files themselves, which the string a `Field` holds cannot carry.
    useFormReport(name, () => [...files], !disabled);

    const commit = React.useCallback(
      (next: File[]) => {
        if (!value) {
          setUncontrolled(next);
        }
        onFilesChange?.(next);
      },
      [onFilesChange, value]
    );

    /**
     * Sorts an incoming batch into kept and rejected.
     *
     * The count is checked against what is *already* held rather than against
     * the batch, which is the difference between "you may drop five files" and
     * "you may end up with five files" — only the second is what `maxFiles`
     * means.
     */
    const accepting = React.useCallback(
      (incoming: File[]) => {
        const kept: File[] = [];
        const rejections: PlFileRejection[] = [];
        const room = multiple ? (maxFiles ?? Number.POSITIVE_INFINITY) : 1;
        const held = multiple ? files.length : 0;

        for (const file of incoming) {
          if (accept && !matchesAccept(file, accept)) {
            rejections.push({ file, reason: 'type' });
          } else if (maxSize !== undefined && file.size > maxSize) {
            rejections.push({ file, reason: 'size' });
          } else if (held + kept.length >= room) {
            rejections.push({ file, reason: 'count' });
          } else {
            kept.push(file);
          }
        }

        return { kept, rejections };
      },
      [accept, files.length, maxFiles, maxSize, multiple]
    );

    const add = React.useCallback(
      (incoming: File[], source: PlFileBatch['source']) => {
        const { kept, rejections } = accepting(incoming);
        const tally: Record<PlFileRejectionReason, number> = { type: 0, size: 0, count: 0 };

        for (const rejection of rejections) {
          tally[rejection.reason] += 1;
        }

        setRejected(tally);

        if (rejections.length > 0) {
          onReject?.(rejections);
        }
        if (kept.length > 0) {
          commit(multiple ? [...files, ...kept] : kept);
        }

        // A drag that carried no file, or a dialog that changed nothing, is
        // no batch.
        if (incoming.length > 0) {
          onAdd?.({ kept, rejected: rejections, source });
        }
      },
      [accepting, commit, files, multiple, onAdd, onReject]
    );

    const clearRejected = React.useCallback(() => {
      setRejected((held) =>
        held.type || held.size || held.count ? { type: 0, size: 0, count: 0 } : held
      );
    }, []);

    /** One line per reason, in the order the rules are checked. */
    const reasons = (
      [
        ['type', labels.filesRejectedType],
        ['size', labels.filesRejectedSize],
        ['count', labels.filesRejectedCount]
      ] as const
    ).filter(([reason]) => rejected[reason] > 0);

    const browse = () => {
      if (inert) {
        return;
      }
      // A fresh attempt, so what the last one turned away stops being news.
      clearRejected();
      // Not cleared first: the input holds the list, and emptying it would
      // leave a form with nothing to submit if the dialog were then cancelled.
      // A file taken off the list is taken out of the input too, so picking it
      // again still fires `change`.
      inputRef.current?.click();
    };

    const zoneClassNames = [
      // `relative` because `.plass-glow` hangs its two light layers off
      // `::before`/`::after`.
      'relative flex w-full flex-col items-center justify-center text-center',
      'cursor-pointer select-none',
      zonePaddingClasses[density][size],
      radiusClasses[size],
      gapClasses[size],
      transitionClasses,
      iconClasses,
      // A notched zone has no ring: an outline is a rectangle and the label is
      // sitting on the edge it would be drawn along, so the edge itself takes
      // the family's colour instead. See `internal/notch`.
      notched ? '' : focusRingClasses,
      // An if/else rather than stacked variants: two Tailwind classes of equal
      // specificity resolve by their order in the generated stylesheet. The
      // drag-over state is in the chain for that reason and not as an extra
      // line below it.
      disabled
        ? `${disabledClasses[variant]} border-2 border-dashed`
        : readOnly
          ? `${zoneRestClasses[variant]} ${readOnlyFilterClasses} cursor-default`
          : over
            ? zoneOverClasses[variant]
            : zoneRestClasses[variant],
      // Dropped while a file is over the box, because a `hover:` wash is a
      // pseudo-class and would outrank the plain one the over state writes.
      !inert && !over ? zoneHoverClasses[variant] : '',
      // The interaction light, for the pointer walking over the box on its way
      // to press it. A file being dragged is not a pointer — a native drag
      // fires `dragover` rather than `pointermove` and sets no `:hover` — so
      // the drag-over state above is the whole of what marks that gesture, and
      // the two never overlap.
      !inert ? 'plass-glow' : ''
    ]
      .filter(Boolean)
      .join(' ');

    // The glyph is sized against the title under it, which is what the title's
    // own type scale on its slot does to the `em`: the box sets no font size
    // of its own, so against the inherited one the glyph was the same at every
    // `size` and changed with whatever the page around the picker set.
    const glyphClassName = `flex items-center text-(--p-accent) [&_svg]:size-[1.8em] ${sheetTitleClasses[size]}`;

    // One element for both placements: the zone is a button named by
    // `aria-labelledby`, so this is the span that `labelId` points at wherever
    // it is drawn.
    const labelNode = (
      <span
        id={labelId}
        className={[
          metaTextClasses[size],
          'font-semibold',
          disabled ? 'text-(--plass-muted-fg)' : 'text-(--plass-fg)'
        ].join(' ')}
      >
        {label}
      </span>
    );

    return (
      <Field.Root
        name={name}
        disabled={disabled}
        invalid={isInvalid}
        className={[
          'flex-col align-top',
          stackGapClasses[size],
          fullWidth ? 'flex w-full' : 'inline-flex',
          className ?? ''
        ]
          .filter(Boolean)
          .join(' ')}
        style={{ ...fieldSlots(family, elevation), ...style }}
        {...props}
        // The drag listeners belong to the whole field rather than to the
        // button: a drop is a gesture over an *area*, and the label above the
        // box, the file list under it and the messages under that are part of
        // the same area as far as the pointer is concerned. On this element as
        // well because it is the one every native attribute lands on, so an
        // event dispatched on what a `data-testid` finds reaches them, which an
        // event fired on an ancestor of the listeners never does. The caller's
        // own handlers run after them, on the same event.
        onDragEnter={(event) => {
          if (!inert) {
            event.preventDefault();
            dragDepth.current += 1;
            setOver(true);
          }
          onDragEnter?.(event);
        }}
        onDragOver={(event) => {
          if (!inert) {
            // Without this the browser navigates to the file instead of
            // dropping it, which is the default and is never what anybody wants.
            event.preventDefault();
            event.dataTransfer.dropEffect = 'copy';
          }
          onDragOver?.(event);
        }}
        onDragLeave={(event) => {
          if (!inert) {
            dragDepth.current = Math.max(0, dragDepth.current - 1);
            if (dragDepth.current === 0) {
              setOver(false);
            }
          }
          onDragLeave?.(event);
        }}
        onDrop={(event) => {
          if (!inert) {
            event.preventDefault();
            dragDepth.current = 0;
            setOver(false);
            add(Array.from(event.dataTransfer.files), 'drop');
          }
          onDrop?.(event);
        }}
      >
        {hasContent(label) && !notched ? labelNode : null}

        {/* The box and the list under it, at the gap `Field.Root` would have
            put between the two. */}
        <div className={`flex w-full flex-col ${stackGapClasses[size]}`}>
          <Field.Validity>
            {({ validity }) => {
              const failed = validity.valid === false;
              // Base UI's own message shows for a failure the caller did not
              // force with `invalid`.
              const message = !hasError && failed && !disabled && invalid !== true;
              const describedBy =
                [
                  ariaDescribedBy,
                  hasContent(description) || hasError ? descriptionId : null,
                  message ? errorId : null
                ]
                  .filter(Boolean)
                  .join(' ') || undefined;

              return (
                <FieldNotch
                  notched={notched}
                  size={size}
                  density={density}
                  variant={variant}
                  disabled={disabled}
                  readOnly={readOnly}
                  label={labelNode}
                  edgeClassName={
                    disabled
                      ? zoneEdgeDisabledClasses
                      : inert
                        ? zoneEdgeInertClasses
                        : over
                          ? zoneEdgeOverClasses
                          : zoneEdgeClasses
                  }
                >
                  {/* eslint-disable-next-line jsx-a11y/role-supports-aria-props -- ARIA 1.2 lists `aria-invalid` for input roles only, but browsers still expose it on a button and screen readers announce it, and this button is the only control the picker has */}
                  <button
                    ref={buttonRef}
                    type="button"
                    id={zoneId}
                    // The field's name, then the button's own words. Two pickers
                    // on one screen, a résumé and a cover letter, are otherwise
                    // read out as the same "Drop files here".
                    aria-labelledby={nameFrom ? `${nameFrom} ${zoneId}` : undefined}
                    disabled={disabled}
                    aria-describedby={describedBy}
                    aria-invalid={isInvalid || failed || undefined}
                    className={zoneClassNames}
                    style={notched ? notchShellStyle : undefined}
                    onPointerMove={glowPointerMove(!inert)}
                    onClick={browse}
                    onBlur={() => leaveFormControl(controlRef.current)}
                  >
                    {hasContent(icon) || icon === undefined ? (
                      <span className={glyphClassName}>
                        {icon === undefined ? <UploadIcon /> : icon}
                      </span>
                    ) : null}

                    <span className={`font-semibold ${sheetTitleClasses[size]}`}>
                      {title ?? labels.filePickerTitle}
                    </span>

                    {hasContent(hint) ? (
                      <span className={`text-(--plass-muted-fg) ${metaTextClasses[size]}`}>
                        {hint}
                      </span>
                    ) : null}
                  </button>
                </FieldNotch>
              );
            }}
          </Field.Validity>

          {/*
            The real control, kept off-screen rather than hidden: `display: none`
            and `visibility: hidden` both make an input unfocusable in some
            browsers, and this one still has to be reachable to a form. Whether
            it is `required` is the `FormControl`'s to say, below, so a form
            reports it once and a `PlForm` sees it at all.
          */}
          <input
            ref={inputRef}
            type="file"
            name={name}
            accept={accept}
            multiple={multiple}
            disabled={inert}
            tabIndex={-1}
            aria-hidden="true"
            className="absolute size-px overflow-hidden opacity-0 [clip-path:inset(50%)]"
            onChange={(event) => {
              add(Array.from(event.target.files ?? []), 'dialog');
              // The dialog's pick is in the input now. What was kept comes back
              // with the list; what was turned away has to leave it here, because
              // a batch with nothing kept changes no list and runs no effect.
              writeInput(files);
            }}
          />
          {showList && files.length > 0 ? (
            <ul
              role="list"
              className={`flex w-full flex-col ${stackGapClasses[size]} m-0 list-none p-0`}
            >
              {files.map((file, index) => (
                <li
                  key={`${file.name}-${file.size}-${file.lastModified}-${index}`}
                  className={[
                    'flex w-full items-center gap-2 px-2 py-1.5',
                    radiusClasses.xs,
                    controlTextLeadingClasses[size],
                    'bg-(--p-soft) text-(--plass-fg)'
                  ].join(' ')}
                >
                  <span className="min-w-0 flex-1 truncate">{file.name}</span>
                  <span
                    className={`shrink-0 text-(--plass-muted-fg) tabular-nums ${metaTextClasses[size]}`}
                  >
                    {formatFileSize(file.size)}
                  </span>
                  {inert ? null : (
                    <button
                      type="button"
                      aria-label={removeLabel(file.name)}
                      // `p-0` because a browser pads a button on every side,
                      // and `plass-ui/styles.css` does not reset that padding:
                      // the × would be squeezed narrower than it is tall, and
                      // in WebKit, whose padding is a pixel deeper below than
                      // above, sit half a pixel high.
                      className={[
                        targetClasses,
                        'inline-flex shrink-0 cursor-pointer items-center justify-center rounded-full p-0',
                        'size-[1.3em] text-(--plass-muted-fg) opacity-70',
                        '[transition:opacity_var(--plass-duration)_var(--plass-ease),color_var(--plass-duration)_var(--plass-ease)]',
                        'motion-reduce:[transition-duration:0ms]',
                        '[&_svg]:size-[0.9em]',
                        'hover:text-(--plass-fg) hover:opacity-100 focus-visible:opacity-100',
                        focusRingClasses
                      ].join(' ')}
                      onClick={() => {
                        clearRejected();
                        commit(files.filter((_, at) => at !== index));
                      }}
                    >
                      <CloseIcon />
                    </button>
                  )}
                </li>
              ))}
            </ul>
          ) : null}
        </div>

        {/*
          Why files were turned away, which `onReject` alone leaves to a caller
          who has to remember. `role="status"` rather than `alert`: a reader who
          just dropped a file is not being interrupted, they are being answered,
          and the polite queue is what lets the words arrive after the name of
          whatever they were doing.

          It is not `aria-invalid` and does not touch the family. What was
          rejected is not in the value, so the value is not wrong — the field
          holding four good files is a field holding four good files.
        */}
        {showRejections && reasons.length > 0 ? (
          <div
            role="status"
            className={`flex w-full flex-col ${metaTextClasses[size]} text-(--plass-danger-accent)`}
          >
            {reasons.map(([reason, say]) => (
              <span key={reason}>{say(rejected[reason])}</span>
            ))}
          </div>
        ) : null}

        {hasContent(description) && !hasError ? (
          <span id={descriptionId} className={`${metaTextClasses[size]} text-(--plass-muted-fg)`}>
            {description}
          </span>
        ) : null}

        {hasError ? (
          <span id={descriptionId} className={`${metaTextClasses[size]} text-(--p-accent)`}>
            {error}
          </span>
        ) : (
          <Field.Error id={errorId} className={`${metaTextClasses[size]} text-(--p-accent)`} />
        )}

        {/* No `name`: the file input submits the files, and the field's own
            `name` above is what a `PlForm`'s `errors` are matched against. */}
        <FormControl
          ref={controlRef}
          value={files.map((file) => file.name)}
          required={required && !readOnly}
          disabled={disabled}
          standIn={() => buttonRef.current}
        />

        {reference.node}
      </Field.Root>
    );
  }
);
