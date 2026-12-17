/// A field you can type into and also choose from.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/components/chip/pl_chip.dart';
import 'package:plass_ui/src/internal/adornment.dart';
import 'package:plass_ui/src/internal/anchored.dart';
import 'package:plass_ui/src/internal/arrows.dart';
import 'package:plass_ui/src/internal/editor.dart';
import 'package:plass_ui/src/internal/editor_selection.dart';
import 'package:plass_ui/src/internal/fieldset.dart';
import 'package:plass_ui/src/internal/focus_ring.dart';
import 'package:plass_ui/src/internal/icons.dart';
import 'package:plass_ui/src/internal/ink.dart';
import 'package:plass_ui/src/internal/inset_shadow.dart';
import 'package:plass_ui/src/internal/keys.dart';
import 'package:plass_ui/src/internal/list_reveal.dart';
import 'package:plass_ui/src/internal/notch.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/surface.dart';
import 'package:plass_ui/src/internal/target.dart';
import 'package:plass_ui/src/theme/theme.dart';
import 'package:plass_ui/src/theme/tokens.dart';
import 'package:plass_ui/src/types.dart';

/// How tall the list is allowed to get before it scrolls.
const double _maxPopupHeight = 320;

/// The room the popup keeps around its rows.
const double _popupInset = 4;

/// A row's vertical padding.
const double _rowPaddingY = 6;

/// The room the tick keeps at the leading edge of a row.
const double _tickGutter = 28;

/// How far the list stands off the field.
const double _standoff = 6;

/// Between the chips in a full field.
const double _chipGap = 4;

/// And between the last chip and where typing starts.
///
/// The gap above is the distance between two things of the same kind, and it is
/// too little between a chip and a caret: the query reads as another chip's
/// label rather than as the field's own text.
const double _afterChips = 6;

/// Moves the highlight through the list.
class _MoveIntent extends Intent {
  const _MoveIntent(this.by);

  final int by;
}

/// Opens a closed list from a remote's Select key, under directional
/// navigation, where the arrows do not open it.
class _OpenIntent extends Intent {
  const _OpenIntent();
}

/// Escape: closes the list, or with the list closed and
/// [PlCombobox.clearOnEscape] on empties a field that holds a value, and with
/// neither to do hands the [DismissIntent] on to whatever the field sits in, a
/// modal or a page that binds it too.
///
/// Handed on rather than merely disabled. The text field under the focus
/// answers Escape with a [DismissIntent] of its own, which goes to the nearest
/// action above it, and a disabled one there stops it: the modal round the
/// field would never hear it. It is handed on from the combobox's own context,
/// above the list's layer as well, so a closed list does not stop it either.
class _EscapeAction<T> extends Action<DismissIntent> {
  _EscapeAction(this._state);

  final _PlComboboxState<T> _state;

  /// What the field sits in answers Escape with, if anything does.
  Action<DismissIntent>? get _outer {
    return _state.mounted ? Actions.maybeFind<DismissIntent>(_state.context) : null;
  }

  @override
  bool isEnabled(DismissIntent intent) {
    return _state._escapable || (_outer?.isEnabled(intent) ?? false);
  }

  @override
  Object? invoke(DismissIntent intent) {
    if (_state._escapable) {
      _state._escape();

      return null;
    }

    return Actions.maybeInvoke<DismissIntent>(_state.context, intent);
  }
}

/// When a row of a [PlCombobox] lights up on its own, so Enter takes it
/// without an arrow key first.
///
/// One enum rather than React's `boolean | 'always'`, because Dart has no
/// union type.
enum PlComboboxHighlight {
  /// Nothing lights up until an arrow key or the pointer lights a row.
  none,

  /// The first row lights up as the query changes, and so does the first of
  /// the options that arrive after it, for a list filled after the reader
  /// stopped typing.
  query,

  /// As [query], and the first row also lights up whenever the open list has
  /// rows and none is lit: as it opens with nothing typed, and once the
  /// pointer has left it.
  always,
}

/// One choice.
///
/// The same description a [PlSelectOption] is, with one difference: the label is
/// a `String` rather than a widget, because the filter types against it and it
/// is written into a text field, and neither of those can be done to a widget.
/// [content] is where a row draws more than that.
@immutable
class PlComboboxOption<T> {
  /// Creates an option.
  const PlComboboxOption({
    required this.value,
    required this.label,
    this.content,
    this.disabled = false,
  });

  /// What the combobox holds, and what it reports.
  final T value;

  /// Shown in the list, in the field and on the chip, and what the filter reads.
  final String label;

  /// What the row draws in place of [label]: a thumbnail, a glyph, a second
  /// line.
  ///
  /// The label is still what is filtered, written into the field and put on
  /// the chip, and what the content says is what a screen reader reads for the
  /// row, so keep the label's words in it.
  final Widget? content;

  /// Unavailable, but still listed — the option exists, it just cannot be taken.
  final bool disabled;
}

/// A field you can type into and also choose from.
///
/// ```dart
/// PlCombobox<String>(
///   label: const Text('Framework'),
///   value: framework,
///   onChanged: (String? next) => setState(() => framework = next),
///   options: const <PlComboboxOption<String>>[
///     PlComboboxOption<String>(value: 'react', label: 'React'),
///     PlComboboxOption<String>(value: 'vue', label: 'Vue'),
///   ],
/// )
/// ```
///
/// The shell is a [PlTextField]'s wearing a chevron, exactly as a [PlSelect]'s
/// trigger is — the three have to be indistinguishable in a form or the form
/// looks assembled rather than designed. What is different is what the text
/// does: it filters the list, and — when [onCreate] is given — it can become the
/// value itself, offered as its own row at the end of the list rather than
/// committed silently when focus leaves.
///
/// [PlCombobox.multiple] is the other half: the chosen values become [PlChip]s
/// inside the field and the field goes on filtering after each one, so a set of
/// tags is built without the list ever closing.
///
/// Needs an [Overlay] above it, which `WidgetsApp` with a navigator and
/// `MaterialApp` both provide.
class PlCombobox<T> extends StatefulWidget {
  /// Creates a combobox holding one value.
  const PlCombobox({
    required this.options,
    required this.value,
    this.onChanged,
    this.onCreate,
    this.customLabel,
    this.onQueryChanged,
    this.filter,
    this.autoHighlight = PlComboboxHighlight.query,
    this.clearOnEscape = false,
    this.placeholder,
    this.emptyMessage,
    this.limit,
    this.clearable = false,
    this.clearLabel,
    this.openLabel,
    this.removeLabel,
    this.hotKeys,
    this.variant = PlassVariant.glass,
    this.size,
    this.color,
    this.density,
    this.elevation = 0,
    this.label,
    this.labelPlacement,
    this.description,
    this.error,
    this.invalid,
    this.startIcon,
    this.fullWidth = false,
    this.readOnly = false,
    this.disabled = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    super.key,
  }) : values = const <Never>[],
       onValuesChanged = null,
       multiple = false,
       assert(
         elevation >= plassElevationMin && elevation <= plassElevationMax,
         'elevation must be between $plassElevationMin and $plassElevationMax',
       );

  /// Creates a combobox holding a set of values, drawn as chips in the field.
  ///
  /// [value] is the set and [onChanged] is called with the whole new set. They
  /// keep the single form's names, as [PlSelect.multiple]'s do, and reach the
  /// widget as [values] and [onValuesChanged].
  const PlCombobox.multiple({
    required this.options,
    List<T>? value,
    @Deprecated(
      'Use value, the name the single form and PlSelect.multiple use. '
      'Will be removed in 2.0.0.',
    )
    List<T>? values,
    ValueChanged<List<T>>? onChanged,
    this.onCreate,
    this.customLabel,
    this.onQueryChanged,
    this.filter,
    this.autoHighlight = PlComboboxHighlight.query,
    this.clearOnEscape = false,
    this.placeholder,
    this.emptyMessage,
    this.limit,
    this.clearable = false,
    this.clearLabel,
    this.openLabel,
    this.removeLabel,
    this.hotKeys,
    this.variant = PlassVariant.glass,
    this.size,
    this.color,
    this.density,
    this.elevation = 0,
    this.label,
    this.labelPlacement,
    this.description,
    this.error,
    this.invalid,
    this.startIcon,
    this.fullWidth = false,
    this.readOnly = false,
    this.disabled = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    super.key,
  }) : value = null,
       values = value ?? values ?? const <Never>[],
       onChanged = null,
       onValuesChanged = onChanged,
       multiple = true,
       assert(value != null || values != null, 'PlCombobox.multiple needs a value.'),
       assert(value == null || values == null, 'Pass value, and not values as well.'),
       assert(
         elevation >= plassElevationMin && elevation <= plassElevationMax,
         'elevation must be between $plassElevationMin and $plassElevationMax',
       );

