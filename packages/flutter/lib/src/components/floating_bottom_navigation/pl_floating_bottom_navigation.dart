/// A row of round destinations floating clear of the bottom edge.
library;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/internal/focus_ring.dart';
import 'package:plass_ui/src/internal/ink.dart';
import 'package:plass_ui/src/internal/interaction.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/surface.dart';
import 'package:plass_ui/src/theme/theme.dart';
import 'package:plass_ui/src/theme/tokens.dart';
import 'package:plass_ui/src/types.dart';

/// One destination, as a disc.
///
/// A **description rather than a widget**, for the reason a
/// [PlBottomNavigationItem] is: the bar has to know which destination is
/// current and how many there are — and, since the key that marks the current
/// one travels between them, where each of them is.
@immutable
class PlFloatingBottomNavigationItem<T> {
  /// Creates a destination.
  const PlFloatingBottomNavigationItem({
    required this.value,
    required this.label,
    this.icon,
    this.disabled = false,
  });

  /// Identifies the destination. What `onChanged` reports.
  final T value;

  /// The destination's name.
  ///
  /// Required, and **never drawn**. A disc with a glyph in it has no accessible
  /// name at all, and a row of glyphs with no names is exactly the defect
  /// [PlIconButton]'s `label` exists to make impossible — it would be just as
  /// easy to ship here.
  final String label;

  /// The glyph. It is the whole of what a reader sees.
  final Widget? icon;

  /// Unavailable, but still part of the set.
  final bool disabled;
}

/// How far off the floor the capsule sits, on the size ladder.
const Map<PlassSize, double> _floatGap = <PlassSize, double>{
  PlassSize.xs: 8,
  PlassSize.sm: 12,
  PlassSize.md: 16,
  PlassSize.lg: 20,
  PlassSize.xl: 24,
};

