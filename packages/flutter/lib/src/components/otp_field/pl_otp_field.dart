/// A row of one-character slots: a PIN, a texted verification code.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/internal/editor.dart';
import 'package:plass_ui/src/internal/fieldset.dart';
import 'package:plass_ui/src/internal/focus_ring.dart';
import 'package:plass_ui/src/internal/keys.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/surface.dart';
import 'package:plass_ui/src/theme/theme.dart';
import 'package:plass_ui/src/theme/tokens.dart';
import 'package:plass_ui/src/types.dart';

/// What may be typed into a slot.
///
/// [PlOtpCharset.numeric] is the default because that is what a texted code is,
/// and it is also what puts a number pad in front of a phone.
/// [PlOtpCharset.any] accepts whatever the keyboard produces — for a licence
/// key with punctuation in it.
enum PlOtpCharset {
  /// Digits only.
  numeric,

  /// Letters only. Case is left alone.
  alpha,

  /// Letters and digits.
  alphanumeric,

  /// Anything the keyboard produces.
  any,
}

/// How many slots a code may have. Two is the shortest thing worth splitting.
const int _minLength = 2;

/// And twelve is where the row stops fitting a phone.
const int _maxLength = 12;

/// A slot's box.
///
/// Its own ladder rather than [controlHeight], for the reason a tick box has
/// one: a slot is not a control in a row of controls, it is a character
/// standing on its own, and an `md` slot the height of an `md` button would be
/// too small to read a code out of across a desk. Every step is taller than it
/// is wide, which is what makes a row of them read as places for one character
/// each rather than as a row of tiny fields.
const Map<PlassSize, Size> _slotSize = <PlassSize, Size>{
  PlassSize.xs: Size(24, 28),
  PlassSize.sm: Size(28, 32),
  PlassSize.md: Size(32, 40),
  PlassSize.lg: Size(40, 48),
  PlassSize.xl: Size(48, 56),
};

/// And its own radius, for the reason a tick box has one.
///
/// [PlassTokens.radii] is a share of a *control's height*, which is a cut
/// corner on something wide and a lozenge on something nearly square: `md` is
/// 12, and a 12 corner on a 32-wide box is most of the way to a pill. These are
/// ~22% of the slot's width instead — the same amount of cut on this shape.
const Map<PlassSize, double> _slotRadius = <PlassSize, double>{
  PlassSize.xs: 5,
  PlassSize.sm: 6,
  PlassSize.md: 7,
  PlassSize.lg: 9,
  PlassSize.xl: 11,
};

/// And its own type scale, two steps up the control ladder. A verification code
/// is read out loud off a phone and typed with the other hand; it is the one
/// piece of text in a form that should be bigger than the label above it.
const Map<PlassSize, double> _slotText = <PlassSize, double>{
  PlassSize.xs: 13,
  PlassSize.sm: 15,
  PlassSize.md: 17,
  PlassSize.lg: 20,
  PlassSize.xl: 24,
};

/// Between the slots, and the only thing density touches here — spacing, never
/// the box and never the type scale, exactly as everywhere else in the library.
const Map<PlassDensity, Map<PlassSize, double>> _slotGap = <PlassDensity, Map<PlassSize, double>>{
  PlassDensity.standard: <PlassSize, double>{
    PlassSize.xs: 4,
    PlassSize.sm: 4,
    PlassSize.md: 6,
    PlassSize.lg: 8,
    PlassSize.xl: 10,
  },
  PlassDensity.compact: <PlassSize, double>{
    PlassSize.xs: 2,
    PlassSize.sm: 2,
    PlassSize.md: 4,
    PlassSize.lg: 4,
    PlassSize.xl: 6,
  },
};