  /// The choices, in order. The filter reads their labels.
  final List<PlComboboxOption<T>> options;

  /// The chosen value, or `null` for none. Single mode only.
  final T? value;

  /// Called with the value that was chosen. Single mode only.
  final ValueChanged<T?>? onChanged;

  /// The chosen values. Given to [PlCombobox.multiple] as its `value`.
  final List<T> values;

  /// Called with the new set. `PlCombobox.multiple` only.
  final ValueChanged<List<T>>? onValuesChanged;

  /// Whether this is the multiple form. Set by the constructor.
  final bool multiple;

  /// Turns what was typed into a value, and **passing it is what allows one**.
  ///
  /// This is Flutter's `allowCustom`, and it is a callback rather than a flag
  /// for a reason the React build does not have: there a value is always a
  /// `string` or a `number`, so the field can build one out of the query on its
  /// own. Here it is a `T`, and only the caller knows how to make one — so the
  /// permission and the recipe are the same parameter.
  ///
  /// For a `PlCombobox<String>` that is `(String query) => query`.
  final T Function(String query)? onCreate;

  /// What the row offering that value says. Receives the trimmed query.
  final Widget Function(String query)? customLabel;

  /// Called as the text changes — the filter query, not the value.
  final ValueChanged<String>? onQueryChanged;

  /// Which options a query keeps.
  ///
  /// Left out, an option stays while its label contains the query, with case
  /// folded. For a list a server has already searched, which may have matched
  /// an option on a spelling its label does not have, keep every option as
  /// given with `(_, _) => true`.
  ///
  /// Receives the trimmed query, and is not asked about the row that offers
  /// what was typed: that row is the query itself, and always stays.
  final bool Function(PlComboboxOption<T> option, String query)? filter;

  /// When a row lights up on its own, so Enter takes it without an arrow key
  /// first. The default, [PlComboboxHighlight.query], also lights the first of
  /// the options that arrive after the query changed.
  final PlComboboxHighlight autoHighlight;

  /// Whether Escape with the list closed empties the field.
  ///
  /// Off by default, so a stray Escape cannot take every chip off, and the key
  /// goes on to whatever the field sits in, such as a modal. Escape on an open
  /// list closes it either way.
  final bool clearOnEscape;

  /// Shown in the field while nothing is typed.
  ///
  /// On a field with neither a [label] nor a [semanticLabel], it is also the
  /// name a screen reader gives the field, typed into or not.
  final String? placeholder;

  /// Shown where the list would be when nothing matched and nothing may be
  /// added. Falls back to the label pack's `empty`.
  final String? emptyMessage;

  /// The most rows the list will show at once. `null` is all of them.
  final int? limit;

  /// Offers the × that empties the field.
  ///
  /// Off by default: a field that can be cleared in one press is a field that
  /// can be emptied by accident.
  final bool clearable;

  /// The name a screen reader gives that ×.
  final String? clearLabel;

  /// And the one it gives the button that opens the list.
  final String? openLabel;

  /// The name a chip's × takes, given the chip's label.
  ///
  /// Named after its chip — `Remove Seoul`, not `Remove` — because a screen
  /// reader reading a row of six identical buttons has told the reader nothing.
  /// Left out, it is the theme's [PlassLabels.removeItem].
  final String Function(String label)? removeLabel;

  /// Chords this field answers to, in the vocabulary [PlHotKeys] draws.
  ///
  /// `{'Mod+Enter': save, 'Escape': cancel}` — the same string a [PlHotKeys]
  /// beside the field would print, so the cap and the binding cannot drift. A
  /// chord that matches is **consumed**: the callback runs and the key reaches
  /// neither the control's own key handling nor the route above it.
  final PlassHotKeys? hotKeys;

  /// What the field's well is cut into.
  final PlassVariant variant;

  /// Height and type scale. With `PlCombobox.multiple` it is a **minimum**
  /// height rather than a height, because chips wrap.
  final PlassSize? size;

  /// Semantic colour role. It reaches the edge, the ring, the caret and the
  /// chosen row.
  final PlassColor? color;

  /// Horizontal padding. Never the height.
  final PlassDensity? density;

  /// Drop shadow depth of the **field**. `0`, like a [PlTextField]: a field is
  /// cut into the sheet rather than resting on it.
  final PlassElevation elevation;

  /// The name of what the field holds.
  final Widget? label;

  /// Where the [label] goes — above the field, in its top edge, or inside it
  /// where the text would be typed until the field is focused, open or holds
  /// a value. With a [startIcon] a floating label stays in the edge, because
  /// the icon is where it would rest.
  ///
  /// Falls back to the nearest [PlassTheme], then to [PlassFieldLabelPlacement.top].
  final PlassFieldLabelPlacement? labelPlacement;

  /// Helper text below it.
  final Widget? description;

  /// Error message below it. Its presence also turns the combobox invalid.
  final Widget? error;

  /// Forces the invalid state without a message.
  final bool? invalid;

  /// Content before the text. What it says to a screen reader is on a node of
  /// its own, not part of the field's name.
  final Widget? startIcon;

  /// Stretches to the width of the container.
  final bool fullWidth;

  /// The value is shown but cannot be changed. The list still opens, to be
  /// looked through, and taking a row from it changes nothing.
  final bool readOnly;

  /// Unavailable.
  final bool disabled;

  /// The name a screen reader gives the field.
  ///
  /// Given beside a visible [label], it is the name in the label's place, and
  /// the label's words are not read after it.
  final String? semanticLabel;

  /// Drive focus from outside.
  final FocusNode? focusNode;

  /// Takes focus as it is inserted into the tree.
  final bool autofocus;

  @override
  State<PlCombobox<T>> createState() => _PlComboboxState<T>();
}

/// One row of the list: an option, or the offer to make one.
@immutable
class _Row<T> {
  const _Row.option(this.option) : query = null;

  const _Row.create(this.query) : option = null;

  final PlComboboxOption<T>? option;
  final String? query;

  bool get isCreate => option == null;

  String get label => option?.label ?? query!;
}

/// What a chip of a `multiple` field is kept by: the value it stands for, in a
/// key of its own type, so no value can clash with the key of the text beside
/// the chips.
class _ChipKey<T> extends ValueKey<T> {
  const _ChipKey(super.value);
}

/// What a single-value [combobox]'s field says for the value it holds: its
/// option's label, or the label [held] kept from the options that listed it
/// before, or the value itself. Nothing with `multiple`, or with nothing held.
String _labelHeldBy<T>(PlCombobox<T> combobox, Map<T, String> held) {
  if (combobox.multiple || combobox.value == null) {
    return '';
  }

  for (final option in combobox.options) {
    if (option.value == combobox.value) {
      return option.label;
    }
  }

  return held[combobox.value] ?? '${combobox.value}';
}

class _PlComboboxState<T> extends State<PlCombobox<T>> with PlassEditorHandles {
  PlassSize get _size => widget.size ?? PlassTheme.sizeOf(context) ?? PlassSize.md;
  PlassColor get _color => widget.color ?? PlassTheme.colorOf(context) ?? PlassColor.primary;
  PlassFieldLabelPlacement get _labelPlacement =>
      widget.labelPlacement ?? PlassTheme.labelPlacementOf(context) ?? PlassFieldLabelPlacement.top;

  /// Whether the edge is cut for the label, and whether the label may also
  /// come down into the field. See [resolveNotch].
  ({bool notched, bool float}) get _placement => resolveNotch(
    _labelPlacement,
    hasLabel: widget.label != null,
    startTaken: widget.startIcon != null,
  );

  bool get _notched => _placement.notched;

  /// One widget for both placements, so the label a reader taps and the label a
  /// screen reader reads are the same widget wherever it is drawn. A
  /// `semanticLabel` is the name in its place, so the drawn words are then not
  /// read after it.
  Widget _labelNode(PlassTokens tokens, double meta) {
    return ExcludeSemantics(
      excluding: widget.semanticLabel != null,
      child: DefaultTextStyle.merge(
        // In a notch the size, the weight and the ink are the notch's,
        // since a floating label changes all three as it moves.
        style: _notched
            ? null
            : TextStyle(
                color: _disabled ? tokens.mutedFg : tokens.fg,
                fontSize: meta,
                fontWeight: FontWeight.w600,
              ),
        child: widget.label!,
      ),
    );
  }

  PlassDensity get _density =>
      widget.density ?? PlassTheme.densityOf(context) ?? PlassDensity.standard;

