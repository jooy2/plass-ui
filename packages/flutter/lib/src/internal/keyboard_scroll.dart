/// Scrolling a view from the keyboard.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/internal/arrows.dart';
import 'package:plass_ui/src/internal/focus_ring.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/theme/theme.dart';
import 'package:plass_ui/src/types.dart';

/// How far one arrow key press moves the view, about a line of body text.
const double _line = 40;

/// The body of a modal or a drawer: a view that scrolls down, and that the
/// keyboard can scroll.
class PlassScrollBody extends StatefulWidget {
  /// Wraps [child], what the sheet holds.
  const PlassScrollBody({required this.child, this.color, super.key});

  /// What the sheet holds.
  final Widget child;

  /// The family the focus ring is drawn from.
  final PlassColor? color;

  @override
  State<PlassScrollBody> createState() => _PlassScrollBodyState();
}

class _PlassScrollBodyState extends State<PlassScrollBody> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlassKeyboardScroll(
      vertical: _scroll,
      borderRadius: BorderRadius.circular(PlassTheme.of(context).radii[PlassSize.xs]!),
      color: widget.color,
      child: SingleChildScrollView(controller: _scroll, child: widget.child),
    );
  }
}

/// Makes a scroll view a tab stop while it has somewhere to scroll, and moves it
/// with the keys a browser moves a scrollable box with.
///
/// A box of text with nothing focusable in it, terms of service or a shelf with
/// no buttons, is otherwise out of reach of anyone without a pointer. The arrow
/// keys move it a line, Page Up and Page Down a screen, and Home and End to its
/// ends. The left and right arrows follow the writing direction.
///
/// The stop exists only while the content overflows, so a box that fits adds
/// nothing to the tab order. The ring is drawn around the box while the box
/// itself holds a focus that arrived from the keyboard, and never for a stop
/// inside it, which draws its own.
class PlassKeyboardScroll extends StatefulWidget {
  /// Wraps [child], the scroll views that [vertical] and [horizontal] drive.
  const PlassKeyboardScroll({
    required this.borderRadius,
    required this.child,
    this.vertical,
    this.horizontal,
    this.ringOffset = focusRingOffset,
    this.color,
    super.key,
  });

  /// The controller of the view that scrolls down, if there is one.
  final ScrollController? vertical;

  /// The controller of the view that scrolls along the row, if there is one.
  final ScrollController? horizontal;

  /// The corners the focus ring follows.
  final BorderRadius borderRadius;

  /// How far outside the box the focus ring sits.
  ///
  /// Negative draws it inside, for a box that lives inside something that
  /// clips, as a table's grid does inside its sheet: a ring drawn outside it
  /// would be cut off along with the overflow.
  final double ringOffset;

  /// The family the ring is drawn from, when the widget around the box has one
  /// of its own rather than the theme's.
  final PlassColor? color;

  /// The scroll views.
  final Widget child;

  @override
  State<PlassKeyboardScroll> createState() => _PlassKeyboardScrollState();
}

class _PlassKeyboardScrollState extends State<PlassKeyboardScroll> {
  final FocusNode _node = FocusNode(debugLabel: 'PlassKeyboardScroll');