/// A row of one-character slots: a PIN, a texted verification code, an invite
/// key.
///
/// ```dart
/// PlOtpField(
///   label: const Text('Verification code'),
///   groupSize: 3,
///   onCompleted: verify,
/// )
/// ```
///
/// **One editor behind the whole row**, drawn as slots. The React build is one
/// `<input>` per slot, because that is what a browser's paste and autofill
/// expect; Flutter's text input is a single connection to the platform, and
/// splitting it into six would be six keyboards fighting over one code. So the
/// value lives in a [TextEditingController], the boxes are painted from it, and
/// pressing anywhere in the row puts the caret at the first empty slot. Once
/// every slot is filled the ring stays on the last one, and a key pressed then
/// takes that slot's place, as it does in the React build.
///
/// The shell is the one [PlTextField] and [PlSelect] draw: a slot is a
/// field-shaped box, and a form holding both should not look like two form kits
/// stacked on each other.
class PlOtpField extends StatefulWidget {
  /// Creates a code field.
  const PlOtpField({
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.onRejected,
    this.hotKeys,
    this.variant = PlassVariant.glass,
    this.size,
    this.color,
    this.density,
    this.elevation = 0,
    this.length = 6,
    this.charset = PlOtpCharset.numeric,
    this.mask = false,
    this.groupSize,
    this.separator = '–',
    this.label,
    this.description,
    this.error,
    this.invalid,
    this.disabled = false,
    this.readOnly = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    super.key,
  }) : assert(
         elevation >= plassElevationMin && elevation <= plassElevationMax,
         'elevation must be between $plassElevationMin and $plassElevationMax',
       );

  /// The code being typed. Left out, the field owns a controller of its own.
  final TextEditingController? controller;

  /// Called on every change.
  ///
  /// With [PlOtpCharset.any], what an input method is still composing can run
  /// past the last slot, and the code is cut back to one character a slot as
  /// the composition ends, so until then this can report more characters than
  /// there are slots. Nothing past the last slot is drawn.
  final ValueChanged<String>? onChanged;

  /// Fires whenever a change leaves every slot filled — the moment to verify
  /// the code. A key pressed in a full row changes the last slot, so this
  /// fires again with the new code.
  ///
  /// While an input method is still composing the last character, the next key
  /// can change it, so this waits for the composition to end. On Android it
  /// fires as the character is composed, as the React build's does, because
  /// some Android keyboards leave everything they type composing.
  final ValueChanged<String>? onCompleted;

  /// Fires with the characters typed or pasted text held that [charset]
  /// rejects.
  ///
  /// A slot that silently swallows a keystroke is a slot the reader thinks is
  /// broken, which is the whole reason a refusal has somewhere to go.
  final ValueChanged<String>? onRejected;

  /// Chords this field answers to, in the vocabulary [PlHotKeys] draws.
  ///
  /// `{'Mod+Enter': save, 'Escape': cancel}` — the same string a [PlHotKeys]
  /// beside the field would print, so the cap and the binding cannot drift. A
  /// chord that matches is **consumed**: the callback runs and the key reaches
  /// neither the control's own key handling nor the route above it.
  final PlassHotKeys? hotKeys;

  /// What a slot is made of. `solid` is the **well** rather than a tinted pane,
  /// for the reason it is on a text field: a caret and a selection have to stay
  /// legible on top of it.
  final PlassVariant variant;

  /// The slot's box and the type inside it — the slot's own ladder rather than
  /// the control one.
  final PlassSize? size;

  /// Semantic colour role. It reaches the hairline, the ring and the caret; the
  /// glass is never dyed.
  final PlassColor? color;

  /// Changes the gap between slots and nothing else.
  final PlassDensity? density;

  /// Drop shadow depth, `0`–`3`. `0` is the default — a slot is a well.
  final PlassElevation elevation;

  /// How many characters the code has. Clamped to 2–12: one box is a text
  /// field, and past twelve the row stops fitting a phone.
  final int length;

  /// What may be typed. Anything rejected is dropped rather than shown, and
  /// [onRejected] reports it.
  final PlOtpCharset charset;

  /// Hides the characters, the way a password field does.
  final bool mask;

  /// Splits the row every [groupSize] slots with a [separator]. `3` on a
  /// six-character code gives the familiar two blocks of three.
  final int? groupSize;

