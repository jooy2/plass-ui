/// One value chosen from a list of them, or with `PlSelect.multiple` a set of them.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/internal/adornment.dart';
import 'package:plass_ui/src/internal/anchored.dart';
import 'package:plass_ui/src/internal/arrows.dart';
import 'package:plass_ui/src/internal/css.dart';
import 'package:plass_ui/src/internal/fieldset.dart';
import 'package:plass_ui/src/internal/focus_ring.dart';
import 'package:plass_ui/src/internal/icons.dart';
import 'package:plass_ui/src/internal/ink.dart';
import 'package:plass_ui/src/internal/inset_shadow.dart';
import 'package:plass_ui/src/internal/interaction.dart';
import 'package:plass_ui/src/internal/keys.dart';
import 'package:plass_ui/src/internal/list_reveal.dart';
import 'package:plass_ui/src/internal/notch.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/surface.dart';
import 'package:plass_ui/src/internal/text.dart';
import 'package:plass_ui/src/internal/tick.dart';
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

/// How far the list stands off the trigger.
const double _standoff = 6;

/// Moves the highlight through the list.
class _MoveIntent extends Intent {
  const _MoveIntent(this.by);

  final int by;
}

/// Jumps it to one end.
class _EdgeIntent extends Intent {
  const _EdgeIntent(this.toEnd);

  final bool toEnd;
}

/// Adds the highlighted row to a set, or takes it off.
class _ToggleIntent extends Intent {
  const _ToggleIntent();
}

/// The box or the ring a row draws in its tick's gutter, at every size: the
/// same box the tick takes, so the label does not move between modes.
const double _controlSize = 16;

/// How a row of a [PlSelect] says it is chosen.
enum PlSelectIndicator {
  /// A tick on the chosen rows only.
  check,

  /// A box on every row, ticked once the row is chosen. For [PlSelect.multiple]:
  /// a box says "any of these".
  checkbox,

  /// A ring on every row, with a dot once the row is chosen. For a select that
  /// holds one value: a ring says "one of these".
  radio,
}

/// One choice.
///
/// A description rather than a widget, for the reason a [PlRadioOption] is one:
/// the select owns the highlight, the arrow keys and what the trigger says, so
/// it has to know which option is chosen, which are available and what each one
/// is called.
@immutable
class PlSelectOption<T> {
  /// Creates an option.
  const PlSelectOption({required this.value, this.label, this.disabled = false});

  /// What [PlSelect.value] holds, and what [PlSelect.onChanged] reports.
  final T value;

  /// Shown in the list and in the trigger. The value's own `toString` if it is
  /// left out.
  final Widget? label;

  /// Unavailable, but still listed — the option exists, it just cannot be taken.
  final bool disabled;
}

