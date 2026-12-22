/// Everything an app can do, behind one field.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/components/hot_keys/pl_hot_keys.dart';
import 'package:plass_ui/src/internal/editor.dart';
import 'package:plass_ui/src/internal/editor_selection.dart';
import 'package:plass_ui/src/internal/ink.dart';
import 'package:plass_ui/src/internal/inset_shadow.dart';
// The same vocabulary [PlHotKeys] draws, read rather than written.
import 'package:plass_ui/src/internal/keys.dart';
import 'package:plass_ui/src/internal/list_reveal.dart';
import 'package:plass_ui/src/internal/portal.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/search.dart';
import 'package:plass_ui/src/internal/surface.dart';
import 'package:plass_ui/src/theme/theme.dart';
import 'package:plass_ui/src/theme/tokens.dart';
import 'package:plass_ui/src/types.dart';

/// One thing the palette can do.
@immutable
class PlCommandItem {
  /// Creates a command.
  const PlCommandItem({
    required this.value,
    required this.label,
    this.description,
    this.icon,
    this.shortcut,
    this.group,
    this.keywords = const <String>[],
    this.disabled = false,
    this.onSelect,
  });

  /// What identifies the command.
  final String value;

  /// What the row says, and what the query is matched against.
  final String label;

  /// A second line under it — where the command goes, or what it changes.
  final String? description;

  /// A glyph before the label.
  final Widget? icon;

  /// The keystroke that does the same thing, set at the end of the row.
  ///
  /// Written the way [PlHotKeys] writes them, so `Mod` resolves per platform.
  /// The palette **does not bind it** — the app does.
  final String? shortcut;

  /// The heading this command sits under.
  ///
  /// Commands are drawn in the order they are given, and a heading is drawn
  /// each time the group changes — so a group's commands have to be listed
  /// together.
  final String? group;

  /// Extra words the query is matched against but that are never drawn.
  final List<String> keywords;

  /// In the list but not runnable.
  final bool disabled;

  /// What running it does.
  final VoidCallback? onSelect;
}

/// The sheet's width, per step.
const Map<PlassSize, double> _sheetWidth = <PlassSize, double>{
  PlassSize.xs: 384,
  PlassSize.sm: 448,
  PlassSize.md: 576,
  PlassSize.lg: 672,
  PlassSize.xl: 768,
};

/// The field's own height, and its own ladder.
///
/// A palette's field is not a control in a row of controls — it is the top of a
/// sheet and the one thing on screen, so it sits a step above the control
/// ladder for the same reason a browser's own command bar does.
const Map<PlassSize, double> _inputHeight = <PlassSize, double>{
  PlassSize.xs: 36,
  PlassSize.sm: 40,
  PlassSize.md: 48,
  PlassSize.lg: 56,
  PlassSize.xl: 64,
};

/// A row's gutter, and its own ladder rather than the sheet track.
const Map<PlassSize, double> _insetX = <PlassSize, double>{
  PlassSize.xs: 10,
  PlassSize.sm: 12,
  PlassSize.md: 14,
  PlassSize.lg: 16,
  PlassSize.xl: 20,
};

const Map<PlassSize, double> _rowPadY = <PlassSize, double>{
  PlassSize.xs: 4,
  PlassSize.sm: 6,
  PlassSize.md: 8,
  PlassSize.lg: 10,
  PlassSize.xl: 12,
};

/// Everything an application can do, behind one field.
///
/// ```dart
/// PlCommandPalette(
///   open: open,
///   onOpenChanged: (bool next) => setState(() => open = next),
///   items: const <PlCommandItem>[
///     PlCommandItem(value: 'new', label: 'New document', group: 'File'),
///   ],
/// )
/// ```
///
/// The shape a keyboard-first product takes once it has more actions than a
/// menu bar can hold: a reader types what they want instead of remembering
/// where it was put. It is not a [PlMenu] — a menu is a short list in one place
/// and every row is visible before you look for it — and not a [PlCombobox]:
/// what comes back is not a value, it is *something happening*.
class PlCommandPalette extends StatefulWidget {
  /// Creates a palette.
  const PlCommandPalette({
    required this.items,
    required this.open,
    this.onOpenChanged,
    this.onSelect,
    this.shortcut = 'Mod+K',
    this.width,
    this.maxHeight = 320,
    this.placeholder,
    this.emptyMessage,
    this.label,
    this.size,
    this.color,
    this.density,
    super.key,
  });