  bool _scrollable = false;
  bool _focusVisible = false;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
    WidgetsBinding.instance.addPostFrameCallback((Duration _) => _check());
  }

  @override
  void dispose() {
    _node
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  /// Rings the box while it holds the focus itself, as `:focus-visible` on the
  /// React box does.
  ///
  /// Read off the node rather than off `Focus.onFocusChange`, whose `hasFocus`
  /// counts a focused descendant as well: a sort heading inside a table would
  /// ring the whole box as well as itself, and the ring would stay when the
  /// focus moved from the box to a stop inside it. The node tells its
  /// listeners when it gains or loses the primary focus, either way.
  void _onFocus() {
    final bool visible =
        _node.hasPrimaryFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    if (visible != _focusVisible) {
      setState(() => _focusVisible = visible);
    }
  }

  static bool _overflows(ScrollController? controller) {
    return controller != null &&
        controller.hasClients &&
        controller.position.hasContentDimensions &&
        controller.position.maxScrollExtent > controller.position.minScrollExtent;
  }

  /// Whether either view has anywhere to go, read after layout.
  void _check() {
    if (!mounted) {
      return;
    }

    final scrollable = _overflows(widget.vertical) || _overflows(widget.horizontal);

    if (scrollable != _scrollable) {
      setState(() => _scrollable = scrollable);
    }
  }

  /// Whether what holds the focus is text being edited.
  static bool _inEditor() {
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;

    return focused != null &&
        (focused.widget is EditableText ||
            focused.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  bool get _reduceMotion => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Moves [controller] to [offset], held inside its extent.
  ///
  /// An [arrow] that finds the view already at that end moved nothing, and goes
  /// on to the focus system under directional navigation.
  KeyEventResult _to(
    ScrollController? controller,
    double Function(ScrollPosition) offset, {
    bool arrow = false,
  }) {
    if (!_overflows(controller)) {
      return KeyEventResult.ignored;
    }

    final position = controller!.position;
    final target = offset(position).clamp(position.minScrollExtent, position.maxScrollExtent);
    final moved = target != position.pixels;

    if (_reduceMotion) {
      controller.jumpTo(target);
    } else {
      final tokens = PlassTheme.of(context);

      controller.animateTo(target, duration: tokens.motionDuration, curve: tokens.motionEase);
    }

    return arrow ? plassArrowResult(context, moved: moved) : KeyEventResult.handled;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    // A field inside the box reads these keys as the caret's: the arrows walk
    // the text, and Home and End go to the ends of a line. The key gets here
    // first, on its way up to the shortcuts that move the caret, so it has to be
    // let past.
    if (_inEditor()) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    // Under directional navigation an arrow moves the focus from one control
    // to the next, and the focus system brings the control it reaches into
    // view. So the box scrolls with the arrows only while it holds the focus
    // itself, and one that comes up from a control inside it goes on, rather
    // than scrolling the box to its end before the focus can leave that
    // control. A browser scrolls the box with them, as the traditional mode
    // still does.
    if (plassIsArrow(key) && !node.hasPrimaryFocus && plassArrowsMoveFocus(context)) {
      return KeyEventResult.ignored;
    }

    // Page Up, Page Down, Home and End move the view that scrolls down, or the
    // only one there is.
    final primary = widget.vertical ?? widget.horizontal;
    // Under RTL a row scrolls from the right, so the left arrow is further on.
    final along = Directionality.of(context) == TextDirection.rtl ? -_line : _line;

    if (key == LogicalKeyboardKey.arrowDown) {
      return _to(
        widget.vertical,
        (ScrollPosition position) => position.pixels + _line,
        arrow: true,
      );
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      return _to(
        widget.vertical,
        (ScrollPosition position) => position.pixels - _line,
        arrow: true,
      );
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      return _to(
        widget.horizontal,
        (ScrollPosition position) => position.pixels + along,
        arrow: true,
      );
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      return _to(
        widget.horizontal,
        (ScrollPosition position) => position.pixels - along,
        arrow: true,
      );
    }

    if (key == LogicalKeyboardKey.pageDown) {
      return _to(
        primary,
        (ScrollPosition position) => position.pixels + position.viewportDimension,
      );
    }

    if (key == LogicalKeyboardKey.pageUp) {
      return _to(
        primary,
        (ScrollPosition position) => position.pixels - position.viewportDimension,
      );
    }

    if (key == LogicalKeyboardKey.home) {
      return _to(primary, (ScrollPosition position) => position.minScrollExtent);
    }

    if (key == LogicalKeyboardKey.end) {
      return _to(primary, (ScrollPosition position) => position.maxScrollExtent);
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlassTheme.of(context);
    final family = tokens.family(widget.color ?? PlassTheme.colorOf(context) ?? PlassColor.primary);

    return CustomPaint(
      foregroundPainter: _focusVisible
          ? PlassFocusRingPainter(
              color: family.ring,
              borderRadius: widget.borderRadius,
              offset: widget.ringOffset,
            )
          : null,
      child: Focus(
        focusNode: _node,
        canRequestFocus: _scrollable,
        skipTraversal: !_scrollable,
        onKeyEvent: _onKey,
        // Content that grows or shrinks changes whether there is anything to
        // scroll, and the answer can only be read once it is laid out.
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (ScrollMetricsNotification notification) {
            WidgetsBinding.instance.addPostFrameCallback((Duration _) => _check());

            return false;
          },
          child: widget.child,
        ),
      ),
    );
  }
}