/// The air inside the capsule, around the discs.
const Map<PlassDensity, Map<PlassSize, double>> _capsulePadding =
    <PlassDensity, Map<PlassSize, double>>{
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

/// Between two discs.
const Map<PlassDensity, Map<PlassSize, double>> _discGap = <PlassDensity, Map<PlassSize, double>>{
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

/// A row of round destinations floating clear of the bottom edge of the screen.
///
/// ```dart
/// PlFloatingBottomNavigation<String>(
///   value: where,
///   onChanged: (String next) => setState(() => where = next),
///   items: const <PlFloatingBottomNavigationItem<String>>[
///     PlFloatingBottomNavigationItem<String>(value: 'home', label: 'Home', icon: HomeGlyph()),
///     PlFloatingBottomNavigationItem<String>(value: 'search', label: 'Search', icon: SearchGlyph()),
///   ],
/// )
/// ```
///
/// The other half of [PlBottomNavigation], and a different widget rather than a
/// flag on one. That bar is **attached** to the edge of the screen: full width,
/// a hairline against the content it is over, its sheet running under the home
/// indicator, and flat, because a thing lying against an edge does not cast a
/// shadow onto it. This one is **not part of the screen at all**. Everything
/// that follows comes from that single difference — the capsule, the gap under
/// it, the shadow it defaults to, and the pill corners it is allowed.
///
/// The current destination is a key of **tinted glass** riding in the clear
/// sheet, which is the design language's own sentence with nothing added.
///
/// The key is **one widget that travels**: its rectangle is measured off
/// whichever disc is current and animated between them, the way a
/// [PlSegmentedButton]'s tile is. It is not a surface that fades up on one disc
/// while it fades out of another — two discs cross-fading is two objects, and a
/// bar with a key in it has one, so what a reader follows is where the key went
/// rather than which two things changed colour. Nothing is transformed either:
/// the key is an empty box, and no glyph in the row is resampled while it
/// moves.
class PlFloatingBottomNavigation<T> extends StatefulWidget {
  /// Creates a floating bar.
  const PlFloatingBottomNavigation({
    required this.items,
    required this.value,
    this.onChanged,
    this.variant = PlassVariant.glass,
    this.size,
    this.color,
    this.density,
    this.elevation = 2,
    this.safeArea = true,
    this.disabled = false,
    this.label,
    super.key,
  }) : assert(
         elevation >= plassElevationMin && elevation <= plassElevationMax,
         'elevation must be between $plassElevationMin and $plassElevationMax',
       );

  /// The destinations.
  final List<PlFloatingBottomNavigationItem<T>> items;

  /// The destination the reader is on, or `null` for none of them.
  final T? value;

  /// Called with the destination that was chosen. Leaving it out freezes the
  /// bar where it is.
  final ValueChanged<T>? onChanged;

  /// What the capsule is made of.
  ///
  /// `glass` is the default and the whole point: a clear sheet over a blurred
  /// backdrop with a hairline around it. `solid` is the same sheet at its most
  /// opaque, for a bar that sits over photography. `ghost` has no capsule at
  /// all — the discs float on their own.
  ///
  /// It says nothing about the key. A key of tinted glass riding in a clear
  /// sheet is the design language's own sentence, and a `ghost` bar is a row of
  /// discs with no sheet behind them — the one that is current is still the one
  /// that is current.
  final PlassVariant variant;

  /// The disc's diameter and the gap under the bar, on the control ladder — so
  /// a floating bar at `md` is a row of 40px discs.
  final PlassSize? size;

  /// Semantic colour role, carried by the key.
  final PlassColor? color;

  /// Changes the air inside the capsule and the gap between discs.
  final PlassDensity? density;

  /// Drop shadow depth, `0`–`3`. `2`, against the `0` almost everything else
  /// takes.
  ///
  /// Not an inconsistency: every other sheet in the library rests on the screen
  /// and earns its separation from the glass edge, so a shadow is opt-in. This
  /// one hovers over whatever is underneath it, and a capsule lying flat on the
  /// content it is floating over reads as a mistake.
  final PlassElevation elevation;

  /// Adds the window's own bottom inset to the gap under the bar, so it clears
  /// the home indicator.
  final bool safeArea;

  /// Every destination stops answering.
  final bool disabled;

  /// The name the bar is announced by — "Main", "Sections".
  ///
  /// It is also what makes the bar a navigation landmark. Flutter turns down one
  /// with no name as soon as the screen has another, which a breadcrumb is
  /// enough for, so a bar with no name stays a plain group.
  final String? label;

  @override
  State<PlFloatingBottomNavigation<T>> createState() => _PlFloatingBottomNavigationState<T>();
}

class _PlFloatingBottomNavigationState<T> extends State<PlFloatingBottomNavigation<T>> {
  PlassSize get _size => widget.size ?? PlassTheme.sizeOf(context) ?? PlassSize.md;
  PlassColor get _color => widget.color ?? PlassTheme.colorOf(context) ?? PlassColor.primary;
  PlassDensity get _density =>
      widget.density ?? PlassTheme.densityOf(context) ?? PlassDensity.standard;

  /// One key per disc, so the travelling key can be measured off the current
  /// one.
  ///
  /// Measured rather than worked out from the size ladder. Every disc is the
  /// same square and the arithmetic would be right today — and wrong the first
  /// time a row is laid out somewhere that changes it. What is actually on the
  /// screen cannot drift from itself.
  final List<GlobalKey> _keys = <GlobalKey>[];
  final GlobalKey _row = GlobalKey();

  /// Where the key is, in the row's own coordinates.
  Rect? _rect;

  /// Whether the row has been measured once.
  bool _measured = false;

  /// Whether the current disc takes the ink on the key at once in this frame
  /// rather than easing to it.
  ///
  /// True for the one frame that places the key the bar is built with: that
  /// key arrives with its fill whole, so a glyph easing to the ink on it would
  /// stand grey on the gradient for the length of the change.
  bool _inkAtOnce = false;

  int get _chosen => widget.value == null
      ? -1
      : widget.items.indexWhere(
          (PlFloatingBottomNavigationItem<T> item) => item.value == widget.value,
        );

  @override
  void initState() {
    super.initState();
    _syncKeys();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) => _measure());
  }

  @override
  void didUpdateWidget(PlFloatingBottomNavigation<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) => _measure());
  }

  void _syncKeys() {
    while (_keys.length < widget.items.length) {
      _keys.add(GlobalKey());
    }

    if (_keys.length > widget.items.length) {
      _keys.removeRange(widget.items.length, _keys.length);
    }
  }

  /// Reads the current disc's box, in the row's own coordinates.
  void _measure() {
    if (!mounted) {
      return;
    }

    final chosen = _chosen;
    final row = _row.currentContext?.findRenderObject() as RenderBox?;
    final disc = chosen >= 0
        ? _keys[chosen].currentContext?.findRenderObject() as RenderBox?
        : null;

    final next = disc != null && row != null && disc.hasSize && row.hasSize
        ? (disc.localToGlobal(Offset.zero, ancestor: row) & disc.size)
        : null;
    final bool first = !_measured;

    _measured = true;

    if (next != _rect) {
      final bool arrivesLit = _rect == null && next != null && first;

      setState(() {
        _inkAtOnce = arrivesLit;
        _rect = next;
      });

      if (arrivesLit) {
        // Runs after the frame this `setState` asks for, so only that frame's
        // build reads it.
        WidgetsBinding.instance.addPostFrameCallback((Duration _) => _inkAtOnce = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlassTheme.of(context);
    final family = tokens.family(_color);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final disc = controlHeight[_size]!;
    final air = _capsulePadding[_density]![_size]!;
    final inset = widget.safeArea ? MediaQuery.paddingOf(context).bottom : 0.0;
    final chosen = _chosen;

    // A pill, and one of the very few the library allows. It is allowed for the
    // reason a segmented button's groove is: the house fillet is about a sheet
    // with its corners cut, and a sheet that is not lying on anything has no
    // corners to cut.
    final capsule = BorderRadius.circular(disc / 2 + air);

    Widget row = Row(
      key: _row,
      mainAxisSize: MainAxisSize.min,
      spacing: _discGap[_density]![_size]!,
      children: <Widget>[
        for (var index = 0; index < widget.items.length; index += 1)
          _disc(widget.items[index], tokens, family, disc, index),
      ],
    );

    // The key rides *behind* the glyphs, which is why this is a stack rather
    // than a surface on the current disc: a surface would fade up on one disc
    // as it faded out of another, and this one travels.
    row = Stack(
      children: <Widget>[
        if (_rect != null)
          AnimatedPositioned(
            duration: reduceMotion ? Duration.zero : tokens.motionDuration,
            curve: tokens.motionEase,
            left: _rect!.left,
            top: _rect!.top,
            width: _rect!.width,
            height: _rect!.height,
            child: _Key(
              family: family,
              tokens: tokens,
              // The light goes out on the key the same way it goes out on the
              // disc over it, or an unavailable destination is a dimmed glyph
              // on a fully lit gradient. A bar with no `onChanged` is frozen
              // rather than unavailable, so its key stays lit.
              quiet: chosen >= 0 && widget.items[chosen].disabled,
            ),
          ),
        // The key is painted before every disc, so one group round them hands
        // the current one a read with the key in it — on a `ghost` bar as well,
        // which has no capsule to open a group of its own.
        PlassContentsGroup(paints: _rect != null, child: row),
      ],
    );

    row = Padding(padding: EdgeInsets.all(air), child: row);

    Widget bar = widget.variant == PlassVariant.ghost
        ? row
        : PlassSurfaceBox(
            surface: sheetSurface(tokens, variant: widget.variant, elevation: widget.elevation),
            borderRadius: capsule,
            duration: tokens.motionDurationSlow,
            child: row,
          );

    // In the tree whether the bar is disabled or not, with only its opacity
    // changing, for the reason `plassStateFilter` gives: wrapped round the bar
    // only while it is disabled, it would build the capsule and the key again
    // from scratch, and a key on its way to a destination would jump there.
    // Painted straight onto the canvas while the bar is available, rather than
    // through an `Opacity` at 1, which is a layer all the same.
    bar = PlassFiltered(
      colorFilter: null,
      opacity: widget.disabled ? disabledOpacity : 1,
      child: bar,
    );

    bar = Semantics(
      container: true,
      explicitChildNodes: true,
      role: (widget.label ?? '').isEmpty ? null : SemanticsRole.navigation,
      label: widget.label,
      child: bar,
    );

    // Centred, as tall as the capsule, and held off the floor. There is no
    // strip across the screen to build here — the React build needs one because
    // a fixed element has to span something, and a Flutter app puts this
    // wherever it wants it.
    return Padding(
      padding: EdgeInsets.only(bottom: _floatGap[_size]! + inset),
      child: Align(alignment: Alignment.bottomCenter, heightFactor: 1, child: bar),
    );
  }

  Widget _disc(
    PlFloatingBottomNavigationItem<T> item,
    PlassTokens tokens,
    PlassColorFamily family,
    double disc,
    int index,
  ) {
    final unavailable = widget.disabled || item.disabled;
    // With no `onChanged` the bar is frozen rather than unavailable: nothing in
    // it answers a press, and the destination the app says is current is still
    // drawn as current, as `PlBottomNavigation` already does.
    final interactive = !unavailable && widget.onChanged != null;
    final selected = widget.value != null && widget.value == item.value;
    // What the disc is drawn as, where `selected` is what it reports. The key
    // is placed by a measurement after the frame that builds the bar, or the
    // frame that makes the first choice of an empty one, so the current disc
    // stands on the bare bar for that frame. It keeps the ink of a disc
    // standing there until the key arrives, rather than writing the white that
    // belongs on the key's fill on the pale capsule.
    final onKey = selected && !unavailable && _rect != null;
    final round = BorderRadius.circular(disc / 2);

    return PlassInteractive(
      key: _keys[index],
      enabled: interactive,
      interactive: interactive,
      cursor: interactive ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
      onTap: () => widget.onChanged?.call(item.value),
      builder: (BuildContext context, PlassInteraction state) {
        // No surface of its own on the current disc. What is under its glyph is
        // the key, which belongs to the bar; a disc that drew a fill of its own
        // would be a second key appearing wherever the first had just left.
        final PlassSurface surface = onKey
            ? PlassSurface(ink: family.onSolid)
            : PlassSurface(
                fill: unavailable
                    ? null
                    : state.hovered
                    ? tokens.glassHover
                    : null,
                ink: unavailable ? tokens.mutedFg : (state.hovered ? tokens.fg : tokens.mutedFg),
              );

        Widget content = SizedBox(
          width: disc,
          height: disc,
          child: PlassSurfaceBox(
            surface: surface,
            borderRadius: round,
            // The glyph eases to a new ink as the key arrives under it or
            // leaves, as the React disc's `color` does, except in the frame the
            // key the bar is built with arrives, when it takes it at once.
            child: PlassInk(
              color: surface.ink,
              duration: _inkAtOnce ? Duration.zero : null,
              child: Center(
                child: item.icon == null
                    ? const SizedBox.shrink()
                    : IconTheme.merge(
                        data: IconThemeData(size: iconSize[_size]!),
                        child: item.icon!,
                      ),
              ),
            ),
          ),
        );

        // `lit` is off on every disc, the current one included: the light a
        // filled surface answers the pointer with belongs to the surface, and
        // the only filled surface in the row is the key.
        content = plassStateFilter(child: content, disabled: unavailable, lit: false);

        content = CustomPaint(
          // Offset rather than flush, which is the exception the rest of the
          // library does not make: a flush ring on a circle is the circle's
          // own edge thickening, and that reads as a border rather than as
          // focus.
          foregroundPainter: state.focusVisible
              ? PlassFocusRingPainter(color: family.ring, borderRadius: round, offset: 2)
              : null,
          child: content,
        );

        // Said on the item's own node, which is in here, and nothing while it
        // is unavailable, which is when it takes no focus.
        final focus = plassFocusSemanticsOf(context);

        return Semantics(
          button: true,
          enabled: interactive,
          selected: selected,
          // Never drawn, always read.
          label: item.label,
          focused: focus.focused,
          onFocus: focus.onFocus,
          expanded: focus.expanded,
          onTap: interactive ? () => widget.onChanged?.call(item.value) : null,
          child: ExcludeSemantics(child: content),
        );
      },
    );
  }
}

/// The key that slides.
///
/// Always the family's own gradient with that family's tinted shadow under it,
/// whatever the capsule is made of.
///
/// It carries no hover and no press light, which is the one thing it gave up by
/// moving off the disc — and giving it up is right rather than a compromise: a
/// [PlSegmentedButton]'s tile is the same object solving the same problem and
/// has none either, and the current destination is the one a reader is already
/// on.
class _Key extends StatelessWidget {
  const _Key({required this.family, required this.tokens, required this.quiet});

  final PlassColorFamily family;
  final PlassTokens tokens;

  /// Whether the destination under it is unavailable.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    // In the filter whether it is quiet or not, with only the filter's settings
    // changing, for the reason `plassStateFilter` gives.
    return plassStateFilter(
      disabled: quiet,
      lit: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: family.fill,
          boxShadow: <BoxShadow>[...tokens.elevation(1), tokens.lift(family)],
        ),
      ),
    );
  }
}