  /// Everything the palette can do.
  final List<PlCommandItem> items;

  /// Whether the palette is open.
  ///
  /// Required, and the one place this differs from the React build: there is no
  /// uncontrolled mode, because the thing that opens a palette is a key bound
  /// on the whole app and an app that binds one already holds the state.
  final bool open;

  /// Called when it opens or closes.
  final ValueChanged<bool>? onOpenChanged;

  /// Called when a command is run, after its own [PlCommandItem.onSelect]. The
  /// palette closes either way.
  final ValueChanged<PlCommandItem>? onSelect;

  /// The keystroke that opens the palette, bound on the keyboard.
  ///
  /// Written the way [PlHotKeys] writes them, so `Mod` is Command on a Mac and
  /// Control everywhere else. `null` binds nothing.
  final String? shortcut;

  /// How wide the sheet may get. `null` is the width [size] implies.
  final double? width;

  /// How tall the list may get before it scrolls.
  final double maxHeight;

  /// The placeholder in the field, and the name a screen reader gives the
  /// field, typed into or not. Falls back to the label pack's
  /// `commandPalettePlaceholder`.
  final String? placeholder;

  /// The line where the rows would be, when nothing matched. Falls back to the
  /// label pack's `empty`.
  final String? emptyMessage;

  /// The name a screen reader gives the sheet, which has no visible title.
  final String? label;

  /// The sheet's width, the field's height and the rows' type scale.
  final PlassSize? size;

  /// Semantic colour role. It reaches the highlight and the caret; the sheet is
  /// never dyed.
  final PlassColor? color;

  /// The height of a row, and nothing else.
  final PlassDensity? density;

  @override
  State<PlCommandPalette> createState() => _PlCommandPaletteState();
}

class _PlCommandPaletteState extends State<PlCommandPalette> with PlassEditorHandles {
  PlassSize get _size => widget.size ?? PlassTheme.sizeOf(context) ?? PlassSize.md;
  PlassColor get _color => widget.color ?? PlassTheme.colorOf(context) ?? PlassColor.primary;
  PlassDensity get _density =>
      widget.density ?? PlassTheme.densityOf(context) ?? PlassDensity.standard;

  final TextEditingController _query = TextEditingController();
  final FocusNode _field = FocusNode(debugLabel: 'PlCommandPalette');

  /// The search field's editor, which a screen reader's tap and focus are
  /// handed to.
  final GlobalKey<EditableTextState> _editor = GlobalKey<EditableTextState>();
  final ScrollController _scroll = ScrollController();
  final PlassRowReveal _reveal = PlassRowReveal();
  int _highlighted = 0;

  /// What each item is searched by, worked out once rather than on every build
  /// and every key.
  List<PlCommandItem>? _searchedItems;
  List<String> _haystacks = const <String>[];

