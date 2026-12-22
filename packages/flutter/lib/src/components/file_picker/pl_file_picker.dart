/// A box files are chosen into.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:plass_ui/src/internal/chart.dart';
import 'package:plass_ui/src/internal/dismiss.dart';
import 'package:plass_ui/src/internal/fieldset.dart';
import 'package:plass_ui/src/internal/focus_ring.dart';
import 'package:plass_ui/src/internal/icons.dart';
import 'package:plass_ui/src/internal/inset_shadow.dart';
import 'package:plass_ui/src/internal/interaction.dart';
import 'package:plass_ui/src/internal/notch.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/surface.dart';
import 'package:plass_ui/src/internal/target.dart';
import 'package:plass_ui/src/theme/theme.dart';
import 'package:plass_ui/src/theme/tokens.dart';
import 'package:plass_ui/src/types.dart';

/// The box's inner padding.
///
/// Its own ladder rather than the sheet's, because a dropzone is sized by the
/// gesture it has to catch rather than by what is written in it: a target the
/// height of one line of text is a target you miss.
const Map<PlassDensity, Map<PlassSize, double>> _zonePadding =
    <PlassDensity, Map<PlassSize, double>>{
      PlassDensity.standard: <PlassSize, double>{
        PlassSize.xs: 16,
        PlassSize.sm: 20,
        PlassSize.md: 24,
        PlassSize.lg: 32,
        PlassSize.xl: 40,
      },
      PlassDensity.compact: <PlassSize, double>{
        PlassSize.xs: 8,
        PlassSize.sm: 12,
        PlassSize.md: 16,
        PlassSize.lg: 20,
        PlassSize.xl: 24,
      },
    };

/// How thick the dashed edge is.
const double _edgeWidth = 2;

/// How large the glyph above the title is drawn, against the title.
const double _glyphScale = 1.8;

/// A row in the list.
const double _rowPaddingX = 8;

/// And its height, as padding.
const double _rowPaddingY = 6;

/// How large a row's × is drawn against the line it sits on.
const double _removeScale = 1.3;

/// How far the halo spreads outside the box while a file is over it.
///
/// It is what makes the state readable from the corner of the eye, while
/// somebody is looking at the file under their cursor rather than at the box.
/// A slider's thumb marks being dragged the same way, and for the same reason
/// the box itself neither grows nor lifts: moving the target while the reader
/// is aiming at it is worse than not marking the state at all.
const double _dropHalo = 4;

/// Why a file was turned away. One reason per file, in the order they are
/// checked.
enum PlFileRejectionReason {
  /// It is not one of the kinds [PlFilePicker.accept] names.
  type,

  /// It is larger than [PlFilePicker.maxSize].
  size,

  /// There is no room left under [PlFilePicker.maxFiles].
  count,
}

/// One file that was turned away, and why.
@immutable
class PlFileRejection {
  /// Creates a rejection.
  const PlFileRejection({required this.file, required this.reason});

  /// The file.
  final PlFile file;

  /// Why it was not kept.
  final PlFileRejectionReason reason;
}

/// One pick, as [PlFilePicker.onAdded] hands it over: what it kept and what it
/// turned away, together.
@immutable
class PlFileBatch {
  /// Creates a batch.
  const PlFileBatch({required this.kept, required this.rejected});

  /// What the pick added to the list, in the order it arrived.
  final List<PlFile> kept;

  /// What it turned away, and why.
  final List<PlFileRejection> rejected;
}

/// A file, as the picker needs to know it.
///
/// Deliberately **not** a `dart:io` `File` and not an abstraction over one: this
/// package has no dependencies and no business opening anything. What the picker
/// draws is a name and a size, and what its rules read is a name, a size and a
/// kind — so that is what it asks for. [source] is whatever the app's own picker
/// handed over, carried through untouched so the caller gets its own object back
/// on the other side.
@immutable
class PlFile {
  /// Creates a file.
  const PlFile({required this.name, required this.size, this.mimeType, this.source});

  /// What it is called, extension and all.
  final String name;

  /// How many bytes it is.
  final int size;

  /// Its kind — `image/png`. Left out, only the extension is checked against
  /// [PlFilePicker.accept].
  final String? mimeType;