  /// What is drawn between two groups.
  final String separator;

  /// The name of the code, above the row.
  ///
  /// Above it and nowhere else: this is the one labelled field in the library
  /// that takes no `labelPlacement`, because a notch is a segment taken out of
  /// one continuous edge and a row of separate boxes has none. It keeps the
  /// label above the row under a [PlassTheme] that notches every other field.
  final Widget? label;

  /// Helper text below the row.
  final Widget? description;

  /// Error message below the row. Its presence also turns the field invalid.
  final Widget? error;

  /// Forces the invalid state without a message — for when a form library owns
  /// the validity. Defaults to whether [error] was given.
  final bool? invalid;

  /// Unavailable. Every slot stops answering.
  final bool disabled;

  /// Readable and copyable, but not typeable.
  final bool readOnly;

  /// The name a screen reader announces for the row.
  ///
  /// Given beside a visible [label], it is the name in the label's place, and
  /// the label's words are not read after it.
  final String? semanticLabel;

  /// Drive focus from outside. Left out, the row owns a node of its own.
  final FocusNode? focusNode;

  /// Puts the caret in the row as it is inserted into the tree.
  final bool autofocus;

  @override
  State<PlOtpField> createState() => _PlOtpFieldState();
}

class _PlOtpFieldState extends State<PlOtpField> {
  PlassSize get _size => widget.size ?? PlassTheme.sizeOf(context) ?? PlassSize.md;
  PlassColor get _color => widget.color ?? PlassTheme.colorOf(context) ?? PlassColor.primary;
  PlassDensity get _density =>
      widget.density ?? PlassTheme.densityOf(context) ?? PlassDensity.standard;

  /// [PlOtpField.disabled], or a disabled [PlFieldset] around it.
  bool get _disabled => widget.disabled || PlassFieldsetScope.disabledOf(context);

  TextEditingController? _fallback;
  FocusNode? _ownedFocus;
  bool _focused = false;
  bool _hovered = false;
  String _last = '';

  /// Whether an input method has changed the text and is still composing it, so
  /// the code has yet to be checked for being complete.
  bool _unsettled = false;

  TextEditingController get _controller =>
      widget.controller ?? (_fallback ??= TextEditingController());

  FocusNode get _focusNode => widget.focusNode ?? (_ownedFocus ??= FocusNode());

  /// The editor, which a screen reader's focus is handed to.
  final GlobalKey<EditableTextState> _editor = GlobalKey<EditableTextState>();