  /// The last filter, kept until the query changes or the parent rebuilds. A
  /// pointer moving over the rows rebuilds the sheet, and that is no reason to
  /// search again.
  List<PlCommandItem>? _filteredItems;
  String? _filteredNeedle;
  List<PlCommandItem> _filteredRows = const <PlCommandItem>[];

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);

    // A palette built open asks for the field as one opened later does. An app
    // that builds the palette only while it is open always builds it open.
    if (widget.open) {
      _focusField();
    }
  }

  @override
  void didUpdateWidget(PlCommandPalette oldWidget) {
    super.didUpdateWidget(oldWidget);

    // A parent that rebuilt may have changed its items in place, so the search
    // is only trusted between rebuilds of the palette's own.
    _searchedItems = null;
    _filteredItems = null;

    if (widget.open && !oldWidget.open) {
      _highlighted = 0;
      _focusField();
    }

    // The query is dropped on the way *out* rather than on the way in, so the
    // sheet never flashes the last search as it fades.
    if (!widget.open && oldWidget.open) {
      _query.clear();
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _query.dispose();
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Puts the focus in the field once this frame is over, as the React input's
  /// `autoFocus` does.
  ///
  /// The sheet is not in the tree yet, because the portal lifts it after this
  /// frame, and a field that is not in the tree keeps the request until it
  /// joins. The portal then asks its own scope for the focus, and a scope hands
  /// that on to the child that last asked for it. Without the request the scope
  /// keeps the focus itself: the arrows, `Enter` and `Escape` still work,
  /// because they are read off the keyboard, but typed words go nowhere.
  void _focusField() {
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && widget.open) {
        _field.requestFocus();
      }
    });
  }

  /// Everything the palette listens to, in one place.
  ///
  /// The opener is read with the same vocabulary [PlHotKeys] draws — a shortcut
  /// a widget displays and a shortcut it binds must be spelled the same way, or
  /// the cap on the screen is a claim nobody checked.
  ///
  /// The list keys are here rather than in a [Shortcuts] scope for a reason
  /// that only shows up in this component: the field has the focus, and an
  /// [EditableText] consumes the arrow keys and Enter itself. Reading them
  /// before the focus system does is the only way the field can keep every
  /// character while the list keeps its own four keys.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return false;
    }

    if (!widget.open) {
      final String? shortcut = widget.shortcut;

      if (shortcut == null || !plassMatchesHotKey(shortcut, event)) {
        return false;
      }

      widget.onOpenChanged?.call(true);

      return true;
    }

    final LogicalKeyboardKey key = event.logicalKey;
    final List<PlCommandItem> rows = _filtered;

    if (key == LogicalKeyboardKey.arrowDown) {
      _move(1, rows);
      return true;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      _move(-1, rows);
      return true;
    }

    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      if (rows.isNotEmpty) {
        _run(rows[_highlighted.clamp(0, rows.length - 1)]);
      }
      return true;
    }

    if (key == LogicalKeyboardKey.escape) {
      widget.onOpenChanged?.call(false);
      return true;
    }

    return false;
  }

  List<PlCommandItem> get _filtered {
    final String needle = searchText(_query.text);
    final List<PlCommandItem> items = widget.items;

    if (needle.isEmpty) return items;

    if (identical(items, _filteredItems) && needle == _filteredNeedle) {
      return _filteredRows;
    }

    if (!identical(items, _searchedItems)) {
      _searchedItems = items;
      _haystacks = <String>[
        for (final PlCommandItem item in items)
          searchHaystack(<String?>[item.label, item.group, ...item.keywords]),
      ];
    }

    _filteredItems = items;
    _filteredNeedle = needle;
    _filteredRows = <PlCommandItem>[
      for (int index = 0; index < items.length; index += 1)
        if (_haystacks[index].contains(needle)) items[index],
    ];

    return _filteredRows;
  }

  void _run(PlCommandItem item) {
    if (item.disabled) return;

    item.onSelect?.call();
    widget.onSelect?.call(item);
    widget.onOpenChanged?.call(false);
  }

  void _move(int by, List<PlCommandItem> rows) {
    if (rows.isEmpty) return;

    setState(() {
      _highlighted = (_highlighted.clamp(0, rows.length - 1) + by).clamp(0, rows.length - 1);
    });
    _reveal.reveal(_scroll, _highlighted, rows.length);
  }

  @override
  Widget build(BuildContext context) {
    final PlassTokens tokens = PlassTheme.of(context);
    final List<PlCommandItem> rows = _filtered;
    final int highlighted = rows.isEmpty ? -1 : _highlighted.clamp(0, rows.length - 1);

    return PlassPortal(
      open: widget.open,
      modal: true,
      barrierColor: tokens.scrim,
      onDismiss: () => widget.onOpenChanged?.call(false),
      label: widget.label ?? PlassTheme.labelsOf(context).commandPalette,
      // The field takes the focus as the palette opens, so on a phone the soft
      // keyboard comes up with it. The sheet stands in what the keyboard leaves,
      // and its list gives way where that is short.
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Align(
          alignment: const Alignment(0, -0.6),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.width ?? _sheetWidth[_size]!),
              child: _sheet(tokens, rows, highlighted),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(PlassTokens tokens, List<PlCommandItem> rows, int highlighted) {
    final PlassSize size = _size;
    final double inset = _insetX[size]!;
    final PlassTextScale text = controlTextLeading[size]!;
    final String placeholderText =
        widget.placeholder ?? PlassTheme.labelsOf(context).commandPalettePlaceholder;

    final Widget field = SizedBox(
      height: _inputHeight[size]!,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          // The placeholder's words name the editor's own node, as the React
          // input takes its name from its placeholder, and the name stays once
          // something is typed and the placeholder is gone.
          child: Semantics(
            label: placeholderText,
            // A screen reader's tap and focus, which the editor answers neither
            // of on its own. A screen reader on the web does nothing but move
            // the focus onto the field's `<input>`.
            onTap: () => plassTapEditor(_editor),
            onFocus: () => plassFocusEditor(_editor),
            // A press on the text asks for the keyboard, which the editor does
            // only when the press moves the caret.
            child: PlassEditorPress(
              editor: _editor,
              enabled: true,
              child: PlassEditorArrows(
                editor: _editor,
                vertical: false,
                child: EditableText(
                  key: _editor,
                  controller: _query,
                  focusNode: _field,
                  onChanged: (String _) {
                    setState(() => _highlighted = 0);
                    _reveal.reveal(_scroll, 0, _filtered.length);
                  },
                  style: TextStyle(color: tokens.fg, fontSize: text.size, height: text.height),
                  cursorColor: tokens.family(_color).accent,
                  backgroundCursorColor: tokens.mutedFg,
                  selectionColor: tokens.family(_color).softPress,
                  rendererIgnoresPointer: true,
                  selectionControls: plassSelectionControls(context, tokens.family(_color).accent),
                  contextMenuBuilder: plassEditorMenuBuilder(context),
                  showSelectionHandles: editorHandles,
                  onSelectionChanged: noteEditorSelection,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Off the semantics tree, since the field already carries its words as its
    // name, and a node of its own beside the field would read them twice.
    final Widget placeholder = ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            placeholderText,
            style: TextStyle(color: tokens.mutedFg, fontSize: text.size, height: text.height),
          ),
        ),
      ),
    );

    return PlassSurfaceBox(
      surface: PlassSurface(
        fill: tokens.glassPress,
        border: Border.all(color: tokens.glassLine, width: hairline),
        ink: tokens.fg,
        blur: true,
        insets: <PlassInsetShadow>[tokens.glossGlass],
        shadows: tokens.elevation(3),
      ),
      borderRadius: BorderRadius.circular(tokens.radii[size]!),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: tokens.glassLine, width: hairline),
              ),
            ),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _query,
                    builder: (BuildContext context, TextEditingValue value, Widget? child) =>
                        value.text.isEmpty ? placeholder : const SizedBox.shrink(),
                  ),
                ),
                field,
              ],
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: inset, vertical: 24),
              child: Text(
                widget.emptyMessage ?? PlassTheme.labelsOf(context).empty,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.mutedFg, fontSize: metaText[size]!),
              ),
            )
          else
            Flexible(child: _list(tokens, rows, highlighted)),
        ],
      ),
    );
  }

  Widget _list(PlassTokens tokens, List<PlCommandItem> rows, int highlighted) {
    final PlassSize size = _size;
    final double inset = _insetX[size]!;
    final PlassTextScale text = controlTextLeading[size]!;
    final double padY = _rowPadY[_density == PlassDensity.compact ? PlassSize.xs : size]!;

    final List<_Entry> entries = <_Entry>[
      for (int index = 0; index < rows.length; index += 1) ...<_Entry>[
        if (rows[index].group != null && (index == 0 || rows[index - 1].group != rows[index].group))
          (heading: rows[index].group, row: index),
        (heading: null, row: index),
      ],
    ];

    Widget entry(int at) {
      final _Entry one = entries[at];
      final String? heading = one.heading;

      if (heading != null) {
        return Padding(
          padding: EdgeInsetsDirectional.only(start: inset, end: inset, top: 8, bottom: 4),
          child: Text(
            heading,
            style: TextStyle(
              color: tokens.mutedFg,
              fontSize: metaText[size]!,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }

      final int index = one.row;
      final Widget row = _Row(
        item: rows[index],
        highlighted: index == highlighted,
        size: size,
        color: _color,
        density: _density,
        onHover: () {
          if (_highlighted != index) {
            setState(() => _highlighted = index);
          }
        },
        onRun: () => _run(rows[index]),
      );

      // Every row is marked, lit or not, so a row keeps its place in the tree as
      // the highlight moves and its fill and ink ease rather than starting over.
      return _reveal.mark(index: index, marked: index == highlighted, child: row);
    }

    // A list that cannot fit is built as it scrolls, so a palette of thousands
    // of commands builds the few on screen rather than all of them on every
    // key. The shortest a row can be decides it: past the height the sheet
    // allows, the list fills that height anyway. A shorter list keeps its own
    // height, which a lazy list cannot measure.
    final double shortest = text.size * text.height + padY * 2;

    if (rows.length * shortest > widget.maxHeight) {
      return SizedBox(
        height: widget.maxHeight,
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.all(4),
          itemCount: entries.length,
          itemBuilder: (BuildContext context, int at) => entry(at),
        ),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      child: SingleChildScrollView(
        controller: _scroll,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[for (int at = 0; at < entries.length; at += 1) entry(at)],
          ),
        ),
      ),
    );
  }
}