  /// Whatever the app's own picker handed over. The picker never looks at it.
  final Object? source;

  /// `1.4 MB`, in the units a person reading a file list expects.
  ///
  /// Base 1000 rather than 1024, and `MB` rather than `MiB`: it is the number
  /// every operating system's file browser shows, and a picker that disagrees
  /// with the Finder about how big the file is has picked a fight it cannot win.
  String get readableSize {
    if (size < 1000) {
      return '$size B';
    }

    const List<String> units = <String>['kB', 'MB', 'GB', 'TB'];
    var value = size / 1000;
    var unit = 0;

    // Asked of the number that will be written: 999.6 kB is written as 1000,
    // which is a megabyte.
    while (value.round() >= 1000 && unit < units.length - 1) {
      value /= 1000;
      unit += 1;
    }

    final String short = value.toStringAsFixed(1);

    return '${double.parse(short) < 10 ? short : value.round()} ${units[unit]}';
  }

  /// Whether this file matches an `accept` string.
  ///
  /// The same three forms the HTML attribute takes — `.ext`, `type/subtype`,
  /// `type/*` — because that is the grammar every picker plugin already speaks.
  bool matches(String accept) {
    final lowerName = name.toLowerCase();
    final lowerType = (mimeType ?? '').toLowerCase();

    return accept
        .split(',')
        .map((String entry) => entry.trim().toLowerCase())
        .where((String entry) => entry.isNotEmpty)
        .any((String entry) {
          if (entry.startsWith('.')) {
            return lowerName.endsWith(entry);
          }

          if (entry.endsWith('/*')) {
            return lowerType.startsWith(entry.substring(0, entry.length - 1));
          }

          return lowerType == entry;
        });
  }
}

/// A box files are chosen into.
///
/// ```dart
/// PlFilePicker(
///   value: files,
///   accept: 'image/*,.pdf',
///   maxSize: 5 * 1000 * 1000,
///   onBrowse: () async => myPickerPlugin.pick(),
///   onFilesChanged: (List<PlFile> next) => setState(() => files = next),
/// )
/// ```
///
/// **The picker does not pick.** This package has no dependencies, and reaching
/// the file system is a plugin's job in every Flutter app that does it — so
/// [onBrowse] is where the app's own picker runs. What this owns is everything
/// after that: the rules, the list, the removal, and the box itself.
///
/// The rules are worth having in one place. `accept` has to be checked against
/// what arrived rather than trusted to whatever offered it; `maxFiles` is
/// checked against what is **already held** rather than against one batch, which
/// is the difference between "you may add five files" and "you may end up with
/// five files", and only the second is what the number means.
class PlFilePicker extends StatefulWidget {
  /// Creates a picker.
  const PlFilePicker({
    required this.value,
    this.onFilesChanged,
    this.onBrowse,
    this.onRejected,
    this.onAdded,
    this.accept,
    this.multiple = false,
    this.maxSize,
    this.maxFiles,
    this.dragging = false,
    this.label,
    this.labelPlacement,
    this.description,
    this.error,
    this.invalid,
    this.title,
    this.hint,
    this.icon,
    this.showIcon = true,
    this.showList = true,
    this.showRejections = true,
    this.removeLabel,
    this.variant = PlassVariant.glass,
    this.size,
    this.color,
    this.density,
    this.elevation = 0,
    this.fullWidth = true,
    this.readOnly = false,
    this.disabled = false,
    this.semanticLabel,
    super.key,
  }) : assert(
         elevation >= plassElevationMin && elevation <= plassElevationMax,
         'elevation must be between $plassElevationMin and $plassElevationMax',
       );

  /// The files that have been chosen.
  final List<PlFile> value;

  /// Called with the list that should be held next — a file added, or one
  /// removed from the list under the box.
  final ValueChanged<List<PlFile>>? onFilesChanged;

  /// Runs the app's own file picker and hands back what it found.
  ///
  /// Whatever it returns is checked against [accept], [maxSize] and [maxFiles],
  /// and what survives is reported through [onFilesChanged]. Leaving it out
  /// leaves the box inert — a picker with nothing to open.
  final Future<List<PlFile>> Function()? onBrowse;