  final ScrollController _scroll = ScrollController();
  final PlassRowReveal _reveal = PlassRowReveal();
  late final TextEditingController _text = TextEditingController(text: _labelOfValue());
  FocusNode? _owned;
  bool _open = false;
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  /// Where the pointer is over the shell, which is what the interaction light
  /// is centred on. Written on every pointer frame; the light sits inside a
  /// `RepaintBoundary` in `PlassSurfaceBox`, so the repaint stays off the text.
  Offset? _pointer;

  /// Whether the light is standing down while the field is being typed into.
  /// See `PlTextField`, which explains the whole of it.
  bool _quiet = false;

  /// Puts the light out, only while the field has the focus: autofill can
  /// write into a field that does not have it, and that is not a reader typing.
  ///
  /// Called for the text typed, a caret moved from the keyboard and Enter, and
  /// never for a label the field writes itself — the row just taken, a value or
  /// a label handed in, the text put back as the list closes, a field cleared —
  /// which the editor does not report, as the React field is quieted by a key
  /// press alone.
  void _quieten() {
    if (_usable && _focused && !_quiet) {
      setState(() => _quiet = true);
    }
  }

  /// The caret or the selection has moved. Only a move made from the keyboard
  /// is the reader typing: the caret the editor puts in as the focus arrives,
  /// and one a press puts somewhere, leave the light where it was.
  void _onSelectionChanged(TextSelection selection, SelectionChangedCause? cause) {
    noteEditorSelection(selection, cause);

    if (cause == SelectionChangedCause.keyboard) {
      _quieten();
    }
  }

  void _setPointer(Offset position) {
    if (!_usable || (_pointer == position && !_quiet)) {
      return;
    }

    setState(() {
      _pointer = position;
      // A pointer that is moving again is a hand that has come back to it.
      _quiet = false;
    });
  }

  void _releasePress() {
    if (_pressed) {
      setState(() => _pressed = false);
    }
  }

  /// Which row the keyboard is on. `-1` is none.
  int _highlighted = -1;

  /// The row that is lit, as it is drawn and as Enter takes it: [_highlighted]
  /// while it is a row of the list, and with [PlComboboxHighlight.always] the
  /// first row whenever the open list has rows and none is lit, as Base UI
  /// lights it. Worked out rather than written, so rows that arrive from the
  /// parent after the query changed are lit as they arrive.
  int get _active {
    if (!_open) {
      return _highlighted;
    }

    final int count = _rows.length;
    final int lit = _highlighted < count ? _highlighted : -1;

    return lit < 0 && widget.autoHighlight == PlComboboxHighlight.always && count > 0 ? 0 : lit;
  }

  /// Whether the reader has typed a query into the list since it last opened:
  /// text with something in it, as Base UI's `queryChangedAfterOpen` counts
  /// one. Deleting it again does not undo that; the list closing, and the text
  /// going back to what the field holds, does.
  ///
  /// Until they do, the text of a single-value field is the chosen row's label,
  /// or text emptied in one go, neither of which is a query: the list shows
  /// every row, and a new label for the value it holds is written in, as Base
  /// UI's are.
  bool _queryEdited = false;

  /// Whether a query was typed into a list with no rows to light, so the first
  /// of the options that arrive for it is lit as they do, as Base UI keeps its
  /// highlight request while results are pending. Given up once the text is
  /// emptied or the list closes.
  bool _lightArrivals = false;

  /// The rows, and the query they were worked out for.
  ///
  /// Kept between the combobox's own rebuilds: every arrow key, every row the
  /// pointer lights and every step of finding the next row would otherwise
  /// filter the whole list again. A rebuild from the parent throws it away,
  /// because that is where the options and the value can change, and so does
  /// the list opening, where text that was a query can stop being one.
  List<_Row<T>>? _rowsCache;
  String? _rowsQuery;

  /// The rows the list was showing as it closed, which it goes on showing
  /// while it fades out.
  ///
  /// The text goes back to what the field holds the moment the list closes,
  /// and the rows that text lists are not the ones the reader was looking at:
  /// left to them, the list would jump to every row on its way out.
  List<_Row<T>>? _closing;

  /// The label each chosen value was last listed with.
  ///
  /// A list a server answers holds only what the last query found, and a chip
  /// whose option is not among them would otherwise be called by its value.
  /// Kept for the chosen values alone.
  final Map<T, String> _held = <T, String>{};

  /// Brings [_held] up to date with the options and the values of [widget]:
  /// the label of a chosen value an option lists now, and nothing for a value
  /// no longer chosen.
  void _remember() {
    final List<T> chosen = _chosen;

    for (final PlComboboxOption<T> option in widget.options) {
      if (chosen.contains(option.value)) {
        _held[option.value] = option.label;
      }
    }

    _held.removeWhere((T value, String _) => !chosen.contains(value));
  }

  @override
  void initState() {
    super.initState();
    _remember();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(PlCombobox<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    _rowsCache = null;

    if (_lightArrivals && _open && _rows.isNotEmpty) {
      _highlighted = 0;
      _lightArrivals = false;
    }

    // What the field said for the value it held, read before the labels kept
    // for the chosen values move on.
    final String before = _labelHeldBy(oldWidget, _held);

    _remember();

    if (widget.focusNode != oldWidget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocusChanged);
      _owned?.removeListener(_onFocusChanged);
      _focusNode.addListener(_onFocusChanged);
    }

    if (widget.multiple) {
      return;
    }

    // In single mode the text *is* the chosen option's label, so a value handed
    // in from outside has to reach the field, and is reported as Base UI reports
    // the label it writes, focused or not. Not over a query the reader has typed
    // into the list, though, where Base UI writes it too: the query is theirs
    // until the list closes, and the list closing puts the label in.
    if (widget.value != oldWidget.value) {
      if (!_queryEdited) {
        _write(_labelOfValue(), later: true);
      }

      return;
    }

    // A new label for the value it already holds is written in as well, as Base
    // UI's `syncInputAfterItemsOrLabelChange` writes it, over whatever the text
    // says, and on the same condition.
    final String label = _labelOfValue();

    if (label != before && !_queryEdited) {
      _write(label, later: true);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);

    for (final FocusNode node in _chipNodes.values) {
      node.dispose();
    }

    _scroll.dispose();
    _text.dispose();
    _owned?.dispose();
    super.dispose();
  }

  FocusNode get _focusNode => widget.focusNode ?? (_owned ??= FocusNode(debugLabel: 'PlCombobox'));

  /// The editor, which a screen reader's focus is handed to.
  final GlobalKey<EditableTextState> _editor = GlobalKey<EditableTextState>();

  /// One node per chip: out of the Tab order, and reached from the text with
  /// the arrow keys, as Base UI's chips are `tabIndex: -1` and reached from its
  /// input with the arrows. Held by the value the chip stands for, as the chip
  /// is, so a chip that holds the focus keeps it as a chip before it goes, or
  /// by place in a set that holds a value twice.
  final Map<Object?, FocusNode> _chipNodes = <Object?, FocusNode>{};

  Object? _chipId(int index) {
    final bool repeats = widget.values.toSet().length < widget.values.length;

    return repeats ? index : widget.values[index];
  }

  FocusNode _chipNode(int index) {
    return _chipNodes.putIfAbsent(
      _chipId(index),
      () => FocusNode(debugLabel: 'PlCombobox chip', skipTraversal: true),
    );
  }