  int get _slots => widget.length.clamp(_minLength, _maxLength);

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
    _controller.addListener(_onText);
    _last = _controller.text;
  }

  @override
  void didUpdateWidget(PlOtpField old) {
    super.didUpdateWidget(old);

    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onText);
      _controller.addListener(_onText);
      // The code the new one came with is not a change. Compared with the old
      // one's, it would be reported as one as soon as the caret moved.
      _last = _controller.text;
      _unsettled = false;
    }

    if (old.focusNode != widget.focusNode) {
      old.focusNode?.removeListener(_onFocus);
      _focusNode.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onText);
    widget.focusNode?.removeListener(_onFocus);
    _fallback?.dispose();
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  /// Whether the next key can still change the last character, because an input
  /// method is composing it.
  ///
  /// Never on Android, where Base UI does not wait either: some keyboards there
  /// leave everything they type composing, and a code that waited for them
  /// would not complete.
  bool get _composing {
    final TextRange composing = _controller.value.composing;

    return defaultTargetPlatform != TargetPlatform.android &&
        composing.isValid &&
        !composing.isCollapsed;
  }

  void _onText() {
    final String text = _controller.text;
    // A selection move is not a change, and reporting one would fire
    // `onCompleted` again every time the caret was put back in the row.
    final bool changed = text != _last;
    // A syllable often ends as exactly what was last composed, so the end of a
    // composition is looked at even where the text is the same.
    final bool pending = changed || _unsettled;
    final bool settled = pending && !_composing;

    _last = text;
    _unsettled = pending && !settled;
    setState(() {});

    if (changed) {
      widget.onChanged?.call(text);
    }

    // Counted in characters, as the slots and the length limit count them. An
    // emoji is two UTF-16 code units, and an accented letter can be two code
    // points in one character.
    if (settled && text.characters.length == _slots) {
      widget.onCompleted?.call(text);
    }
  }

  /// Pressing anywhere in the row puts the caret at the first empty slot, which
  /// is where the next character is going to land whatever was pressed.
  ///
  /// The press asks for the keyboard, as a text field's does, so a row that
  /// holds the focus with its keyboard put away gets it back: the editor takes
  /// no press of its own to ask for it. A read-only row takes the focus and
  /// opens no keyboard.
  void _focusAtEnd() {
    if (_disabled) {
      return;
    }

    plassTapEditor(_editor);
    _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
  }

  @override
  Widget build(BuildContext context) {
    final PlassTokens tokens = PlassTheme.of(context);
    final bool hasError = widget.error != null;
    final bool isInvalid = widget.invalid ?? hasError;
    // Invalid re-points the whole slot family at `danger`, exactly as on a text
    // field, so the edge, the ring, the caret and the message all turn over
    // together and no state needs tokens of its own.
    final PlassColorFamily family = tokens.family(isInvalid ? PlassColor.danger : _color);

    final Size box = _slotSize[_size]!;
    final double radius = _slotRadius[_size]!;
    final double type = _slotText[_size]!;
    final double meta = metaText[_size]!;
    final String text = _controller.text;
    final int caret = text.characters.length.clamp(0, _slots - 1);
    final int? every = widget.groupSize != null && widget.groupSize! > 0 ? widget.groupSize : null;

    final List<Widget> row = <Widget>[];

    for (int index = 0; index < _slots; index++) {
      if (every != null && index > 0 && index % every == 0) {
        // A plain, excluded run of text rather than a separator node: the dash
        // is punctuation inside one value, not a break between two things, and
        // a reader that announced it once per group would be reading out the
        // shape of the box instead of the code in it.
        row.add(
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                widget.separator,
                style: TextStyle(color: tokens.mutedFg, fontSize: type),
              ),
            ),
          ),
        );
      }

      row.add(
        _slot(
          index: index,
          text: text,
          caret: caret,
          box: box,
          radius: radius,
          type: type,
          tokens: tokens,
          family: family,
        ),
      );
    }

    // The editor is laid out over the row and painted at zero opacity: a text
    // input has to be in the tree and measured to hold a connection to the
    // platform, so it cannot be `Offstage`. Nothing touches it directly — the
    // gesture below owns every press — and what a reader sees is the boxes.
    final Widget editor = IgnorePointer(
      child: Opacity(
        opacity: 0,
        child: PlassEditorArrows(
          editor: _editor,
          child: EditableText(
            key: _editor,
            controller: _controller,
            focusNode: _focusNode,
            readOnly: widget.readOnly || _disabled,
            autofocus: widget.autofocus,
            keyboardType: widget.charset == PlOtpCharset.numeric
                ? TextInputType.number
                : TextInputType.text,
            // What lets a phone offer the code straight from the message.
            autofillHints: const <String>[AutofillHints.oneTimeCode],
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: <TextInputFormatter>[
              _CharsetFormatter(charset: widget.charset, onRejected: widget.onRejected),
              _LastSlotFormatter(slots: _slots),
              LengthLimitingTextInputFormatter(
                _slots,
                // `any` is the one charset that lets what a Korean, Japanese
                // or Chinese input method composes into the row. Held to the
                // slots, a reading longer than the slots left is turned away
                // while the input method goes on composing it, and on Windows
                // its next update is written over a slot already filled. The
                // other charsets drop those characters and leave nothing
                // composing, so the platform's own choice stands for the
                // digits and Latin letters they let through.
                maxLengthEnforcement: widget.charset == PlOtpCharset.any
                    ? MaxLengthEnforcement.truncateAfterCompositionEnds
                    : null,
              ),
            ],
            maxLines: 1,
            style: TextStyle(color: tokens.fg, fontSize: type),
            cursorColor: family.accent,
            backgroundCursorColor: tokens.mutedFg,
            selectionColor: family.softPress,
            showSelectionHandles: false,
            enableInteractiveSelection: false,
          ),
        ),
      ),
    );

    Widget slots = Stack(
      children: <Widget>[
        // Smaller where a row of eight is wider than a phone, so the slots stay
        // on one line in the order they are typed.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: _slotGap[_density]![_size]!,
            children: row,
          ),
        ),
        Positioned.fill(
          // A disabled field leaves the focus order, as a disabled button does,
          // so Tab passes it and no slot draws a ring. The `ExcludeFocus` is in
          // the tree either way, so turning `disabled` off keeps the editor.
          child: plassHotKeyScope(
            hotKeys: widget.hotKeys,
            child: ExcludeFocus(excluding: _disabled, child: editor),
          ),
        ),
      ],
    );

    slots = plassStateFilter(
      child: slots,
      disabled: _disabled,
      readOnly: widget.readOnly,
      lit: false,
    );

    slots = MouseRegion(
      cursor: _disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.text,
      onEnter: (PointerEnterEvent event) => setState(() => _hovered = true),
      onExit: (PointerExitEvent event) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _focusAtEnd,
        child: slots,
      ),
    );

    final Column stack = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: stackGap[_size]!,
      children: <Widget>[
        if (widget.label != null)
          // A `semanticLabel` is the name in its place, so the drawn words are
          // then not read after it.
          ExcludeSemantics(
            excluding: widget.semanticLabel != null,
            child: DefaultTextStyle.merge(
              style: TextStyle(
                color: _disabled ? tokens.mutedFg : tokens.fg,
                fontSize: meta,
                fontWeight: FontWeight.w600,
              ),
              child: widget.label!,
            ),
          ),
        slots,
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

    return Semantics(
      container: true,
      textField: true,
      readOnly: widget.readOnly,
      enabled: !_disabled,
      label: widget.semanticLabel,
      // The code itself, unmasked or not, is what a screen reader should read
      // back — the boxes are a drawing of it.
      value: text,
      // The editor is painted at zero opacity, which takes it off the semantics
      // tree, and the press over the row excludes itself. So focus and the
      // action that gives it are declared here.
      focused: _focused,
      onTap: _disabled ? null : _focusAtEnd,
      // A screen reader moving the focus onto the field, which is all a screen
      // reader on the web does to the field's `<input>`. It takes the focus as
      // a press gives it, with the caret at the first empty slot.
      onFocus: _disabled ? null : () => plassFocusEditor(_editor, focus: _focusAtEnd),
      child: IntrinsicWidth(child: stack),
    );
  }

  /// One box, and the character in it.
  Widget _slot({
    required int index,
    required String text,
    required int caret,
    required Size box,
    required double radius,
    required double type,
    required PlassTokens tokens,
    required PlassColorFamily family,
  }) {
    final List<String> characters = text.characters.toList();
    final bool filled = index < characters.length;
    // `:focus` and not `:focus-visible`, which is the one place in the library
    // that distinction is deliberately dropped: a slot is put in focus by
    // pressing it as often as by typing into it, and the ring is the only thing
    // saying which character the next keystroke lands on.
    final bool active = _focused && index == caret && !widget.readOnly && !_disabled;

    final BorderRadius corners = BorderRadius.circular(radius);

    Widget slot = PlassSurfaceBox(
      surface: fieldSurface(
        tokens,
        family,
        invalid: widget.invalid ?? widget.error != null,
        variant: widget.variant,
        elevation: widget.elevation,
        hovered: _hovered,
        focused: active,
        readOnly: widget.readOnly,
        disabled: _disabled,
      ),
      borderRadius: corners,
      child: Center(
        child: Text(
          filled ? (widget.mask ? '•' : characters[index]) : '',
          style: TextStyle(
            color: tokens.fg,
            fontSize: type,
            fontWeight: FontWeight.w500,
            height: 1,
            leadingDistribution: TextLeadingDistribution.even,
          ),
        ),
      ),
    );

    slot = CustomPaint(
      foregroundPainter: active
          ? PlassFocusRingPainter(color: family.ring, borderRadius: corners)
          : null,
      child: slot,
    );

    return SizedBox(
      width: box.width,
      height: box.height,
      child: ExcludeSemantics(child: slot),
    );
  }
}