  /// Called with everything that was turned away, and why.
  ///
  /// Without it a rejected file disappears silently, which is the single worst
  /// thing a dropzone does.
  final ValueChanged<List<PlFileRejection>>? onRejected;

  /// Called once per pick with what it kept and what it turned away together,
  /// after [onRejected] and [onFilesChanged].
  ///
  /// The place for a rule that needs both halves, such as an error only when
  /// nothing in the pick could be used. A pick that found nothing, and a
  /// removal, call nothing.
  final ValueChanged<PlFileBatch>? onAdded;

  /// Which files are kept, in the `accept` grammar — `'image/*,.pdf'`.
  final String? accept;

  /// Whether more than one file may be held.
  final bool multiple;

  /// The largest a single file may be, in bytes.
  final int? maxSize;

  /// How many files may be held at once. Implies [multiple], and is checked
  /// against what is already held rather than against one batch.
  final int? maxFiles;

  /// Whether a file is currently over the box.
  ///
  /// There is no OS-level drag in Flutter without a plugin, so the picker cannot
  /// know this by itself. An app that has one tells it, and the box lights the
  /// way it should — the look of the state is the component's, the detection is
  /// the app's.
  final bool dragging;

  /// The name of what the box collects.
  final Widget? label;

  /// Where the [label] goes — above the box, or in its top edge.
  /// [PlassFieldLabelPlacement.float] puts it in the edge as well: the box
  /// always has words of its own where a floating label would rest.
  ///
  /// Falls back to the nearest [PlassTheme], then to [PlassFieldLabelPlacement.top].
  final PlassFieldLabelPlacement? labelPlacement;

  /// Helper text below it.
  final Widget? description;

  /// Error message below it. Its presence also turns the picker invalid.
  final Widget? error;

  /// Forces the invalid state without a message.
  final bool? invalid;

  /// The line inside the box.
  final Widget? title;

  /// The line under it — what is accepted, how big, how many.
  final Widget? hint;

  /// The glyph above the title.
  final Widget? icon;

  /// Draws a glyph at all.
  final bool showIcon;

  /// Lists the chosen files under the box, each with a way to remove it.
  final bool showList;

  /// Says under the box why files were turned away, one line per reason.
  ///
  /// On, because a dropzone that swallows a file without a word is the single
  /// worst thing a dropzone does, and [onRejected] alone leaves that to an app
  /// which has to remember. Turn it off when the app says the same thing
  /// somewhere of its own — [onRejected] still fires either way.
  final bool showRejections;

  /// The name a screen reader gives a file's remove button.
  ///
  /// Left out, it is the theme's [PlassLabels.removeItem].
  final String Function(String name)? removeLabel;

  /// What the box is made of. Never dyed: what is dropped on it is other
  /// people's content.
  final PlassVariant variant;

  /// Type scale, radius and padding.
  final PlassSize? size;

  /// Semantic colour role. It reaches the glyph, the edge under the pointer and
  /// the ring.
  final PlassColor? color;

  /// How tightly the box packs.
  final PlassDensity? density;

  /// Drop shadow depth, `0`–`3`.
  ///
  /// `0` is the default — a dropzone is cut into the page rather than floating
  /// over it.
  final PlassElevation elevation;

  /// Stretches to the width of the container.
  final bool fullWidth;

  /// The files are shown but cannot be added to or removed.
  final bool readOnly;

  /// Unavailable.
  final bool disabled;

  /// The name a screen reader gives the box, read before its own [title] and
  /// [hint].
  ///
  /// Given beside a visible [label], it is the name in the label's place, and
  /// the label's words are not read after it.
  final String? semanticLabel;

  @override
  State<PlFilePicker> createState() => _PlFilePickerState();
}

class _PlFilePickerState extends State<PlFilePicker> {
  PlassSize get _size => widget.size ?? PlassTheme.sizeOf(context) ?? PlassSize.md;
  PlassColor get _color => widget.color ?? PlassTheme.colorOf(context) ?? PlassColor.primary;
  PlassFieldLabelPlacement get _labelPlacement =>
      widget.labelPlacement ?? PlassTheme.labelPlacementOf(context) ?? PlassFieldLabelPlacement.top;

  PlassDensity get _density =>
      widget.density ?? PlassTheme.densityOf(context) ?? PlassDensity.standard;