  /// Lets go of the nodes of chips that have gone, once the frame that took
  /// their widgets away is over.
  void _pruneChipNodes() {
    final Set<Object?> held = <Object?>{
      for (int index = 0; index < widget.values.length; index += 1) _chipId(index),
    };
    final List<Object?> gone = <Object?>[
      for (final Object? id in _chipNodes.keys)
        if (!held.contains(id)) id,
    ];

    if (gone.isEmpty) {
      return;
    }

    final List<FocusNode> nodes = <FocusNode>[
      for (final Object? id in gone) _chipNodes.remove(id)!,
    ];

    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      for (final FocusNode node in nodes) {
        node.dispose();
      }
    });
  }

  /// Moves the focus to the chip at [index], or to the text with `null`.
  void _focusChip(int? index) {
    if (index == null || index >= widget.values.length) {
      _focusNode.requestFocus();
    } else {
      _chipNode(index).requestFocus();
    }
  }

  /// The keys of the text that reach the chips: the arrow that points back
  /// through the text, with the caret at its start, goes to the last chip, and
  /// Backspace in an empty field takes the last chip off, as Base UI's input
  /// answers them.
  KeyEventResult _onTextKey(FocusNode node, KeyEvent event) {
    if (!widget.multiple ||
        widget.values.isEmpty ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }

    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final LogicalKeyboardKey back = rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;
    final TextSelection selection = _text.selection;

    if (event.logicalKey == back &&
        (!selection.isValid || (selection.isCollapsed && selection.baseOffset == 0))) {
      _focusChip(widget.values.length - 1);

      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.backspace && _text.text.isEmpty && _usable) {
      _remove(widget.values.last, focusText: false);

      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  /// The keys of the chip at [index], as Base UI's chip answers them: the
  /// arrows along the row move between the chips and back to the text,
  /// Backspace and Delete take the chip off and move to the one that takes its
  /// place, and anything else goes back to the text. Nothing in a field that
  /// cannot be changed.
  KeyEventResult _onChipKey(int index, KeyEvent event) {
    if (!_usable || (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }

    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final LogicalKeyboardKey previous = rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;
    final LogicalKeyboardKey next = rtl
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight;
    final LogicalKeyboardKey key = event.logicalKey;
    final int count = widget.values.length;

    if (key == previous) {
      _focusChip(index > 0 ? index - 1 : null);
    } else if (key == next) {
      _focusChip(index < count - 1 ? index + 1 : null);
    } else if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
      // Where Base UI's `getIndexAfterChipRemoval` puts it: the chip that
      // takes the place of the one taken off, or the one before the last.
      final int after = index >= count - 1 ? count - 2 : index;

      _remove(widget.values[index], focusText: false);
      WidgetsBinding.instance.addPostFrameCallback((Duration _) {
        if (mounted) {
          _focusChip(after >= 0 ? after : null);
        }
      });
    } else if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowUp) {
      _focusChip(null);
      _openList();
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space ||
        (event.character != null && event.character!.trim().length == 1)) {
      _focusChip(null);
    } else {
      return KeyEventResult.ignored;
    }

    return KeyEventResult.handled;
  }

  /// [PlCombobox.disabled], or a disabled [PlFieldset] around it.
  bool get _disabled => widget.disabled || PlassFieldsetScope.disabledOf(context);

  bool get _usable =>
      !_disabled &&
      !widget.readOnly &&
      (widget.multiple ? widget.onValuesChanged != null : widget.onChanged != null);

  /// Whether the list opens: to be picked from, or, while read-only, to be
  /// looked through, as Base UI opens a read-only combobox.
  bool get _openable => _usable || (widget.readOnly && !_disabled);

  List<T> get _chosen => widget.multiple
      ? widget.values
      : widget.value == null
      ? <T>[]
      : <T>[widget.value as T];

  String _labelOfValue() => _labelHeldBy(widget, _held);

  void _onFocusChanged() {
    final has = _focusNode.hasFocus;

    if (has == _focused) {
      return;
    }

    setState(() => _focused = has);

    if (!has) {
      _shut();
      _putTextBack();
    }
  }

  /// Puts the text back to what the field holds: the chosen row's label, or
  /// nothing with `multiple`.
  ///
  /// An abandoned query does not survive the list closing or the field losing
  /// focus, as Base UI's does not, so the list opens again on every row rather
  /// than on the ones the query had left. Nothing is committed on the way out:
  /// that is the whole point of `onCreate` being a row you take rather than a
  /// thing that happens.
  void _putTextBack() {
    // The query is spent, and so are the rows it filtered, which are kept by
    // their text alone.
    _queryEdited = false;
    _rowsCache = null;
    _write(_labelOfValue());
  }

  /// Writes [text] into the field and reports it through `onQueryChanged`, as
  /// Base UI reports every change to its input's text and not only what was
  /// typed, so a caller that follows the query is not left with one the field
  /// no longer shows.
  ///
  /// A write made while the combobox is being built, [later], is reported once
  /// the frame is over, where a caller can answer it with a `setState`. By then
  /// text that has moved on has been reported by whatever moved it.
  void _write(String text, {bool later = false}) {
    if (_text.text == text) {
      return;
    }

    // With the caret after it, where a field that keeps the focus goes on being
    // typed into.
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );

    if (!later) {
      widget.onQueryChanged?.call(text);

      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && _text.text == text) {
        widget.onQueryChanged?.call(text);
      }
    });
  }

  /// The rows the list is currently showing.
  List<_Row<T>> get _rows {
    final String text = _text.text;

    if (_rowsCache != null && _rowsQuery == text) {
      return _rowsCache!;
    }

    _rowsQuery = text;

    return _rowsCache = _filterRows();
  }

  /// The rows as they are drawn: the ones the text lists while the list is up,
  /// and the ones it closed on while it fades out.
  List<_Row<T>> get _shown => _open ? _rows : _closing ?? _rows;

  List<_Row<T>> _filterRows() {
    final query = _text.text.trim();
    final folded = query.toLowerCase();

    // The chosen row's label, standing in the field as the list opens, filters
    // nothing: the list is there to be looked through until the reader types.
    final bool unfiltered =
        query.isEmpty ||
        (!widget.multiple && !_queryEdited && folded == _labelOfValue().trim().toLowerCase());
    final bool Function(PlComboboxOption<T> option, String query) keeps =
        widget.filter ??
        (PlComboboxOption<T> option, String query) => option.label.toLowerCase().contains(folded);

    final matched = <_Row<T>>[
      for (final option in widget.options)
        if (unfiltered || keeps(option, query)) _Row<T>.option(option),
    ];

    final capped = widget.limit != null && widget.limit! >= 0 && matched.length > widget.limit!
        ? matched.sublist(0, widget.limit!)
        : matched;

    if (widget.onCreate == null || !_usable || query.isEmpty) {
      return capped;
    }

    // Nothing to offer when the query already names something: an option, or a
    // value that has already been taken.
    final known =
        widget.options.any((PlComboboxOption<T> option) => option.label.toLowerCase() == folded) ||
        _chosen.any(
          (T value) => '$value'.toLowerCase() == folded || _held[value]?.toLowerCase() == folded,
        );

    return known ? capped : <_Row<T>>[...capped, _Row<T>.create(query)];
  }

  /// Opens the list, from an arrow key when [by] is set, `1` down and `-1` up,
  /// and from a press otherwise.
  void _openList({int? by}) {
    if (!_openable || _open) {
      return;
    }

    _focusNode.requestFocus();
    setState(() {
      _open = true;
      _queryEdited = false;
      _rowsCache = null;
      _closing = null;
      _lightArrivals = false;
      _highlighted = _start(by: by);
    });
    _reveal.reveal(_scroll, _active, _rows.length);
  }

  /// Where the highlight starts as the list opens, as Base UI starts it: on the
  /// chosen row, or with `multiple` on the first chosen row down the list,
  /// whether or not that row can be taken, as Base UI's `findSelectionIndex`
  /// finds it.
  ///
  /// With none chosen, the down arrow starts on the first row that can be
  /// taken and the up arrow on the last, and a press on none: a list opened to
  /// be looked through does not already point at a row the reader never went
  /// to.
  int _start({int? by}) {
    final List<_Row<T>> rows = _rows;
    final List<T> chosen = _chosen;

    if (chosen.isNotEmpty) {
      for (int index = 0; index < rows.length; index += 1) {
        final PlComboboxOption<T>? option = rows[index].option;

        if (option != null && chosen.contains(option.value)) {
          return index;
        }
      }
    }

    if (by == null) {
      return -1;
    }

    return by > 0 ? _next(-1, 1) : _next(0, -1);
  }

  /// Where the row that holds [value] is in the list, or `-1`.
  int _indexOf(T value) {
    final List<_Row<T>> rows = _rows;

    for (int index = 0; index < rows.length; index += 1) {
      final PlComboboxOption<T>? option = rows[index].option;

      if (option != null && option.value == value) {
        return index;
      }
    }

    return -1;
  }

  /// Focuses the field, and opens the list whenever it can be picked from.
  ///
  /// The press asks for the keyboard, as a text field's does, so a field that
  /// holds the focus with its keyboard put away gets it back. A read-only field
  /// takes the focus and opens no keyboard.
  void _pressField() {
    plassTapEditor(_editor);
    _openList();
  }

  /// Closes the list without taking a row, and puts the text back.
  void _close() {
    if (_open) {
      _shut();
      _putTextBack();
    }
  }

  /// Closes the list and leaves the text as it is.
  void _shut() {
    if (_open) {
      setState(() {
        _closing = _rows;
        _open = false;
        _lightArrivals = false;
        _highlighted = -1;
      });
    }
  }

  /// The next row in [by]'s direction that can actually be taken.
  int _next(int from, int by) {
    final rows = _rows;
    final count = rows.length;

    if (count == 0) {
      return -1;
    }

    for (var step = 1; step <= count; step += 1) {
      final index = (from + by * step) % count;
      final wrapped = index < 0 ? index + count : index;

      if (!(rows[wrapped].option?.disabled ?? false)) {
        return wrapped;
      }
    }

    return -1;
  }

  /// Opens the list, or moves the highlight [by] rows through the open one,
  /// and says whether the key did anything.
  ///
  /// An open list keeps the arrows whatever they do, as a `PlSelect` keeps
  /// them: an arrow handed on would take the focus off the field with the list
  /// still up.
  ///
  /// Under directional navigation a closed list does not open on an arrow,
  /// which is how a remote moves from one control to the next: Enter or Select
  /// opens it there. The arrow moves the focus that way itself, since the text
  /// field under the focus would otherwise keep it to move its caret, and the
  /// focus system passes a text field over when it moves the focus.
  bool _move(int by) {
    if (!_open) {
      if (plassArrowsMoveFocus(context)) {
        return _focusNode.focusInDirection(
          by > 0 ? TraversalDirection.down : TraversalDirection.up,
        );
      }

      _openList(by: by);

      return _open;
    }

    final int count = _rows.length;

    if (count == 0) {
      return true;
    }

    // With no row lit, down goes to the first row and up to the last. A row
    // that cannot be taken is a stop like any other, as it is in Base UI: it
    // is listed to be seen, and taking it does nothing.
    final int from = _active;
    final int next = from < 0 ? (by > 0 ? 0 : count - 1) : (from + by) % count;

    if (next != from) {
      setState(() => _highlighted = next);
      _reveal.reveal(_scroll, next, _rows.length);
    }

    return true;
  }

  void _onQueryChanged(String query) {
    _quieten();
    widget.onQueryChanged?.call(query);

    // Emptying the text of a single-value field empties the field, as Base UI
    // empties it: the label is what says the value is there, and with it gone
    // the value would be held with nothing on screen to show it.
    if (!widget.multiple && query.isEmpty && widget.value != null && _usable) {
      widget.onChanged?.call(null);
    }

    final bool typed = query.trim().isNotEmpty;

    setState(() {
      // Text emptied, or left blank, is not a query, as Base UI counts none.
      _queryEdited = _queryEdited || typed;
      // Text typed into a closed list opens it, and text emptied or left blank
      // does not, as Base UI's `maybeOpenOnInput` opens only on a query with
      // something in it. An open list stays open either way.
      _open = _usable && (_open || typed);
      _lightArrivals =
          _open && typed && widget.autoHighlight != PlComboboxHighlight.none && _rows.isEmpty;

      if (!_open) {
        return;
      }

      if (typed) {
        // The first match lights up as the query changes, so Enter commits
        // without an arrow key first — which is also what makes the create row
        // reachable from the keyboard at all: a value the list does not have is
        // the only match there is. The first row, whether or not it can be
        // taken, as Base UI lights it and as the arrow keys stop on it. With
        // nothing to light on its own, typing puts the light out, as Base UI's
        // input does.
        _highlighted = widget.autoHighlight == PlComboboxHighlight.none || _rows.isEmpty ? -1 : 0;
      } else if (widget.multiple && widget.values.isNotEmpty) {
        // With the query gone, a set goes back to where its list opens, on the
        // first chosen row down it, as Base UI's does.
        _highlighted = _start();
      } else if (_highlighted >= _rows.length) {
        // Otherwise the light stays where it was in the list, as Base UI leaves
        // it, and only goes out where the whole list is shorter than that.
        _highlighted = -1;
      }
    });
    _reveal.reveal(_scroll, _active, _rows.length);
  }

  void _take(int index) {
    final rows = _shown;

    // A read-only list is there to be looked through, and taking a row from it
    // changes nothing.
    if (!_usable || index < 0 || index >= rows.length) {
      return;
    }

    final row = rows[index];

    if (row.option?.disabled ?? false) {
      return;
    }

    final value = row.isCreate ? widget.onCreate!(row.query!) : row.option!.value;

    // Read off the row now, while the options list it. By the time the caller
    // rebuilds, the options may hold only what the next query finds.
    _held[value] = row.label;

    if (widget.multiple) {
      // A chosen row taken again is taken back out, as Base UI takes it, so
      // the list can drop a value as well as a chip's × can.
      final bool held = widget.values.contains(value);

      widget.onValuesChanged?.call(<T>[
        for (final T each in widget.values)
          if (each != value) each,
        if (!held) value,
      ]);
      // The query is spent, and the field goes on filtering from empty — which
      // is what lets a set of tags be built without the list ever closing.
      _write('');

      // The row just taken, or taken back out, stays lit, as Base UI keeps it,
      // wherever the whole list puts it once the query is spent. A value made
      // from the query is not a row of the list, and the highlight goes where
      // the list opens.
      final int taken = _indexOf(value);

      setState(() => _highlighted = taken >= 0 ? taken : _start());
      _reveal.reveal(_scroll, _active, _rows.length);

      return;
    }

    widget.onChanged?.call(value);
    // Shut before the label goes in, so the list fades out on the rows it was
    // showing, and without putting the text back: until the caller rebuilds,
    // `value` is still the one held before this row.
    _shut();
    _write(row.label);

    // Once the caller has rebuilt, the text is what it holds. A caller that
    // refused the row still holds the value it had, and its label goes back in,
    // as Base UI puts it back, rather than the row's staying until the focus
    // leaves.
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && !_open) {
        _putTextBack();
      }
    });
  }

  /// Takes [value] off from its chip's ×, and puts the focus in the text, as
  /// Base UI's chip remove does whether the × was pressed or reached from the
  /// keyboard. The × goes with its chip, and a focus left on it would fall back
  /// to whatever came before the field.
  void _remove(T value, {bool focusText = true}) {
    // The row of the value taken off is lit no longer, as Base UI's
    // `clearActiveIndexForRemovedItem` puts it out: left lit, Enter would put
    // the chip straight back.
    final List<_Row<T>> rows = _rows;

    if (_highlighted >= 0 &&
        _highlighted < rows.length &&
        rows[_highlighted].option?.value == value) {
      setState(() => _highlighted = -1);
    }

    widget.onValuesChanged?.call(<T>[
      for (final held in widget.values)
        if (held != value) held,
    ]);

    if (focusText) {
      _focusNode.requestFocus();
    }
  }

  void _clear() {
    if (widget.multiple) {
      widget.onValuesChanged?.call(const <Never>[]);
    } else {
      widget.onChanged?.call(null);
    }

    _write('');
  }

  late final _EscapeAction<T> _escapeAction = _EscapeAction<T>(this);

  /// Whether Escape has anything to do here: close the list, or with the list
  /// closed and [PlCombobox.clearOnEscape] on empty a field that holds a
  /// value, as Base UI's Escape does.
  bool get _escapable => _open || (widget.clearOnEscape && _usable && _chosen.isNotEmpty);

  void _escape() {
    if (_open) {
      _close();
    } else {
      _clear();
    }
  }

  /// Whether a closed field's Enter came from an on-screen keyboard.
  bool get _touchKeyboard =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  bool get _invalid => widget.invalid ?? widget.error != null;

  @override
  Widget build(BuildContext context) {
    final tokens = PlassTheme.of(context);
    final family = tokens.family(_invalid ? PlassColor.danger : _color);

    final size = _size;
    final scale = controlTextLeading[size]!;
    final meta = metaText[size]!;
    final radius = BorderRadius.circular(tokens.radii[size]!);

    final field = PlassAnchoredPortal(
      open: _open,
      side: PlassSide.bottom,
      align: PlassAlign.start,
      offset: _standoff,
      anchorWidth: PlassAnchorWidth.exact,
      onDismiss: _close,
      // The field goes on being used while the list is up, as Base UI leaves
      // the input group out of the outside press: a press on the text moves the
      // caret, a chip's × takes the chip off, and the chevron closes the list.
      anchorInside: true,
      // The list counts as the text's own as well. A press on a row that took
      // the focus out of the text would close a `multiple` list after every
      // row, and would put the text back before the press was taken, so the
      // row it had landed on would be another one by then.
      popup: TextFieldTapRegion(child: _list(tokens, family, scale)),
      // Everything on the field counts as the text's own too, so a press on a
      // chip or the chevron does not take the focus out of the text, which on
      // a desktop, and in a browser, a press outside it does.
      child: TextFieldTapRegion(child: _shell(tokens, family, scale, radius)),
    );

    final stack = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: stackGap[size]!,
      children: <Widget>[
        if (widget.label != null && !_notched) _labelNode(tokens, meta),
        field,
        if (widget.description != null)
          DefaultTextStyle.merge(
            style: TextStyle(color: tokens.mutedFg, fontSize: meta),
            child: widget.description!,
          ),
        if (widget.error != null)
          DefaultTextStyle.merge(
            style: TextStyle(color: family.accent, fontSize: meta),
            child: widget.error!,
          ),
      ],
    );

    // One node for the whole field: the editor's own says it is a text field,
    // whether it is read-only, what it holds and what can be done to it, and
    // it merges into this one, which adds the name, the state of the list and
    // the tap. Saying `textField` or `readOnly` here as well would clash with
    // the editor's, and split the field into a named node that never takes the
    // focus over an unnamed one that holds the text.
    return Semantics(
      container: true,
      expanded: _open,
      enabled: !_disabled,
      // Named by the placeholder only where nothing else names it, as the React
      // input is: a `semanticLabel` is its `aria-label`, and a visible label,
      // merged in below, is its `<label>`.
      label: widget.semanticLabel ?? (widget.label == null ? widget.placeholder : null),
      // A screen reader's tap is a press on the field, as a click on the React
      // input is: it focuses the text and opens the list, and leaves an open
      // list open. The chevron's own tap is on the chevron's own node.
      onTap: _disabled ? null : _pressField,
      // A screen reader moving the focus onto the field, which is all a screen
      // reader on the web does to the field's `<input>`. The editor answers no
      // focus of its own, and a focus leaves the list as it is, as focusing the
      // React input does.
      onFocus: _disabled ? null : () => plassFocusEditor(_editor),
      child: widget.fullWidth ? stack : IntrinsicWidth(child: stack),
    );
  }

  /// The box, which is a text field's to the pixel.
  Widget _shell(
    PlassTokens tokens,
    PlassColorFamily family,
    PlassTextScale scale,
    BorderRadius radius,
  ) {
    final size = _size;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final surface = fieldSurface(
      tokens,
      family,
      invalid: _invalid,
      variant: widget.variant,
      elevation: widget.elevation,
      hovered: _hovered,
      focused: _focused,
      readOnly: widget.readOnly,
      disabled: _disabled,
    );

    Widget editor = EditableText(
      key: _editor,
      controller: _text,
      focusNode: _focusNode,
      // The caller's alone, so a disabled field is still announced as a text
      // field, as the React `<input disabled>` is. It takes no text because it
      // cannot take the focus, and the two ways in that need none are shut
      // below.
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      maxLines: 1,
      minLines: 1,
      onChanged: _onQueryChanged,
      onSelectionChanged: _onSelectionChanged,
      // Enter takes the lit row and nothing else. Left to itself the editor also
      // gives the focus up, which closed the list and, with `multiple`, ended
      // the set of picks at the first one.
      onEditingComplete: () {},
      // Only while the list is open: with it closed, the row that was lit is not
      // on screen, and Enter must not commit something the reader cannot see.
      // With no row lit it closes the list, as Base UI's does, except a list
      // with no rows at all, still waiting for its options or matching
      // nothing: there is nothing to take, and closing would throw away what
      // was typed.
      onSubmitted: (String _) {
        // Enter is a key press, which puts the light out whatever it does,
        // even where the label of the row it takes is written in by the field.
        _quieten();

        if (!_open) {
          // Under directional navigation Enter is what opens a closed list,
          // since the arrows move the focus there.
          if (plassArrowsMoveFocus(context)) {
            _openList();
          } else if (_touchKeyboard) {
            // On a touch screen this is the keyboard's own key, which is the
            // one way a reader has of putting the keyboard away.
            _focusNode.unfocus();
          }

          return;
        }

        final int active = _active;

        if (active >= 0) {
          _take(active);
        } else if (_usable && _rows.isNotEmpty) {
          _close();

          if (_touchKeyboard) {
            _focusNode.unfocus();
          }
        }
      },
      style: TextStyle(
        color: tokens.fg,
        fontSize: scale.size,
        height: scale.height,
        leadingDistribution: TextLeadingDistribution.even,
      ),
      // The caret and the selection are where the family reaches a field. The
      // glass under them is never dyed.
      cursorColor: family.accent,
      backgroundCursorColor: tokens.mutedFg,
      selectionColor: family.softPress,
      rendererIgnoresPointer: true,
      selectionControls: plassSelectionControls(context, family.accent),
      contextMenuBuilder: plassEditorMenuBuilder(context),
      showSelectionHandles: editorHandles,
      enableInteractiveSelection: !_disabled,
      // A pen on an iPad and autofill both write into a field without its
      // focus.
      stylusHandwritingEnabled: !_disabled,
      autofillHints: _disabled ? null : const <String>[],
      cursorOpacityAnimates: true,
    );

    // A disabled field leaves the focus order, as the React `<input disabled>`
    // does, so Tab passes it, no ring is drawn on it and nothing is typed into
    // it. The `ExcludeFocus` is in the tree either way, so turning `disabled`
    // off does not build the editor again.
    editor = ExcludeFocus(excluding: _disabled, child: editor);

    if (widget.placeholder != null) {
      // The placeholder is drawn under the text rather than by the editor, which
      // has no notion of one. It is kept off the semantics tree: where it names
      // the field, it does so as the field's own label, which stays once
      // something is typed and the drawing is gone.
      editor = Stack(
        children: <Widget>[
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _text,
            builder: (BuildContext context, TextEditingValue value, Widget? child) {
              if (value.text.isNotEmpty) {
                return const SizedBox.shrink();
              }

              final bool float = _placement.float;
              Widget placeholder = Text(
                widget.placeholder!,
                style: TextStyle(
                  color: float ? null : tokens.mutedFg,
                  fontSize: scale.size,
                  height: scale.height,
                  leadingDistribution: TextLeadingDistribution.even,
                ),
                maxLines: 1,
              );

              // Out of the way while a floating label rests where it is
              // written, and back over the same time as the label rises.
              if (float) {
                placeholder = PlassInk(
                  color: !_focused && !_open && _chosen.isEmpty
                      ? tokens.mutedFg.withValues(alpha: 0)
                      : tokens.mutedFg,
                  child: placeholder,
                );
              }

              return IgnorePointer(child: ExcludeSemantics(child: placeholder));
            },
          ),
          editor,
        ],
      );
    }

    // A press on the text is the editor's own, which is how the caret lands
    // where it was pressed, so the field's tap never hears it. It is heard here
    // instead, without taking part in deciding what the press was, and once the
    // editor has put the caret down it opens the list and asks for the
    // keyboard, as a press anywhere else on the field does.
    editor = PlassEditorPress(
      editor: _editor,
      enabled: !_disabled,
      onPress: _openList,
      // Left and right leave the field at either end of the text under
      // directional navigation. Up and down are the list's.
      child: PlassEditorArrows(
        editor: _editor,
        vertical: false,
        child: PlassEditorKeys(
          onKey: _quieten,
          // Nearest the editor, so the arrow into the chips and Backspace on
          // an empty field are answered before the caret keys take them.
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: _onTextKey,
            child: editor,
          ),
        ),
      ),
    );

    editor = plassHotKeyScope(hotKeys: widget.hotKeys, child: editor);

    // Each chip is kept by the value it stands for, so the chips after one that
    // is taken off keep their own widgets, and a focused × stays with its chip,
    // rather than each moving up into the widgets of the chip before it. Two
    // chips of one value cannot share a key, so a set with a repeat is kept by
    // place.
    final bool repeats = widget.values.toSet().length < widget.values.length;

    _pruneChipNodes();

    final chips = widget.multiple && widget.values.isNotEmpty
        ? <Widget>[
            for (int index = 0; index < widget.values.length; index += 1)
              // The shell already fades what it holds while the field is
              // disabled, so the chip, disabled with it, keeps the disabled
              // look without a fade of its own.
              PlassFadedScope(
                key: repeats ? null : _ChipKey<T>(widget.values[index]),
                faded: _disabled,
                child: _Chip(
                  node: _chipNode(index),
                  onKey: (KeyEvent event) => _onChipKey(index, event),
                  disabled: _disabled,
                  readOnly: widget.readOnly,
                  ring: family.ring,
                  radius: BorderRadius.circular(tokens.radii[size]!),
                  child: PlChip(
                    size: size,
                    color: family == tokens.family(PlassColor.danger) ? PlassColor.danger : _color,
                    density: PlassDensity.compact,
                    disabled: _disabled,
                    deleteLabel: (widget.removeLabel ?? PlassTheme.labelsOf(context).removeItem)(
                      _labelOf(widget.values[index]),
                    ),
                    onDeleted: widget.readOnly || _disabled || !_usable
                        ? null
                        : () => _remove(widget.values[index]),
                    child: Text(_labelOf(widget.values[index])),
                  ),
                ),
              ),
          ]
        : const <Widget>[];

    final glyph = scale.size * iconScale;

    Widget adornment({
      required PlassGlyphShape shape,
      required String label,
      required VoidCallback? onTap,
      double turns = 0,
    }) {
      return Semantics(
        // A node of its own, as the React chevron and × are buttons of their
        // own beside the input. Folded into the text's node, the chevron named
        // the field "Open", made it a button, and gave it the chevron's tap,
        // which closed an open list.
        container: true,
        button: true,
        enabled: onTap != null,
        label: label,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onTap,
          child: _Adornment(
            cursor: onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
            muted: tokens.mutedFg,
            accent: onTap == null ? null : family.accent,
            child: SizedBox(
              height: scale.line,
              child: Center(
                child: AnimatedRotation(
                  turns: turns,
                  duration: reduceMotion ? Duration.zero : tokens.motionDuration,
                  curve: tokens.motionEase,
                  child: PlassGlyph(shape, size: glyph),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final showClear = widget.clearable && !widget.readOnly && !_disabled && _chosen.isNotEmpty;

    // With chips in it the field cannot have a fixed height — they wrap — so the
    // height becomes a minimum and the padding is what keeps a one-row combobox
    // exactly as tall as the field beside it.
    Widget shell = Padding(
      padding: EdgeInsets.symmetric(horizontal: paddingX[_density]![size]!),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
        spacing: gap[size]!,
        children: <Widget>[
          if (widget.startIcon != null)
            PlassFieldAdornment(size: size, apart: true, child: widget.startIcon!),
          Expanded(
            // A `multiple` field keeps the wrap even with no chips in it, so the
            // first chip lands beside the editor rather than above a new one:
            // an editor built again has no text input connection.
            child: !widget.multiple
                ? editor
                : Padding(
                    padding: EdgeInsets.symmetric(vertical: chips.isEmpty ? 0 : _chipInset[size]!),
                    child: Wrap(
                      spacing: _chipGap,
                      runSpacing: _chipGap,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        ...chips,
                        Padding(
                          key: const ValueKey<String>('query'),
                          padding: EdgeInsetsDirectional.only(
                            start: chips.isEmpty ? 0 : _afterChips,
                          ),
                          child: SizedBox(
                            width: chips.isEmpty ? double.infinity : _queryWidth,
                            child: editor,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (showClear)
            // Drawn at the size of the text, and pressed from a 24px square
            // through the scope round the shell. The chevron beside it keeps
            // the size it is drawn at, and where the square reaches over it at
            // `xs` the × has the press.
            PlassTarget(
              child: adornment(
                shape: PlassGlyphShape.close,
                label: widget.clearLabel ?? PlassTheme.labelsOf(context).clear,
                onTap: _clear,
              ),
            ),
          adornment(
            shape: PlassGlyphShape.chevron,
            label: widget.openLabel ?? PlassTheme.labelsOf(context).open,
            onTap: _openable ? (_open ? _close : _openList) : null,
            turns: _open ? 0.5 : 0,
          ),
        ],
      ),
    );

    shell = ConstrainedBox(
      constraints: BoxConstraints(minHeight: controlHeight[size]!),
      child: PlassSurfaceBox(
        // A notched field hands its edge over: the line round it has a gap in
        // it, and a gap is not something a border can have.
        surface: _notched ? surface.withoutBorder() : surface,
        borderRadius: radius,
        // The interaction light. A field answering a pointer is as true a
        // claim as a key answering one, and it is not a claim a locked field
        // makes.
        pointer: _pointer,
        glow: _usable ? tokens.fieldGlow(family) : null,
        glowVisible: _hovered && !_quiet,
        flash: _usable ? tokens.fieldFlash(family) : null,
        flashVisible: _pressed,
        reduceMotion: reduceMotion,
        child: shell,
      ),
    );

    // Round the whole field rather than the row the × sits in, which is only as
    // tall as its line of text: a box is only asked about a press inside itself.
    shell = PlassTargetScope(child: shell);

    shell = plassStateFilter(
      child: shell,
      disabled: _disabled,
      readOnly: widget.readOnly,
      lit: false,
    );

    if (_notched) {
      final bool float = _placement.float;

      // No ring here: an outline is a rectangle and the label is sitting on the
      // edge it would be drawn along, so the edge itself thickens instead.
      Widget notch(bool resting, Widget shell) {
        return PlassFieldNotch(
          size: size,
          density: _density,
          disabled: _disabled,
          float: float,
          resting: resting,
          edge: notchEdgePainter(
            tokens,
            family,
            invalid: _invalid,
            variant: widget.variant,
            borderRadius: radius,
            hovered: _hovered,
            focused: _focused,
            readOnly: widget.readOnly,
            disabled: _disabled,
          ),
          label: _labelNode(tokens, metaText[size]!),
          child: shell,
        );
      }

      // A floating label rests only in a field with nothing typed, nothing
      // chosen, no focus and no list open. The text is followed as it changes
      // without building the shell again; the rest arrives with a rebuild.
      shell = float
          ? ValueListenableBuilder<TextEditingValue>(
              valueListenable: _text,
              child: shell,
              builder: (BuildContext context, TextEditingValue value, Widget? shell) {
                return notch(value.text.isEmpty && _chosen.isEmpty && !_focused && !_open, shell!);
              },
            )
          : notch(false, shell);
    } else {
      // Kept in the tree with no painter while unfocused, so the focus arriving
      // does not build the editor again without its text input connection.
      shell = CustomPaint(
        foregroundPainter: _focused
            ? PlassFocusRingPainter(color: family.ring, borderRadius: radius)
            : null,
        child: shell,
      );
    }

    shell = MouseRegion(
      cursor: _disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.text,
      onEnter: (PointerEnterEvent event) => setState(() => _hovered = true),
      onExit: (PointerExitEvent event) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      onHover: (PointerHoverEvent event) => _setPointer(event.localPosition),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // A press anywhere on the field opens the list as well as focusing it,
        // as the React field does, so the chevron, which keeps the size it is
        // drawn at, has a control the size of the field that does what it
        // does. While the list is up, a press on the field leaves it open: the
        // portal counts the field as inside the list, and only the chevron
        // closes it.
        onTap: _disabled ? null : _pressField,
        // The press half of the light. On a touch screen there is no hover at
        // all, and this is the layer that carries the effect there.
        onTapDown: (TapDownDetails details) {
          _setPointer(details.localPosition);
          if (_usable) {
            setState(() => _pressed = true);
          }
        },
        onTapUp: (TapUpDetails details) => _releasePress(),
        onTapCancel: _releasePress,
        child: shell,
      ),
    );

    // Bound outside the editor, which keeps the keys a text field needs: these
    // are the list's.
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(-1),
        SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
        SingleActivator(LogicalKeyboardKey.select): _OpenIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          // An arrow that moves nothing goes on under directional navigation.
          _MoveIntent: PlassArrowAction<_MoveIntent>(
            context,
            onArrow: (_MoveIntent intent) => _move(intent.by),
          ),
          DismissIntent: _escapeAction,
          // Only while there is a closed list to open under directional
          // navigation: otherwise Select goes on as it did, to whatever the
          // field sits in.
          if (!_open && _openable && plassArrowsMoveFocus(context))
            _OpenIntent: CallbackAction<_OpenIntent>(
              onInvoke: (_OpenIntent intent) {
                _openList();

                return null;
              },
            ),
        },
        child: shell,
      ),
    );
  }

  /// What a value is called, for a chip and for the × on it.
  String _labelOf(T value) {
    for (final option in widget.options) {
      if (option.value == value) {
        return option.label;
      }
    }

    // A value the list does not have is one it listed before, or one
    // `onCreate` made, whose label is the query it was made from.
    return _held[value] ?? '$value';
  }

  Widget _list(PlassTokens tokens, PlassColorFamily family, PlassTextScale scale) {
    final size = _size;
    final rows = _shown;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _maxPopupHeight),
      child: PlassSurfaceBox(
        surface: PlassSurface(
          fill: tokens.glassPress,
          border: Border.all(color: tokens.glassLine, width: hairline),
          ink: tokens.fg,
          blur: true,
          insets: <PlassInsetShadow>[tokens.glossGlass],
          shadows: tokens.elevation(plassElevationMax),
        ),
        borderRadius: BorderRadius.circular(tokens.radii[size]!),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: rows.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: _rowPaddingY + 2),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      color: tokens.mutedFg,
                      fontSize: scale.size,
                      height: scale.height,
                    ),
                    child: Text(widget.emptyMessage ?? PlassTheme.labelsOf(context).empty),
                  ),
                )
              // A list that cannot fit is built as it scrolls, so thousands of
              // options build the few on screen rather than all of them on
              // every key. Every row is one line, so a list taller than the
              // popup allows fills that height anyway; a shorter one keeps its
              // own, which a lazy list cannot measure.
              : rows.length * (scale.size * scale.height + _rowPaddingY * 2) + _popupInset * 2 >
                    _maxPopupHeight
              ? SizedBox(
                  height: _maxPopupHeight,
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(_popupInset),
                    itemCount: rows.length,
                    itemBuilder: (BuildContext context, int index) =>
                        _row(tokens, family, scale, rows[index], index),
                  ),
                )
              : SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(_popupInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (var index = 0; index < rows.length; index += 1)
                        _row(tokens, family, scale, rows[index], index),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _row(
    PlassTokens tokens,
    PlassColorFamily family,
    PlassTextScale scale,
    _Row<T> row,
    int index,
  ) {
    final disabled = row.option?.disabled ?? false;
    final chosen = row.option != null && _chosen.contains(row.option!.value);
    // A row that cannot be taken still lights, from the keys and the pointer
    // alike, as it does in Base UI: the highlight is where the reader is.
    final lit = index == _active;
    final ink = disabled
        ? tokens.mutedFg
        : chosen || lit || row.isCreate
        ? family.accent
        : tokens.fg;

    // The pointer and the arrow keys light the same row, which is the whole
    // reason the highlight is a number here rather than a hover state per row.
    final Widget shown = MouseRegion(
      cursor: disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      // Only a pointer that moves lights a row, as Base UI lights one on a
      // pointer move and never for a pointer at rest. A row the keys scroll
      // under a resting pointer, or a list that opens under one, is entered
      // all the same, and an enter would take the light from where the keys
      // or the opening put it.
      onHover: (_) {
        if (_highlighted != index) {
          setState(() => _highlighted = index);
        }
      },
      // Leaving a row puts its light out, as Base UI's list does, rather than
      // leaving it on a row the pointer has gone from. Onto the next row, that
      // row's own enter lights it straight after.
      onExit: (_) {
        if (_highlighted == index) {
          setState(() => _highlighted = -1);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The row's own node below carries its tap, and none while it is
        // disabled or the field cannot be changed. Left on the tree, this one
        // would wrap it in a node of its own with no name, so a screen reader
        // would meet every row twice, and a row it cannot take would offer a
        // tap that takes nothing.
        excludeFromSemantics: true,
        onTap: () => _take(index),
        child: Semantics(
          container: true,
          inMutuallyExclusiveGroup: !row.isCreate,
          selected: chosen,
          enabled: !disabled,
          onTap: disabled || !_usable ? null : () => _take(index),
          // Painted straight onto the canvas while the row can be chosen,
          // rather than through an `Opacity` at 1, which would be a layer on
          // every row of the list.
          child: PlassFiltered(
            colorFilter: null,
            opacity: disabled ? disabledOpacity : 1,
            // The family's hover tint, as the React row's `--p-soft-hover` is,
            // eased as the highlight arrives and leaves, with the ink, as its
            // `background-color` is.
            child: AnimatedContainer(
              duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                  ? Duration.zero
                  : tokens.motionDuration,
              curve: tokens.motionEase,
              decoration: BoxDecoration(
                color: lit ? family.softHover : null,
                borderRadius: BorderRadius.circular(tokens.radii[PlassSize.xs]!),
              ),
              child: PlassContentsGroup(
                paints: lit,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: _tickGutter,
                    end: 8,
                    top: _rowPaddingY,
                    bottom: _rowPaddingY,
                  ),
                  child: Stack(
                    // The mark sits in the gutter the padding just opened,
                    // which is outside this stack: clipped, it would not be
                    // drawn at all.
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      // Eased as the highlight arrives and leaves, as the React
                      // row's `color` is. Only the words: a glyph in a custom
                      // label keeps the colour it had.
                      PlassInk(
                        color: ink,
                        icons: false,
                        child: DefaultTextStyle.merge(
                          style: TextStyle(
                            fontSize: scale.size,
                            height: scale.height,
                            fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
                            leadingDistribution: TextLeadingDistribution.even,
                          ),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          child: row.isCreate
                              ? (widget.customLabel?.call(row.query!) ??
                                    Text(PlassTheme.labelsOf(context).addCustom(row.query!)))
                              : row.option!.content ?? Text(row.label),
                        ),
                      ),
                      if (chosen || row.isCreate)
                        PositionedDirectional(
                          top: 0,
                          bottom: 0,
                          start: -_tickGutter + 8,
                          child: Center(
                            child: PlassGlyph(
                              row.isCreate ? PlassGlyphShape.plus : PlassGlyphShape.check,
                              size: scale.size,
                              color: family.accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Every row is marked, lit or not, so a row keeps its place in the tree as
    // the highlight moves and its ink eases rather than starting over.
    return _reveal.mark(index: index, marked: lit, child: shown);
  }
}

/// How far a chip line is inset from the field's minimum height.
///
/// `(control height − chip height) / 2`, which is what makes a one-row combobox
/// exactly as tall as the field beside it.
const Map<PlassSize, double> _chipInset = <PlassSize, double>{
  PlassSize.xs: 1,
  PlassSize.sm: 3,
  PlassSize.md: 4,
  PlassSize.lg: 5,
  PlassSize.xl: 6,
};

/// How much room the caret keeps for itself among the chips.
const double _queryWidth = 72;

/// The chevron or the ×, in the muted ink at rest and in the family's accent
/// under the pointer, eased between the two, as the React field's are.
class _Adornment extends StatefulWidget {
  const _Adornment({
    required this.cursor,
    required this.muted,
    required this.accent,
    required this.child,
  });

  final MouseCursor cursor;

  /// The ink at rest.
  final Color muted;

  /// The ink under the pointer, or `null` for one that does nothing when
  /// pressed, which keeps the muted ink.
  final Color? accent;

  final Widget child;

  @override
  State<_Adornment> createState() => _AdornmentState();
}

class _AdornmentState extends State<_Adornment> {
  bool _hovered = false;

  void _hover(bool hovered) {
    if (_hovered != hovered) {
      setState(() => _hovered = hovered);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color? accent = widget.accent;

    return MouseRegion(
      cursor: widget.cursor,
      onEnter: (PointerEnterEvent event) => _hover(true),
      onExit: (PointerExitEvent event) => _hover(false),
      child: PlassInk(
        color: _hovered && accent != null ? accent : widget.muted,
        child: widget.child,
      ),
    );
  }
}

/// One chip in the row: a node of its own, named by its label, with its ×
/// a button inside it, as each React chip is an element of its own in the
/// chip row.
///
/// Out of the Tab order, and reached with the arrow keys from the text or
/// the chips beside it, as Base UI's chip is `tabIndex: -1`. Its × is out of
/// the focus order too, as Base UI's is; a pointer and a screen reader still
/// press it, and Backspace or Delete on the chip takes it off. The chip says
/// whether the field is disabled or read-only, as Base UI's carries
/// `aria-disabled` or `aria-readonly`.
class _Chip extends StatefulWidget {
  const _Chip({
    required this.node,
    required this.onKey,
    required this.disabled,
    required this.readOnly,
    required this.ring,
    required this.radius,
    required this.child,
  });

  final FocusNode node;
  final KeyEventResult Function(KeyEvent event) onKey;
  final bool disabled;
  final bool readOnly;
  final Color ring;
  final BorderRadius radius;
  final Widget child;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    // A ring only for a focus the keyboard brought, as `:focus-visible` has it.
    final bool ringed =
        _focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    return Focus(
      focusNode: widget.node,
      // Out of reach while the field is: a disabled field takes no focus.
      canRequestFocus: !widget.disabled,
      includeSemantics: false,
      onFocusChange: (bool focused) => setState(() => _focused = focused),
      onKeyEvent: (FocusNode node, KeyEvent event) => widget.onKey(event),
      child: Semantics(
        container: true,
        enabled: widget.disabled ? false : null,
        readOnly: widget.readOnly ? true : null,
        focused: widget.disabled ? null : _focused,
        onFocus: widget.disabled ? null : widget.node.requestFocus,
        child: CustomPaint(
          foregroundPainter: ringed
              ? PlassFocusRingPainter(color: widget.ring, borderRadius: widget.radius)
              : null,
          child: ExcludeFocus(child: widget.child),
        ),
      ),
    );
  }
}