/// Puts what is typed at the end of a full row in the last slot, as the React
/// build's last slot takes a key while every slot is filled.
///
/// The ring stays on the last slot once the row is full, so that is where the
/// reader expects the next character to land, and the length limit after this
/// would turn it away. Only an edit that adds to the end of a full row with the
/// caret after it is touched: a key, a paste, or a composition an input method
/// starts there. A composition that takes in text already in the row, as a
/// reading does while it grows, is left to the limit.
class _LastSlotFormatter extends TextInputFormatter {
  const _LastSlotFormatter({required this.slots});

  final int slots;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue before, TextEditingValue after) {
    final String code = before.text;
    final TextSelection caret = before.selection;
    final TextRange composition = after.composing;
    final bool composes = composition.isValid && !composition.isCollapsed;
    final bool added = after.text.length > code.length && after.text.startsWith(code);

    if (code.characters.length != slots ||
        !caret.isCollapsed ||
        caret.extentOffset != code.length ||
        !added ||
        after.selection.start < code.length ||
        (composes && composition.start < code.length)) {
      return after;
    }

    // The last slot's character in UTF-16 code units, which the offsets count.
    final int last = code.characters.last.length;
    final String text = code.substring(0, code.length - last) + after.text.substring(code.length);

    if (composes) {
      // The selection and the composition move back with the text. The
      // framework then tells the platform where the composition is, so the
      // input method's next update is written into the last slot.
      return TextEditingValue(
        text: text,
        selection: TextSelection(
          baseOffset: after.selection.baseOffset - last,
          extentOffset: after.selection.extentOffset - last,
          affinity: after.selection.affinity,
        ),
        composing: TextRange(start: composition.start - last, end: composition.end - last),
      );
    }

    // A paste is cut here: the limit gives back the old code for any edit that
    // leaves a full row too long, so the whole paste would be lost.
    final String kept = text.characters.take(slots).toString();

    return TextEditingValue(
      text: kept,
      selection: TextSelection.collapsed(offset: kept.length),
    );
  }
}