  /// [PlFilePicker.disabled], or a disabled [PlFieldset] around it.
  bool get _disabled => widget.disabled || PlassFieldsetScope.disabledOf(context);

  bool get _inert => _disabled || widget.readOnly;

  bool get _usable => !_inert && widget.onBrowse != null && widget.onFilesChanged != null;

  Future<void> _browse() async {
    if (!_usable) {
      return;
    }

    // A fresh attempt, so what the last one turned away stops being news.
    _clearRejected();

    final found = await widget.onBrowse!();

    if (!mounted || found.isEmpty) {
      return;
    }

    _add(found);
  }

  /// What the last batch turned away, counted by reason.
  ///
  /// Held rather than derived, because a rejection is an event and not a
  /// property of the value: the same list of files is a perfectly good list
  /// whether or not somebody just tried to add a tenth one to it.
  Map<PlFileRejectionReason, int> _rejected = const <PlFileRejectionReason, int>{};

  /// Sorts an incoming batch into kept and turned away, and reports both.
  void _add(List<PlFile> incoming) {
    final kept = <PlFile>[];
    final rejected = <PlFileRejection>[];
    final room = widget.multiple ? (widget.maxFiles ?? 1 << 30) : 1;
    final held = widget.multiple ? widget.value.length : 0;

    for (final file in incoming) {
      if (widget.accept != null && !file.matches(widget.accept!)) {
        rejected.add(PlFileRejection(file: file, reason: PlFileRejectionReason.type));
      } else if (widget.maxSize != null && file.size > widget.maxSize!) {
        rejected.add(PlFileRejection(file: file, reason: PlFileRejectionReason.size));
      } else if (held + kept.length >= room) {
        rejected.add(PlFileRejection(file: file, reason: PlFileRejectionReason.count));
      } else {
        kept.add(file);
      }
    }

    final tally = <PlFileRejectionReason, int>{};

    for (final rejection in rejected) {
      tally[rejection.reason] = (tally[rejection.reason] ?? 0) + 1;
    }

    setState(() => _rejected = tally);

    if (rejected.isNotEmpty) {
      widget.onRejected?.call(rejected);
    }

    if (kept.isNotEmpty) {
      widget.onFilesChanged?.call(widget.multiple ? <PlFile>[...widget.value, ...kept] : kept);
    }

    widget.onAdded?.call(PlFileBatch(kept: kept, rejected: rejected));
  }

  void _clearRejected() {
    if (_rejected.isNotEmpty) {
      setState(() => _rejected = const <PlFileRejectionReason, int>{});
    }
  }