/// One entry of the list: a group's heading, or the row at [row] in the
/// filtered commands.
typedef _Entry = ({String? heading, int row});

/// One command.
class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.highlighted,
    required this.size,
    required this.color,
    required this.density,
    required this.onHover,
    required this.onRun,
  });

  final PlCommandItem item;
  final bool highlighted;
  final PlassSize size;
  final PlassColor color;
  final PlassDensity density;
  final VoidCallback onHover;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    final PlassTokens tokens = PlassTheme.of(context);
    final PlassColorFamily family = tokens.family(color);
    final PlassTextScale text = controlTextLeading[size]!;
    final double inset = _insetX[size]!;
    final double padY = _rowPadY[density == PlassDensity.compact ? PlassSize.xs : size]!;
    final Color ink = item.disabled
        ? tokens.mutedFg
        : highlighted
        ? family.accent
        : tokens.fg;

    Widget row = Padding(
      padding: EdgeInsets.symmetric(horizontal: inset, vertical: padY),
      child: Row(
        spacing: 12,
        children: <Widget>[
          ?item.icon,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Eased as the highlight arrives and leaves, with the fill under
                // it. Only the label: the description keeps its muted ink.
                PlassInk(
                  color: ink,
                  icons: false,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: text.size, height: text.height),
                  ),
                ),
                if (item.description != null)
                  Text(
                    item.description!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: tokens.mutedFg, fontSize: metaText[size]!),
                  ),
              ],
            ),
          ),
          if (item.shortcut != null) PlHotKeys(keys: item.shortcut!, size: PlassSize.xs),
        ],
      ),
    );

    // The family's hover tint, as the React row's `--p-soft-hover` is and as a
    // `PlSelect` or a `PlMenu` row is washed.
    row = PlassSurfaceBox(
      surface: PlassSurface(
        fill: highlighted && !item.disabled ? family.softHover : null,
        ink: ink,
      ),
      borderRadius: BorderRadius.circular(tokens.radii[size]!),
      child: row,
    );

    // One node, named by what the row draws: the label, the description and
    // the shortcut's keys, which is the name the React option takes from its
    // text. A `label` of its own on top would have the label read twice, and
    // the merge is what keeps a key cap that names itself, such as `⌘`, in the
    // row rather than beside it.
    if (item.disabled) {
      return MergeSemantics(child: Semantics(button: true, enabled: false, child: row));
    }

    return MergeSemantics(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        // Only a pointer that moves lights a row, as Base UI lights one on a
        // pointer move and never for a pointer at rest. A row the keys scroll
        // under a resting pointer, or a palette that opens under one, is
        // entered all the same, and an enter would take the light from where
        // the keys or the opening put it.
        onHover: (PointerHoverEvent event) => onHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onRun,
          child: Semantics(button: true, selected: highlighted, child: row),
        ),
      ),
    );
  }
}