/// Drops what the charset refuses, and says which characters those were.
///
/// A `FilteringTextInputFormatter` would do the dropping and nothing else, and
/// a refusal that disappears silently is the single worst thing a code field
/// does: the reader presses a key, sees nothing, and concludes the field is
/// broken.
class _CharsetFormatter extends TextInputFormatter {
  const _CharsetFormatter({required this.charset, this.onRejected});

  final PlOtpCharset charset;
  final ValueChanged<String>? onRejected;

  static final RegExp _numeric = RegExp(r'[0-9]');
  static final RegExp _alpha = RegExp(r'[A-Za-z]');
  static final RegExp _alphanumeric = RegExp(r'[A-Za-z0-9]');

  RegExp? get _allowed {
    switch (charset) {
      case PlOtpCharset.numeric:
        return _numeric;
      case PlOtpCharset.alpha:
        return _alpha;
      case PlOtpCharset.alphanumeric:
        return _alphanumeric;
      case PlOtpCharset.any:
        return null;
    }
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue before, TextEditingValue after) {
    final RegExp? allowed = _allowed;

    if (allowed == null) {
      return after;
    }

    final StringBuffer kept = StringBuffer();
    final StringBuffer dropped = StringBuffer();

    for (final String character in after.text.characters) {
      if (allowed.hasMatch(character)) {
        kept.write(character);
      } else {
        dropped.write(character);
      }
    }

    if (dropped.isEmpty) {
      return after;
    }

    onRejected?.call(dropped.toString());

    final String text = kept.toString();

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