  void _remove(int index) {
    _clearRejected();
    widget.onFilesChanged?.call(<PlFile>[
      for (var at = 0; at < widget.value.length; at += 1)
        if (at != index) widget.value[at],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlassTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hasError = widget.error != null;
    final isInvalid = widget.invalid ?? hasError;
    // Invalid re-points the whole family at `danger`, so the edge, the ring and
    // the message all turn over together — the same wiring a text field uses.
    final family = tokens.family(isInvalid ? PlassColor.danger : _color);

    final size = _size;
    final meta = metaText[size]!;
    final radius = BorderRadius.circular(tokens.radii[size]!);
    // The box always has words of its own where a floating label would rest,
    // so a float is a notch here.
    final (:notched, float: _) = resolveNotch(
      _labelPlacement,
      hasLabel: widget.label != null,
      startTaken: true,
    );

    // One widget for both placements, so the label a reader taps and the label
    // a screen reader reads are the same widget wherever it is drawn. A
    // `semanticLabel` is the name in its place, so the drawn words are then not
    // read after it.
    final Widget? labelNode = widget.label == null
        ? null
        : ExcludeSemantics(
            excluding: widget.semanticLabel != null,
            child: DefaultTextStyle.merge(
              style: TextStyle(
                color: _disabled ? tokens.mutedFg : tokens.fg,
                fontSize: meta,
                fontWeight: FontWeight.w600,
              ),
              child: widget.label!,
            ),
          );

    Widget zone = PlassInteractive(
      onTap: _usable ? _browse : null,
      enabled: !_disabled,
      interactive: _usable,
      cursor: _disabled
          ? SystemMouseCursors.forbidden
          : _usable
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      // Folded into the one node over the label and the box, put round this
      // further down, so the picker says it can take the focus.
      focusSemantics: true,
      builder: (BuildContext context, PlassInteraction state) {
        final lit = widget.dragging && !_inert;
        final warm = (state.hovered || state.pressed) && !_inert;

        // The sheet is never dyed. What is dropped on it is other people's
        // content — the family reaches the glyph, the edge and the ring.
        final fill = switch (widget.variant) {
          PlassVariant.solid =>
            lit
                ? family.softHover
                : warm
                ? tokens.glassHover
                : tokens.glassPress,
          PlassVariant.glass =>
            lit
                ? family.softHover
                : warm
                ? tokens.glassHover
                : tokens.glass,
          PlassVariant.ghost =>
            lit
                ? family.softHover
                : warm
                ? family.soft
                : null,
        };

        Widget box = PlassSurfaceBox(
          surface: PlassSurface(
            fill: fill,
            ink: tokens.fg,
            blur: widget.variant != PlassVariant.ghost,
            insets: widget.variant == PlassVariant.ghost
                ? const <PlassInsetShadow>[]
                : <PlassInsetShadow>[tokens.glossGlass],
            shadows: <BoxShadow>[
              ...tokens.elevation(widget.elevation),
              if (lit) BoxShadow(color: family.soft, spreadRadius: _dropHalo),
            ],
          ),
          borderRadius: radius,
          // The interaction light, for the pointer walking over the box on its
          // way to press it. A file being dragged is not a pointer, so `lit`
          // above is the whole of what marks that gesture and the two never
          // overlap.
          pointer: state.pointer,
          glow: _usable ? tokens.fieldGlow(family) : null,
          glowVisible: state.hovered,
          flash: _usable ? tokens.fieldFlash(family) : null,
          flashVisible: state.pressed,
          reduceMotion: reduceMotion,
          child: Padding(
            padding: EdgeInsets.all(_zonePadding[_density]![size]!),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: gap[size]!,
              children: <Widget>[
                if (widget.showIcon)
                  widget.icon ??
                      PlassGlyph(
                        PlassGlyphShape.upload,
                        size: sheetTitle[size]!.size * _glyphScale,
                        color: family.accent,
                      ),
                DefaultTextStyle.merge(
                  style: TextStyle(
                    color: tokens.fg,
                    fontSize: sheetTitle[size]!.size,
                    height: sheetTitle[size]!.height,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  child: widget.title ?? Text(PlassTheme.labelsOf(context).filePickerTitle),
                ),
                if (widget.hint != null)
                  DefaultTextStyle.merge(
                    style: TextStyle(color: tokens.mutedFg, fontSize: meta),
                    textAlign: TextAlign.center,
                    child: widget.hint!,
                  ),
              ],
            ),
          ),
        );

        // The dashed edge is the one place the library draws a line that is not
        // solid, and it is not decoration: a dashed rectangle is the established
        // sign for "this area takes a drop", and a dropzone that looks like a
        // card is a card nobody tries to drop on.
        final Color edge = lit
            ? family.ring
            : warm
            ? family.lineHover
            : state.focusVisible
            ? family.ring
            : tokens.border;

        if (!notched) {
          box = CustomPaint(
            foregroundPainter: _DashedEdge(color: edge, radius: radius),
            child: box,
          );
        }

        box = plassStateFilter(
          child: box,
          disabled: _disabled,
          readOnly: widget.readOnly,
          lit: false,
        );

        if (notched) {
          // The same dashed line, with the label's segment clipped out of it —
          // and no ring, because an outline is a rectangle and the label is
          // sitting on the edge it would be drawn along.
          box = PlassFieldNotch(
            size: size,
            density: _density,
            disabled: _disabled,
            edge: _DashedEdge(
              // Focus takes the line rather than a ring around it, and the
              // dimming a disabled box gets from the filter has to be said
              // here: this is painted outside it.
              color: _disabled
                  ? edge.withValues(alpha: edge.a * disabledOpacity)
                  : state.focusVisible
                  ? family.ring
                  : edge,
              radius: radius,
            ),
            label: labelNode!,
            child: box,
          );
        } else {
          box = CustomPaint(
            foregroundPainter: state.focusVisible
                ? PlassFocusRingPainter(color: family.ring, borderRadius: radius)
                : null,
            child: box,
          );
        }

        return box;
      },
    );

    if (widget.fullWidth) {
      zone = SizedBox(width: double.infinity, child: zone);
    }

    if (labelNode != null && !notched) {
      zone = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: stackGap[size]!,
        children: <Widget>[labelNode, zone],
      );
    }

    // One node over the label and the box, so the button is named by the field
    // first and by its own words after: a résumé picker and a cover letter
    // picker on one screen are otherwise both read as the same line. A
    // `semanticLabel` starts the name in the label's place, and the box's own
    // words still follow it, as they follow the React button's `aria-label`.
    // The list, the description and the error stay outside it.
    zone = Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      enabled: !_disabled,
      readOnly: widget.readOnly,
      onTap: _usable ? _browse : null,
      child: zone,
    );

    /// One line per reason, in the order the rules are checked.
    final labels = PlassTheme.labelsOf(context);
    final reasons = <String>[
      if ((_rejected[PlFileRejectionReason.type] ?? 0) > 0)
        labels.filesRejectedType(_rejected[PlFileRejectionReason.type]!),
      if ((_rejected[PlFileRejectionReason.size] ?? 0) > 0)
        labels.filesRejectedSize(_rejected[PlFileRejectionReason.size]!),
      if ((_rejected[PlFileRejectionReason.count] ?? 0) > 0)
        labels.filesRejectedCount(_rejected[PlFileRejectionReason.count]!),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: stackGap[size]!,
      children: <Widget>[
        zone,
        if (widget.showList && widget.value.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: stackGap[size]!,
            children: <Widget>[
              for (var index = 0; index < widget.value.length; index += 1)
                _row(tokens, family, index: index, meta: meta),
            ],
          ),
        // Why files were turned away, which [onRejected] alone leaves to an app
        // that has to remember. `liveRegion` rather than an announcement: a
        // reader who just chose a file is not being interrupted, they are being
        // answered.
        //
        // It does not mark the field invalid and does not touch the family.
        // What was rejected never reached the value, so the value is not wrong
        // — a field holding four good files is a field holding four good files.
        if (widget.showRejections && reasons.isNotEmpty)
          Semantics(
            liveRegion: true,
            container: true,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: tokens.family(PlassColor.danger).accent, fontSize: meta),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[for (final line in reasons) Text(line)],
              ),
            ),
          ),
        if (widget.description != null && !hasError)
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
  }

  Widget _row(
    PlassTokens tokens,
    PlassColorFamily family, {
    required int index,
    required double meta,
  }) {
    final file = widget.value[index];
    final scale = controlTextLeading[_size]!;

    return PlassTargetScope(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: family.soft,
          borderRadius: BorderRadius.circular(tokens.radii[PlassSize.xs]!),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _rowPaddingX, vertical: _rowPaddingY),
          child: Row(
            spacing: 8,
            children: <Widget>[
              Expanded(
                child: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tokens.fg,
                    fontSize: scale.size,
                    height: scale.height,
                    leadingDistribution: TextLeadingDistribution.even,
                  ),
                ),
              ),
              Text(
                file.readableSize,
                style: TextStyle(
                  color: tokens.mutedFg,
                  fontSize: meta,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              if (!_inert && widget.onFilesChanged != null)
                PlassDismissButton(
                  label: (widget.removeLabel ?? PlassTheme.labelsOf(context).removeItem)(file.name),
                  onPressed: () => _remove(index),
                  size: scale.size * _removeScale,
                  color: tokens.mutedFg,
                  ring: family.ring,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dashed edge round the box.
///
/// Flutter has no dashed border, so the rounded rectangle is cut into dashes by
/// [dashedPath], the one dash loop in the package: a chart's dashed series is
/// cut by it too, in the same six on and four off.
class _DashedEdge extends CustomPainter {
  const _DashedEdge({required this.color, required this.radius});

  final Color color;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()..addRRect(radius.toRRect(Offset.zero & size).deflate(_edgeWidth / 2));

    canvas.drawPath(
      dashedPath(outline),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = _edgeWidth
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_DashedEdge oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