/// One value chosen from a list of them, or with [PlSelect.multiple] a set of
/// them.
///
/// ```dart
/// PlSelect<String>(
///   label: const Text('City'),
///   value: city,
///   onChanged: (String? next) => setState(() => city = next),
///   options: const <PlSelectOption<String>>[
///     PlSelectOption<String>(value: 'kr-11', label: Text('Seoul')),
///     PlSelectOption<String>(value: 'jp-13', label: Text('Tokyo')),
///   ],
/// )
/// ```
///
/// The trigger is a [PlTextField]'s shell wearing a chevron, on purpose: a form
/// where the select is a different height, radius or material from the fields
/// around it is a form that looks assembled rather than designed.
///
/// The list is the same floating sheet a `PlTooltip`'s plate is — the glass at
/// its most opaque, because it has a page under it rather than a sheet, and a
/// 62%-translucent pane over arbitrary body copy is a pane you read the body
/// copy through.
///
/// The trigger holds its width at the longest label it could ever say, so
/// choosing a shorter one does not shrink the field out from under the pointer
/// that chose it.
///
/// [PlSelect.multiple] holds a set of values instead of one. A press on a row
/// adds it or takes it off, the list stays open for the next one, and the
/// trigger writes the chosen labels in the order they were chosen.
///
/// Needs an [Overlay] above it, which `WidgetsApp` with a navigator and
/// `MaterialApp` both provide.
class PlSelect<T> extends StatefulWidget {
  /// Creates a select holding one value.
  const PlSelect({
    required this.options,
    required this.value,
    this.onChanged,
    this.indicator = PlSelectIndicator.check,
    this.closeOnSelect = true,
    this.open,
    this.onOpenChanged,
    this.placeholder,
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
       ),
       assert(
         indicator != PlSelectIndicator.checkbox,
         'A checkbox says "any of these", and this select holds one value. '
         'Use PlSelectIndicator.radio, or PlSelect.multiple.',
       );

  /// Creates a select holding a set of values.
  ///
  /// [value] is the set, in the order it was chosen, and [onChanged] is called
  /// with the whole new set: a value taken off leaves the rest in their order,
  /// and a value added goes at the end. They keep the single select's names,
  /// and reach the widget as [values] and [onValuesChanged].
  const PlSelect.multiple({
    required this.options,
    required List<T> value,
    ValueChanged<List<T>>? onChanged,
    this.indicator = PlSelectIndicator.checkbox,
    this.closeOnSelect = false,
    this.open,
    this.onOpenChanged,
    this.placeholder,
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
       values = value,
       onChanged = null,
       onValuesChanged = onChanged,
       multiple = true,
       assert(
         elevation >= plassElevationMin && elevation <= plassElevationMax,
         'elevation must be between $plassElevationMin and $plassElevationMax',
       ),
       assert(
         indicator != PlSelectIndicator.radio,
         'A radio says "one of these", and this select holds several. '
         'Use PlSelectIndicator.checkbox, or the single PlSelect.',
       );

  /// The choices, in order.
  final List<PlSelectOption<T>> options;

  /// The chosen value, or `null` for none. The single select only.
  final T? value;

  /// Called with the value that was chosen. The single select only.
  final ValueChanged<T?>? onChanged;

  /// The chosen values, in the order they were chosen. Given to
  /// [PlSelect.multiple] as its `value`.
  ///
  /// A value no option holds is kept here and left out of what the trigger
  /// says.
  final List<T> values;

  /// Called with the new set. Given to [PlSelect.multiple] as its `onChanged`.
  final ValueChanged<List<T>>? onValuesChanged;

  /// Whether this is the select holding a set. Set by the constructor.
  final bool multiple;

  /// How a row says it is chosen.
  ///
  /// [PlSelectIndicator.check] by default, and [PlSelectIndicator.checkbox]
  /// for [PlSelect.multiple]. A checkbox on a single select, or a radio on a
  /// multiple one, is refused by an assertion and drawn as the control that
  /// matches the mode.
  final PlSelectIndicator indicator;

  /// Whether choosing a row closes the list.
  ///
  /// `true` by default, and `false` for [PlSelect.multiple]. Off, the value
  /// still changes on each press. Escape, a press outside, the system back, a
  /// press on the trigger and the focus leaving close it as always.
  final bool closeOnSelect;

  /// Whether the list is up. Leave it out and the select holds its own.
  ///
  /// A select that cannot be used, read-only, disabled or with no callback,
  /// stays shut whatever this says. A list opened from here lands as one
  /// opened by a press does: on the chosen row, with the focus on the trigger.
  final bool? open;

  /// Called when the list should open or close. A press that [closeOnSelect]
  /// keeps from closing the list is not a close, and is not reported.
  final ValueChanged<bool>? onOpenChanged;

  /// Shown in the trigger while nothing is chosen.
  final Widget? placeholder;

  /// Chords the trigger answers to, in the vocabulary [PlHotKeys] draws.
  ///
  /// `{'Mod+Enter': save, 'Escape': cancel}` — the same string a [PlHotKeys]
  /// beside the field would print, so the cap and the binding cannot drift. A
  /// chord that matches is **consumed**: the callback runs and the key goes no
  /// further. Binding a bare `Enter` takes it from the trigger, which otherwise
  /// uses it to open and commit the list.
  final PlassHotKeys? hotKeys;

  /// What the trigger's well is cut into.
  final PlassVariant variant;

  /// Height and type scale.
  final PlassSize? size;

  /// Semantic colour role. It reaches the edge, the ring and the chosen row.
  final PlassColor? color;

  /// Horizontal padding. Never the height.
  final PlassDensity? density;

  /// Drop shadow depth of the **trigger**.
  ///
  /// `0`, like a [PlTextField]: a field is cut into the sheet rather than
  /// resting on it. The list has its own, fixed at the top of the ladder — it
  /// genuinely floats above the page, which is the one case elevation is for.
  final PlassElevation elevation;

  /// The name of what the select holds.
  final Widget? label;

  /// Where the [label] goes — above the trigger, in its top edge, or inside it
  /// where the choice would be written until the select is focused, open or
  /// holds a value. With a [startIcon] a floating label stays in the edge,
  /// because the icon is where it would rest.
  ///
  /// Falls back to the nearest [PlassTheme], then to [PlassFieldLabelPlacement.top].
  final PlassFieldLabelPlacement? labelPlacement;

  /// Helper text below it.
  final Widget? description;

  /// Error message below it. Its presence also turns the select invalid.
  final Widget? error;

  /// Forces the invalid state without a message.
  final bool? invalid;

  /// Content before the value.
  final Widget? startIcon;

  /// Stretches to the width of the container.
  final bool fullWidth;

  /// The value is shown but cannot be changed, and the list does not open.
  final bool readOnly;

  /// Unavailable.
  final bool disabled;

  /// The name a screen reader gives the select.
  final String? semanticLabel;

  /// Drive focus from outside.
  final FocusNode? focusNode;

  /// Takes focus as it is inserted into the tree.
  final bool autofocus;

  @override
  State<PlSelect<T>> createState() => _PlSelectState<T>();
}

class _PlSelectState<T> extends State<PlSelect<T>> {
  PlassSize get _size => widget.size ?? PlassTheme.sizeOf(context) ?? PlassSize.md;
  PlassColor get _color => widget.color ?? PlassTheme.colorOf(context) ?? PlassColor.primary;
  PlassDensity get _density =>
      widget.density ?? PlassTheme.densityOf(context) ?? PlassDensity.standard;
  PlassFieldLabelPlacement get _labelPlacement =>
      widget.labelPlacement ?? PlassTheme.labelPlacementOf(context) ?? PlassFieldLabelPlacement.top;

  final ScrollController _scroll = ScrollController();
  final PlassRowReveal _reveal = PlassRowReveal();
  FocusNode? _owned;

  /// The list's own state, for a select whose caller leaves [PlSelect.open] out.
  bool _ownOpen = false;

  /// Whether the fieldset round the select was disabled, or `null` before the
  /// select has looked.
  bool? _fieldsetDisabled;

  /// Which row the keyboard is on. `-1` is none, which is what an empty list and
  /// a freshly opened select with nothing chosen both are.
  int _highlighted = -1;

  @override
  void initState() {
    super.initState();

    // A list its caller opens from the start lands once the select is on
    // screen, and its trigger can take the focus.
    if (widget.open ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((Duration _) {
        if (mounted && _open) {
          setState(_arrive);
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // A fieldset round the select that is disabled is a lock as well, from
    // the moment it is: a select put on screen locked has nothing to close.
    final bool fieldsetDisabled = PlassFieldsetScope.disabledOf(context);

    if (fieldsetDisabled && _fieldsetDisabled == false && _held) {
      _closeAfterLock();
    }

    _fieldsetDisabled = fieldsetDisabled;
  }

  @override
  void didUpdateWidget(PlSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    // A list its caller opens lands as one opened by a press does.
    if ((widget.open ?? false) && !(oldWidget.open ?? false) && _usable) {
      _arrive();
    }

    final bool locked = widget.readOnly || widget.disabled;

    if (locked && !(oldWidget.readOnly || oldWidget.disabled) && _held) {
      _closeAfterLock();
    }
  }

  /// Closes a list that a lock arrived under, and tells the caller.
  ///
  /// The lock hides the list at once, since a select that cannot be used
  /// stays shut. Closing it as well means lifting the lock does not drop the
  /// list over the form at nobody's asking, and a caller following the list
  /// hears that it went. After the frame, because a caller that answers by
  /// rebuilding cannot do so in the middle of one.
  void _closeAfterLock() {
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) {
        _setOpen(false);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _owned?.dispose();
    super.dispose();
  }

  FocusNode get _focusNode => widget.focusNode ?? (_owned ??= FocusNode(debugLabel: 'PlSelect'));

  /// [PlSelect.disabled], or a disabled [PlFieldset] around it.
  bool get _disabled => widget.disabled || PlassFieldsetScope.disabledOf(context);

  bool get _usable =>
      !_disabled &&
      !widget.readOnly &&
      (widget.multiple ? widget.onValuesChanged != null : widget.onChanged != null);

  /// What the list was last asked to be: the caller's [PlSelect.open], or the
  /// select's own.
  bool get _held => widget.open ?? _ownOpen;

  /// Whether the list is up. A select that cannot be used stays shut whatever
  /// [_held] says.
  bool get _open => _held && _usable;

  /// Whether the option at [index] is chosen.
  bool _isChosen(int index) {
    final value = widget.options[index].value;

    return widget.multiple ? widget.values.contains(value) : value == widget.value;
  }

  /// The first chosen row in the order of the list, or `-1` for none. With
  /// [PlSelect.multiple] that is not the first value chosen, so the list opens
  /// on the row nearest its top rather than wherever the set happened to start.
  int get _chosen => widget.multiple
      ? widget.options.indexWhere(
          (PlSelectOption<T> option) => widget.values.contains(option.value),
        )
      : widget.options.indexWhere((PlSelectOption<T> option) => option.value == widget.value);

  /// Whether the trigger has something to say other than its placeholder.
  bool get _holdsValue => widget.multiple ? widget.values.isNotEmpty : _chosen >= 0;

  /// The options the chosen values name, in the order they were chosen. A value
  /// no option holds is left out.
  List<PlSelectOption<T>> get _chosenOptions => <PlSelectOption<T>>[
    for (final T value in widget.values)
      ...widget.options.where((PlSelectOption<T> option) => option.value == value).take(1),
  ];

  /// What a row draws: a checkbox on a single select, or a radio on a multiple
  /// one, is drawn as the control that matches the mode.
  PlSelectIndicator get _indicator => switch (widget.indicator) {
    PlSelectIndicator.check => PlSelectIndicator.check,
    _ => widget.multiple ? PlSelectIndicator.checkbox : PlSelectIndicator.radio,
  };

  /// Readies the list as it comes up, whether a press, a key or the caller
  /// opened it.
  ///
  /// The trigger takes focus, because the list's keys are bound to the
  /// trigger: an open select nothing is focused on is a list the arrow keys
  /// cannot reach. And the list opens on the chosen row, or on the first one
  /// that can be taken.
  void _arrive() {
    _focusNode.requestFocus();
    _highlighted = _chosen >= 0 ? _chosen : _next(-1, 1);
    _reveal.reveal(_scroll, _highlighted, widget.options.length);
  }

  /// Asks for the list to open or close. The select's own state changes only
  /// when its caller leaves [PlSelect.open] out, and the caller hears either
  /// way.
  void _setOpen(bool next) {
    if (next == _held || (next && !_usable)) {
      return;
    }

    if (widget.open == null) {
      setState(() => _ownOpen = next);
    }

    widget.onOpenChanged?.call(next);
  }

  void _openList() {
    if (!_usable || _open) {
      return;
    }

    setState(_arrive);
    _setOpen(true);
  }

  void _close() => _setOpen(false);

  /// The next row in [by]'s direction that can actually be taken.
  int _next(int from, int by) {
    final count = widget.options.length;

    for (var step = 1; step <= count; step += 1) {
      final index = (from + by * step) % count;
      final wrapped = index < 0 ? index + count : index;

      if (!widget.options[wrapped].disabled) {
        return wrapped;
      }
    }

    return -1;
  }

  /// Opens the list, or moves the highlight [by] rows through the open one.
  ///
  /// Says whether the key did anything, which on a closed select that cannot
  /// open, disabled or read-only, it did not. An open list keeps the arrows
  /// whatever they do: the focus is on the trigger, and an arrow handed on
  /// would take it off with the list still up.
  ///
  /// Under directional navigation a closed select does not open on an arrow:
  /// the arrows are how a remote moves from one control to the next, so they
  /// go on to the focus system, and the trigger opens with Enter or Select, as
  /// any button there does.
  bool _move(int by) {
    if (!_open) {
      if (plassArrowsMoveFocus(context)) {
        return false;
      }

      _openList();

      return _open;
    }

    final next = _next(_highlighted, by);

    if (next >= 0 && next != _highlighted) {
      setState(() => _highlighted = next);
      _reveal.reveal(_scroll, next, widget.options.length);
    }

    return true;
  }

  void _edge(bool toEnd) {
    if (!_open) {
      return;
    }

    final next = toEnd ? _next(widget.options.length, -1) : _next(-1, 1);

    if (next >= 0) {
      setState(() => _highlighted = next);
      _reveal.reveal(_scroll, next, widget.options.length);
    }
  }

  /// Takes the row at [index], or with [PlSelect.multiple] adds it to the set
  /// or takes it off, and closes the list if [PlSelect.closeOnSelect] says so.
  void _take(int index) {
    if (index < 0 || index >= widget.options.length || widget.options[index].disabled) {
      return;
    }

    final value = widget.options[index].value;

    if (widget.multiple) {
      // A value taken off leaves the rest in their order, and one added goes at
      // the end, so the trigger keeps saying them in the order they came.
      widget.onValuesChanged?.call(
        widget.values.contains(value)
            ? <T>[
                for (final T held in widget.values)
                  if (held != value) held,
              ]
            : <T>[...widget.values, value],
      );
    } else {
      widget.onChanged?.call(value);
    }

    if (widget.closeOnSelect) {
      _close();
    }
  }

  /// What the trigger says, and what it must stay wide enough to say.
  Widget _label(PlSelectOption<T> option) {
    return option.label ?? Text('${option.value}');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlassTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hasError = widget.error != null;
    final isInvalid = widget.invalid ?? hasError;
    final family = tokens.family(isInvalid ? PlassColor.danger : _color);

    final size = _size;
    final scale = controlTextLeading[size]!;
    final meta = metaText[size]!;
    final radius = BorderRadius.circular(tokens.radii[size]!);
    final chosen = _chosen;
    final (:notched, :float) = resolveNotch(
      _labelPlacement,
      hasLabel: widget.label != null,
      startTaken: widget.startIcon != null,
    );

    // One widget for both placements, so the label a reader taps and the label
    // a screen reader reads are the same widget wherever it is drawn — the
    // exclusion included, or the notch would name the trigger a second time.
    // The trigger is named by `semanticLabel`, or else by the label's words.
    // Above the trigger, the label is read on its own only when the trigger is
    // named by something else. In the notch it sits inside the trigger's node,
    // where it would be added to the name the trigger already has, so it is
    // left out whenever there is one.
    final bool triggerNamed = widget.semanticLabel != null || plassTextOf(widget.label) != null;
    final Widget? labelNode = widget.label == null
        ? null
        : ExcludeSemantics(
            excluding: notched
                ? triggerNamed
                : widget.semanticLabel == null && plassTextOf(widget.label) != null,
            child: DefaultTextStyle.merge(
              // In a notch the size, the weight and the ink are the notch's,
              // since a floating label changes all three as it moves.
              style: notched
                  ? null
                  : TextStyle(
                      color: _disabled ? tokens.mutedFg : tokens.fg,
                      fontSize: meta,
                      fontWeight: FontWeight.w600,
                    ),
              child: widget.label!,
            ),
          );

    Widget trigger = PlassInteractive(
      onTap: _open ? () => _take(_highlighted) : _openList,
      enabled: !_disabled,
      interactive: _usable,
      cursor: _disabled
          ? SystemMouseCursors.forbidden
          : _usable
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      // Space would scroll a page under a closed select, and the arrow keys
      // below are what opens it from the keyboard anyway.
      //
      // And the trigger stands down from Enter entirely when the caller has
      // bound it: this binding sits closer to the focused node than a `hotKeys`
      // map can, so standing down is the only way a chord a caller asked for is
      // actually theirs.
      shortcuts: plassClaimsBareKey(widget.hotKeys, 'enter')
          ? const <ShortcutActivator, Intent>{}
          : PlassInteractive.enterOnly,
      onFocusChange: (bool has) {
        if (!has) {
          _close();
        }
      },
      builder: (BuildContext context, PlassInteraction state) {
        // A floating label rests only while nothing is chosen, the trigger
        // does not have the focus and the list is shut.
        final bool resting = float && !_holdsValue && !_focusNode.hasFocus && !_open;

        final surface = fieldSurface(
          tokens,
          family,
          invalid: isInvalid,
          variant: widget.variant,
          elevation: widget.elevation,
          hovered: state.hovered,
          focused: state.focusVisible || _open,
          readOnly: widget.readOnly,
          disabled: _disabled,
        );

        Widget shell = ConstrainedBox(
          constraints: BoxConstraints(minHeight: controlHeight[size]!),
          child: PlassSurfaceBox(
            // A notched trigger hands its edge over: the line round it has a
            // gap in it, and a gap is not something a border can have.
            surface: notched ? surface.withoutBorder() : surface,
            borderRadius: radius,
            // The interaction light. A trigger is a field, and a field
            // answering a pointer is as true a claim as a key answering one —
            // and not one a locked field makes.
            pointer: state.pointer,
            glow: _usable ? tokens.fieldGlow(family) : null,
            glowVisible: state.hovered,
            flash: _usable ? tokens.fieldFlash(family) : null,
            flashVisible: state.pressed,
            reduceMotion: reduceMotion,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: paddingX[_density]![size]!),
              child: Row(
                mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
                spacing: gap[size]!,
                children: <Widget>[
                  if (widget.startIcon != null)
                    PlassFieldAdornment(size: size, child: widget.startIcon!),
                  // Stretched only when the field was told to fill its
                  // container: with `fullWidth` off the trigger is as wide as
                  // its widest label, and the chevron belongs against that
                  // rather than out at the end of a box nobody asked for.
                  if (widget.fullWidth)
                    Expanded(
                      child: _value(tokens, scale, chosen: chosen, float: float, resting: resting),
                    )
                  else
                    Flexible(
                      child: _value(tokens, scale, chosen: chosen, float: float, resting: resting),
                    ),
                  // The chevron is the one thing here that may turn: it is a
                  // glyph, not a label, and nothing about it resamples.
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: reduceMotion ? Duration.zero : tokens.motionDuration,
                    curve: tokens.motionEase,
                    child: PlassGlyph(
                      PlassGlyphShape.chevron,
                      size: scale.size * iconScale,
                      color: tokens.mutedFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        shell = plassStateFilter(
          child: shell,
          disabled: _disabled,
          readOnly: widget.readOnly,
          lit: false,
        );

        if (notched) {
          // No ring here: an outline is a rectangle and the label is sitting on
          // the edge it would be drawn along, so the edge itself thickens.
          shell = PlassFieldNotch(
            size: size,
            density: _density,
            disabled: _disabled,
            float: float,
            resting: resting,
            edge: notchEdgePainter(
              tokens,
              family,
              invalid: isInvalid,
              variant: widget.variant,
              borderRadius: radius,
              hovered: state.hovered,
              focused: state.focusVisible || _open,
              readOnly: widget.readOnly,
              disabled: _disabled,
            ),
            label: labelNode!,
            child: shell,
          );
        } else {
          shell = CustomPaint(
            foregroundPainter: state.focusVisible
                ? PlassFocusRingPainter(color: family.ring, borderRadius: radius)
                : null,
            child: shell,
          );
        }

        // Said on the trigger's own node, which is in here, and nothing while
        // the select is disabled, which is when it takes no focus.
        final focus = plassFocusSemanticsOf(context);

        return Semantics(
          container: true,
          button: true,
          expanded: _open,
          readOnly: widget.readOnly,
          enabled: !_disabled,
          // The field's label names the trigger, as the React build's label
          // does through Base UI's Field. What is chosen is the value.
          label: widget.semanticLabel ?? plassTextOf(widget.label),
          value: widget.multiple
              ? _spokenSet()
              : chosen >= 0
              ? _spoken(widget.options[chosen])
              : null,
          focused: focus.focused,
          onFocus: focus.onFocus,
          onTap: _usable ? _openList : null,
          child: shell,
        );
      },
    );

    // Bound outside the trigger's own shortcuts, which keep Enter: these are the
    // keys a list needs and a button does not.
    trigger = Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.arrowDown): const _MoveIntent(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): const _MoveIntent(-1),
        const SingleActivator(LogicalKeyboardKey.home): const _EdgeIntent(false),
        const SingleActivator(LogicalKeyboardKey.end): const _EdgeIntent(true),
        const SingleActivator(LogicalKeyboardKey.escape): const DismissIntent(),
        // An open set takes Space as well as Enter for the lit row, as a list of
        // checkboxes does. Only while it is open: a closed trigger leaves Space
        // to whatever is around it, as it always has.
        if (_open && widget.multiple)
          const SingleActivator(LogicalKeyboardKey.space): const _ToggleIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          // An arrow on a closed select that cannot open goes on to the focus
          // system under directional navigation.
          _MoveIntent: PlassArrowAction<_MoveIntent>(
            context,
            onArrow: (_MoveIntent intent) => _move(intent.by),
          ),
          _EdgeIntent: CallbackAction<_EdgeIntent>(
            onInvoke: (_EdgeIntent intent) {
              _edge(intent.toEnd);

              return null;
            },
          ),
          _ToggleIntent: CallbackAction<_ToggleIntent>(
            onInvoke: (_ToggleIntent intent) {
              _take(_highlighted);

              return null;
            },
          ),
          // Only while the list is open, so a closed trigger hands Escape on to
          // a modal it sits in: an action that maps the intent stops the
          // search for one, whatever it does with it.
          if (_open)
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (DismissIntent intent) {
                _close();

                return null;
              },
            ),
        },
        // Nearer the focused node than the list's own shortcuts above it, so a
        // caller who binds `Escape` or an arrow takes it from the list. Enter is
        // the one the trigger has to be told to give up, which is what the
        // `shortcuts` above does.
        child: plassHotKeyScope(hotKeys: widget.hotKeys, child: trigger),
      ),
    );

    final field = PlassAnchoredPortal(
      open: _open,
      side: PlassSide.bottom,
      align: PlassAlign.start,
      offset: _standoff,
      anchorWidth: PlassAnchorWidth.atLeast,
      onDismiss: _close,
      popup: _list(tokens, family, scale),
      child: trigger,
    );

    final stack = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: stackGap[size]!,
      children: <Widget>[
        // Left out of the tree when its words already name the trigger, so the
        // label is not read once on its own and again as the trigger.
        if (labelNode != null && !notched) labelNode,
        field,
        if (widget.description != null)
          DefaultTextStyle.merge(
            style: TextStyle(color: tokens.mutedFg, fontSize: meta),
            child: widget.description!,
          ),
        if (hasError)
          DefaultTextStyle.merge(
            style: TextStyle(color: family.accent, fontSize: meta),
            child: widget.error!,
          ),
      ],
    );

    return widget.fullWidth ? stack : IntrinsicWidth(child: stack);
  }

  /// The chosen label, over every label it could have been.
  ///
  /// The samples are laid out and not painted, so the trigger is as wide as the
  /// longest thing it could ever say: a field that shrank when a shorter option
  /// was taken would move out from under the pointer that took it.
  Widget _value(
    PlassTokens tokens,
    PlassTextScale scale, {
    required int chosen,
    required bool float,
    required bool resting,
  }) {
    // A `fullWidth` trigger takes its width from its container, so it lays out
    // no samples: every label built there would be work for nothing. A
    // floating label is one of them, since it rests where the value is written
    // and at the value's size, and a trigger as wide as its longest option
    // would otherwise cut its own name short the moment the name came down.
    final samples = widget.fullWidth
        ? const <Widget>[]
        : <Widget?>[
            for (final option in widget.options) _sample(_label(option)),
            _sample(widget.placeholder),
            if (float) _sample(widget.label),
          ].nonNulls.toList();

    // With `multiple`, the chosen labels joined. They can be longer than any
    // one label, so they are laid over the samples rather than among them: a
    // positioned child counts in neither the stack's size nor its intrinsic
    // width, so the samples alone decide how wide the trigger is, and the
    // words are cut with an ellipsis inside it. A full-width trigger has no
    // samples, and its width comes from its container anyway.
    final Widget? set = widget.multiple && widget.values.isNotEmpty
        ? ExcludeSemantics(child: _joined(_chosenOptions))
        : null;

    return DefaultTextStyle.merge(
      style: TextStyle(
        color: _holdsValue ? tokens.fg : tokens.mutedFg,
        fontSize: scale.size,
        height: scale.height,
        leadingDistribution: TextLeadingDistribution.even,
      ),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: <Widget>[
          for (final sample in samples)
            Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: sample,
            ),
          // The chosen label is the trigger's value already, and read again as
          // its name it would be said twice.
          if (set != null)
            if (samples.isEmpty)
              set
            else
              Positioned.fill(
                child: Align(alignment: AlignmentDirectional.centerStart, child: set),
              )
          else if (!widget.multiple && chosen >= 0)
            ExcludeSemantics(child: _label(widget.options[chosen]))
          else if (widget.placeholder != null && float)
            // Out of the way while a floating label rests where it is written,
            // and back over the same time as the label rises. Out of sight
            // only: it stays in the semantics, since a reader who moves to the
            // trigger gives it the focus, which raises the label and brings the
            // placeholder back, as the React build keeps it.
            PlassInk(
              color: resting ? tokens.mutedFg.withValues(alpha: 0) : tokens.mutedFg,
              child: widget.placeholder!,
            )
          else
            widget.placeholder ?? const SizedBox.shrink(),
        ],
      ),
    );
  }

  /// A label as it is laid out to hold the width, or `null` when it has no
  /// words to hold it with.
  ///
  /// A plain [Text] is itself. Anything else is the words in it, drawn as a
  /// [Text], rather than built: a list of 250 countries with a flag in each
  /// would otherwise load 250 flags to hold one trigger open, and the width
  /// the words need is the width that matters.
  Widget? _sample(Widget? label) {
    if (label is Text && label.data != null) {
      return label;
    }

    final words = plassTextWithin(label);

    return words.isEmpty ? null : Text(words);
  }

  /// What a screen reader calls an option, when it can.
  String? _spoken(PlSelectOption<T> option) {
    final label = option.label;

    return label is Text ? label.data : '${option.value}';
  }

  /// What a screen reader calls a set: the chosen labels in the order they
  /// were chosen, as the trigger writes them, or nothing for an empty one.
  String? _spokenSet() {
    final words = _chosenOptions.map(_spoken).nonNulls.join(', ');

    return words.isEmpty ? null : words;
  }

  /// The chosen labels in one line, a comma between each two.
  ///
  /// One run of text rather than a row of widgets, so the line is cut with an
  /// ellipsis where it runs out of room. A label that is a plain [Text] joins
  /// it as its words, in its own style, and any other label is drawn in place.
  Widget _joined(List<PlSelectOption<T>> chosen) {
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          for (var index = 0; index < chosen.length; index += 1) ...<InlineSpan>[
            if (index > 0) const TextSpan(text: ', '),
            switch (_label(chosen[index])) {
              final Text text when text.data != null => TextSpan(
                text: text.data,
                style: text.style,
              ),
              final Widget label => WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: label,
              ),
            },
          ],
        ],
      ),
    );
  }

  Widget _list(PlassTokens tokens, PlassColorFamily family, PlassTextScale scale) {
    final size = _size;
    final radius = tokens.radii[size]!;
    final indicator = _indicator;

    // As wide as its widest row and no wider — a scroll view fills whatever
    // cross-axis room it is given, and what it is given here is the screen. The
    // anchor's width comes back as a *minimum* from the portal, so the list is
    // never narrower than the field it belongs to either.
    return IntrinsicWidth(
      child: ConstrainedBox(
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
          borderRadius: BorderRadius.circular(radius),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(_popupInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (var index = 0; index < widget.options.length; index += 1)
                    _row(
                      tokens,
                      family,
                      scale,
                      index: index,
                      chosen: _isChosen(index),
                      indicator: indicator,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(
    PlassTokens tokens,
    PlassColorFamily family,
    PlassTextScale scale, {
    required int index,
    required bool chosen,
    required PlSelectIndicator indicator,
  }) {
    final option = widget.options[index];
    final lit = index == _highlighted && !option.disabled;
    // A row a tick marks writes a chosen label in the accent, at a heavier
    // weight. A row with a box or a ring leaves its words alone: the control
    // says which rows are chosen, and a label that turned bold as it was
    // ticked would widen the list under a pointer that is ticking the next.
    final bool emphasised = chosen && indicator == PlSelectIndicator.check;
    final ink = option.disabled
        ? tokens.mutedFg
        : emphasised || lit
        ? family.accent
        : tokens.fg;

    // The pointer and the arrow keys light the same row, which is the whole
    // reason the highlight is a number here rather than a hover state per row.
    final Widget row = MouseRegion(
      cursor: option.disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      // Only a pointer that moves lights a row, as Base UI lights one on a
      // pointer move and never for a pointer at rest. A row the keys scroll
      // under a resting pointer, or a list that opens under one, is entered
      // all the same, and an enter would take the light from where the keys
      // or the opening put it.
      onHover: (_) {
        if (!option.disabled && _highlighted != index) {
          setState(() => _highlighted = index);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The option's own node below carries its tap, and none while it is
        // disabled. Left on the tree, this one would wrap it in a node of its
        // own with no name, so a screen reader would meet every option twice,
        // and a disabled one would offer a tap that takes nothing.
        excludeFromSemantics: true,
        onTap: () => _take(index),
        child: Semantics(
          container: true,
          // One of a set only while the select holds one value; a set's rows
          // are chosen independently of each other.
          inMutuallyExclusiveGroup: !widget.multiple,
          selected: chosen,
          enabled: !option.disabled,
          onTap: option.disabled ? null : () => _take(index),
          // Painted straight onto the canvas while the option can be chosen,
          // rather than through an `Opacity` at 1, which would be a layer on
          // every option of the list.
          child: PlassFiltered(
            colorFilter: null,
            opacity: option.disabled ? disabledOpacity : 1,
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
                    // The tick sits in the gutter the padding just opened,
                    // which is outside this stack: clipped, it would not be
                    // drawn at all.
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      // Eased as the highlight arrives and leaves, as the React
                      // row's `color` is. Only the words: a glyph in an
                      // option's label keeps the colour it had.
                      PlassInk(
                        color: ink,
                        icons: false,
                        child: DefaultTextStyle.merge(
                          style: TextStyle(
                            fontSize: scale.size,
                            height: scale.height,
                            fontWeight: emphasised ? FontWeight.w600 : FontWeight.w400,
                            leadingDistribution: TextLeadingDistribution.even,
                          ),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          child: _label(option),
                        ),
                      ),
                      if (indicator != PlSelectIndicator.check)
                        // On every row, so a row chosen while the list stays
                        // open answers with the control's own motion, and one
                        // taken off draws back out.
                        PositionedDirectional(
                          top: 0,
                          bottom: 0,
                          start: -_tickGutter + 8,
                          child: Center(
                            child: _RowControl(
                              round: indicator == PlSelectIndicator.radio,
                              chosen: chosen,
                              disabled: option.disabled,
                              family: family,
                            ),
                          ),
                        )
                      else if (chosen)
                        PositionedDirectional(
                          top: 0,
                          bottom: 0,
                          start: -_tickGutter + 8,
                          child: Center(
                            child: PlassGlyph(
                              PlassGlyphShape.check,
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
    return _reveal.mark(index: index, marked: lit, child: row);
  }
}

/// The box or the ring a row draws in its tick's gutter.
///
/// It is the library's own checkbox and radio as they are drawn rather than as
/// controls: clear glass with the neutral hairline round it, filled with the
/// family's gradient once the row is chosen, the tick laid down along its
/// length and the dot grown out of the middle, never scaled. There is no focus
/// ring, because the row holds the highlight and its tint is what marks it, and
/// no blur, because the list it sits on already blurs.
///
/// It is a picture of the row's state and not a control. The row is the option
/// a screen reader meets and the one thing a tap reaches, so this is left out
/// of the semantics and takes no input: a checkbox inside an option is two
/// controls in one, and is read twice.
///
/// A row that cannot be taken is already drawn at a disabled control's fade,
/// so the control only drains its colour, as a disabled [PlCheckbox] does, and
/// does not fade a second time.
class _RowControl extends StatelessWidget {
  const _RowControl({
    required this.round,
    required this.chosen,
    required this.disabled,
    required this.family,
  });

  /// A ring rather than a box.
  final bool round;

  final bool chosen;
  final bool disabled;
  final PlassColorFamily family;

  @override
  Widget build(BuildContext context) {
    final tokens = PlassTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion ? Duration.zero : tokens.motionDuration;
    final dot = tickDot[PlassSize.sm]!;

    Widget control = AnimatedContainer(
      duration: duration,
      curve: tokens.motionEase,
      width: _controlSize,
      height: _controlSize,
      decoration: BoxDecoration(
        shape: round ? BoxShape.circle : BoxShape.rectangle,
        // The tick's own fillet at this size, so a box never reads as round.
        borderRadius: round ? null : BorderRadius.circular(tickRadius[PlassSize.sm]!),
        color: chosen ? null : tokens.glass,
        gradient: chosen ? family.fill : null,
        border: chosen ? null : Border.all(color: tokens.border, width: hairline),
      ),
      child: Center(
        child: round
            ? AnimatedContainer(
                duration: duration,
                curve: tokens.motionEase,
                width: chosen ? dot : 0,
                height: chosen ? dot : 0,
                decoration: BoxDecoration(shape: BoxShape.circle, color: family.onSolid),
              )
            : SizedBox.square(
                dimension: _controlSize * plassTickMarkFraction,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: chosen ? 1 : 0),
                  duration: duration,
                  curve: tokens.motionEase,
                  builder: (BuildContext context, double drawn, Widget? child) {
                    return CustomPaint(
                      painter: PlassTickPainter(color: family.onSolid, dash: false, drawn: drawn),
                    );
                  },
                ),
              ),
      ),
    );

    if (disabled) {
      control = PlassFiltered(colorFilter: saturationFilter(disabledSaturation), child: control);
    }

    return ExcludeSemantics(child: control);
  }
}
