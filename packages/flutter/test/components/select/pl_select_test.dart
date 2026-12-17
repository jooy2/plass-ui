import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import 'package:plass_ui/src/internal/icons.dart';
import 'package:plass_ui/src/internal/notch.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/tick.dart';

import '../../support/host.dart';

const List<PlSelectOption<String>> _cities = <PlSelectOption<String>>[
  PlSelectOption<String>(value: 'kr-11', label: Text('Seoul')),
  PlSelectOption<String>(value: 'jp-13', label: Text('Tokyo')),
  PlSelectOption<String>(value: 'sg-01', label: Text('Singapore'), disabled: true),
  PlSelectOption<String>(value: 'tw-01', label: Text('Taipei')),
];

/// A picture in a label, standing for a flag that would have to be loaded.
class _Flag extends StatelessWidget {
  const _Flag();

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 16);
}

/// A select wired to a variable, which is how every caller uses it.
class _Harness extends StatefulWidget {
  const _Harness({
    this.value,
    this.readOnly = false,
    this.disabled = false,
    this.closeOnSelect = true,
    this.indicator = PlSelectIndicator.check,
    this.error,
  });

  final String? value;
  final bool readOnly;
  final bool disabled;
  final bool closeOnSelect;
  final PlSelectIndicator indicator;
  final Widget? error;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late String? _value = widget.value;

  String? get value => _value;

  @override
  Widget build(BuildContext context) {
    return PlSelect<String>(
      options: _cities,
      value: _value,
      readOnly: widget.readOnly,
      disabled: widget.disabled,
      closeOnSelect: widget.closeOnSelect,
      indicator: widget.indicator,
      error: widget.error,
      placeholder: const Text('Choose a city'),
      label: const Text('City'),
      onChanged: (String? next) => setState(() => _value = next),
    );
  }
}

/// A select holding a set, wired to a list, which is how every caller uses one.
class _SetHarness extends StatefulWidget {
  const _SetHarness({
    this.values = const <String>[],
    this.closeOnSelect = false,
    this.indicator = PlSelectIndicator.checkbox,
    this.readOnly = false,
    this.disabled = false,
  });

  final List<String> values;
  final bool closeOnSelect;
  final PlSelectIndicator indicator;
  final bool readOnly;
  final bool disabled;

  @override
  State<_SetHarness> createState() => _SetHarnessState();
}

class _SetHarnessState extends State<_SetHarness> {
  late List<String> _values = widget.values;

  /// Every set the select reported, in order.
  final List<List<String>> reported = <List<String>>[];

  List<String> get values => _values;

  @override
  Widget build(BuildContext context) {
    return PlSelect<String>.multiple(
      options: _cities,
      value: _values,
      closeOnSelect: widget.closeOnSelect,
      indicator: widget.indicator,
      readOnly: widget.readOnly,
      disabled: widget.disabled,
      placeholder: const Text('Choose cities'),
      label: const Text('Cities'),
      onChanged: (List<String> next) {
        reported.add(next);
        setState(() => _values = next);
      },
    );
  }
}

Future<_HarnessState> _pump(WidgetTester tester, _Harness harness) async {
  await tester.pumpWidget(host(harness, width: 320, overlay: true));
  await tester.pumpAndSettle();

  return tester.state<_HarnessState>(find.byType(_Harness));
}

Future<_SetHarnessState> _pumpSet(WidgetTester tester, _SetHarness harness) async {
  await tester.pumpWidget(host(harness, width: 320, overlay: true));
  await tester.pumpAndSettle();

  return tester.state<_SetHarnessState>(find.byType(_SetHarness));
}

/// Opens the list with a press on the trigger.
Future<void> _open(WidgetTester tester) async {
  await tester.tap(_trigger());
  await tester.pumpAndSettle();
}

/// The tick painters of the open list's boxes, a row at a time.
List<PlassTickPainter> _boxes(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byWidgetPredicate(
          (Widget widget) => widget is CustomPaint && widget.painter is PlassTickPainter,
        ),
      ),
    )
    .map((CustomPaint paint) => paint.painter! as PlassTickPainter)
    .toList();

/// The open list's rings, a row at a time: the circles as large as a row's
/// control, which leaves out the dot inside each.
List<BoxDecoration> _rings(WidgetTester tester) => tester
    .widgetList<AnimatedContainer>(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is AnimatedContainer &&
              widget.constraints?.maxWidth == 16 &&
              (widget.decoration as BoxDecoration?)?.shape == BoxShape.circle,
        ),
      ),
    )
    .map((AnimatedContainer container) => container.decoration! as BoxDecoration)
    .toList();

/// The ticks the open list draws for its chosen rows.
Finder _ticks() => find.descendant(
  of: find.byType(SingleChildScrollView),
  matching: find.byWidgetPredicate(
    (Widget widget) => widget is PlassGlyph && widget.shape == PlassGlyphShape.check,
  ),
);

/// The weight a row of the open list writes its label at.
FontWeight? _weightOf(WidgetTester tester, String label) =>
    tester.renderObject<RenderParagraph>(_row(label)).text.style!.fontWeight;

/// The trigger, found by the one thing only it draws.
///
/// Every label the select could say is in the trigger twice — once laid out and
/// not painted, holding the width open, and once for real — so a label is not a
/// way to point at it.
Finder _trigger() => find.byWidgetPredicate(
  (Widget widget) => widget is PlassGlyph && widget.shape == PlassGlyphShape.chevron,
);

/// A row of the open list, rather than the same words in the trigger.
Finder _row(String label) =>
    find.descendant(of: find.byType(SingleChildScrollView), matching: find.text(label));

void main() {
  group('PlSelect', () {
    group('trigger', () {
      testWidgets('says the placeholder while nothing is chosen', (WidgetTester tester) async {
        await _pump(tester, const _Harness());

        // Once for real, and once more holding the trigger's width open.
        expect(find.text('Choose a city'), findsNWidgets(2));
      });

      testWidgets('and the chosen label once there is one', (WidgetTester tester) async {
        await _pump(tester, const _Harness(value: 'jp-13'));

        // Once for real, and once for each sample holding the width open.
        expect(find.text('Tokyo'), findsNWidgets(2));
      });

      testWidgets('lays out no samples when it fills its container', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: _cities,
              value: 'jp-13',
              fullWidth: true,
              onChanged: (String? _) {},
            ),
            width: 320,
            overlay: true,
          ),
        );

        // Once for real, and no sample: the container sets the width.
        expect(find.text('Tokyo'), findsOneWidget);
      });

      testWidgets('holds its width at the longest thing it could say', (WidgetTester tester) async {
        await _pump(tester, const _Harness(value: 'kr-11'));
        final wide = tester.getSize(find.byType(PlSelect<String>)).width;

        await _pump(tester, const _Harness(value: 'sg-01'));

        expect(tester.getSize(find.byType(PlSelect<String>)).width, wide);
      });

      testWidgets('samples a label that is not a plain text by its words, and builds none of it', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: const <PlSelectOption<String>>[
                PlSelectOption<String>(
                  value: 'kr',
                  label: Row(children: <Widget>[_Flag(), Text('South Korea')]),
                ),
                PlSelectOption<String>(
                  value: 'pt',
                  label: Row(children: <Widget>[_Flag(), Text('Portugal')]),
                ),
              ],
              value: null,
              placeholder: const Padding(padding: EdgeInsets.zero, child: Text('Pick a country')),
              onChanged: (String? _) {},
            ),
            width: 320,
            overlay: true,
          ),
        );

        // Nothing is chosen, so no flag is on screen, and none is built to hold
        // the width either: a picture in a sample is a load for every option.
        expect(find.byType(_Flag, skipOffstage: false), findsNothing);
        expect(find.text('South Korea'), findsOneWidget);
        expect(find.text('Portugal'), findsOneWidget);
        // Once for real, and once as a sample.
        expect(find.text('Pick a country'), findsNWidgets(2));
      });
    });

    group('opening', () {
      testWidgets('a press opens the list', (WidgetTester tester) async {
        await _pump(tester, const _Harness());

        expect(_row('Seoul'), findsNothing);
        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        expect(_row('Seoul'), findsOneWidget);
        expect(_row('Taipei'), findsOneWidget);
      });

      testWidgets('a read-only select does not open', (WidgetTester tester) async {
        await _pump(tester, const _Harness(value: 'kr-11', readOnly: true));

        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsNothing);
      });

      testWidgets('nor does a disabled one', (WidgetTester tester) async {
        await _pump(tester, const _Harness(value: 'kr-11', disabled: true));

        await tester.tap(_trigger(), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsNothing);
      });

      testWidgets('a press outside closes it', (WidgetTester tester) async {
        await _pump(tester, const _Harness());

        await tester.tap(_trigger());
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();

        expect(_row('Seoul'), findsNothing);
      });
    });

    group('choosing', () {
      testWidgets('a press on a row reports it and closes the list', (WidgetTester tester) async {
        final state = await _pump(tester, const _Harness());

        await tester.tap(_trigger());
        await tester.pumpAndSettle();
        await tester.tap(_row('Tokyo'));
        await tester.pumpAndSettle();

        expect(state.value, 'jp-13');
        expect(_row('Tokyo'), findsNothing);
      });

      testWidgets('an unavailable row cannot be taken', (WidgetTester tester) async {
        final state = await _pump(tester, const _Harness());

        await tester.tap(_trigger());
        await tester.pumpAndSettle();
        await tester.tap(_row('Singapore'));
        await tester.pumpAndSettle();

        expect(state.value, isNull);
        expect(_row('Singapore'), findsOneWidget);
      });

      testWidgets('adds an opacity layer only for the row that cannot be taken', (
        WidgetTester tester,
      ) async {
        await _pump(tester, const _Harness());
        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        final Iterable<int> alphas = tester.layers.whereType<OpacityLayer>().map(
          (OpacityLayer layer) => layer.alpha!,
        );

        // The list fades in as one, which is the one layer at full strength.
        // A row that can be taken is not painted through an opacity of 1 as
        // well, which would be a layer on every row for nothing.
        expect(alphas.where((int alpha) => alpha == 255), hasLength(1));
        expect(alphas.where((int alpha) => alpha != 255), <int>[
          Color.getAlphaFromOpacity(disabledOpacity),
        ]);
      });

      testWidgets('the arrow keys move the highlight and Enter takes it', (
        WidgetTester tester,
      ) async {
        final state = await _pump(tester, const _Harness());

        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(state.value, 'jp-13');
      });

      testWidgets('and step over the row that cannot be taken', (WidgetTester tester) async {
        final state = await _pump(tester, const _Harness(value: 'jp-13'));

        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        // Tokyo is chosen, so the highlight opens on it; the next available row
        // is Taipei, because Singapore is not one.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(state.value, 'tw-01');
      });

      testWidgets('keeps the highlighted row in view as the arrow keys move it', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(
            PlSelect<int>(
              options: <PlSelectOption<int>>[
                for (int i = 0; i < 40; i += 1)
                  PlSelectOption<int>(value: i, label: Text('Row $i')),
              ],
              value: null,
              onChanged: (int? _) {},
            ),
            width: 320,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        for (int i = 0; i < 25; i += 1) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
        }
        await tester.pumpAndSettle();

        final Rect list = tester.getRect(find.byType(SingleChildScrollView).last);
        final Rect row = tester.getRect(_row('Row 25'));

        expect(row.top, greaterThanOrEqualTo(list.top));
        expect(row.bottom, lessThanOrEqualTo(list.bottom));
      });

      testWidgets('keeps the row the keys chose as the list scrolls under a resting pointer', (
        WidgetTester tester,
      ) async {
        final List<int?> taken = <int?>[];

        await tester.pumpWidget(
          host(
            PlSelect<int>(
              options: <PlSelectOption<int>>[
                for (int i = 0; i < 30; i += 1)
                  PlSelectOption<int>(value: i, label: Text('Row $i')),
              ],
              value: null,
              onChanged: taken.add,
            ),
            width: 320,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(_row('Row 2')));
        await tester.pump();

        // Down from the row the pointer lit, past the foot of the list, which
        // scrolls other rows under the pointer as it follows the keys.
        for (int i = 0; i < 15; i += 1) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
        }

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(taken, <int?>[17]);

        // Nor does a list opening under it light the row it lands on. With
        // nothing chosen, the list opens on its first row.
        taken.clear();
        await tester.tap(_trigger());
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(taken, <int?>[0]);

        // A pointer that moves again lights the row it is on.
        taken.clear();
        await tester.tap(_trigger());
        await tester.pumpAndSettle();
        await mouse.moveTo(tester.getCenter(_row('Row 5')));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(taken, <int?>[5]);
      });

      testWidgets('Escape closes without choosing', (WidgetTester tester) async {
        final state = await _pump(tester, const _Harness());

        await tester.tap(_trigger());
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(state.value, isNull);
        expect(_row('Seoul'), findsNothing);
      });

      for (final NavigationMode mode in NavigationMode.values) {
        testWidgets('keeps the arrows on a read-only select only in traditional navigation, '
            '${mode.name}', (WidgetTester tester) async {
          await tester.pumpWidget(
            host(
              inNavigationMode(mode, const _Harness(value: 'kr-11', readOnly: true)),
              width: 320,
              overlay: true,
            ),
          );
          await tester.pumpAndSettle();
          Focus.of(tester.element(_trigger())).requestFocus();
          await tester.pump();

          expect(holdsFocus(tester, find.byType(PlSelect<String>)), isTrue);

          // It cannot open, so the arrows move nothing. Under directional
          // navigation they are the only way off the select, so they go on to
          // the focus system.
          for (final LogicalKeyboardKey key in <LogicalKeyboardKey>[
            LogicalKeyboardKey.arrowDown,
            LogicalKeyboardKey.arrowUp,
          ]) {
            expect(
              await tester.sendKeyEvent(key),
              mode == NavigationMode.traditional,
              reason: key.keyLabel,
            );
            await tester.pumpAndSettle();
            expect(_row('Tokyo'), findsNothing);
          }
        });

        testWidgets('keeps the arrows while its list is open, ${mode.name}', (
          WidgetTester tester,
        ) async {
          await tester.pumpWidget(
            host(inNavigationMode(mode, const _Harness()), width: 320, overlay: true),
          );
          await tester.pumpAndSettle();
          await tester.tap(_trigger());
          await tester.pumpAndSettle();

          // The focus is on the trigger, and an arrow handed on would take it
          // off with the list still up, so the list keeps them round both ends.
          expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp), isTrue);
          await tester.pumpAndSettle();
          expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown), isTrue);
          await tester.pumpAndSettle();

          expect(_row('Seoul'), findsOneWidget);
        });
      }

      for (final NavigationMode mode in NavigationMode.values) {
        testWidgets('opens on an arrow only in traditional navigation, ${mode.name}', (
          WidgetTester tester,
        ) async {
          final FocusNode before = FocusNode(debugLabel: 'before');
          final FocusNode after = FocusNode(debugLabel: 'after');
          addTearDown(before.dispose);
          addTearDown(after.dispose);

          // Stops above and below the select, and the keys a `WidgetsApp`
          // gives: the arrows that move the focus, and Select, a remote's
          // centre button, which presses what holds the focus.
          await tester.pumpWidget(
            host(
              inNavigationMode(
                mode,
                afterFocusStop(
                  before,
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const _Harness(),
                      Focus(focusNode: after, child: const SizedBox.square(dimension: 1)),
                    ],
                  ),
                ),
              ),
              width: 320,
              overlay: true,
            ),
          );
          await tester.pumpAndSettle();
          Focus.of(tester.element(_trigger())).requestFocus();
          await tester.pump();

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();

          if (mode == NavigationMode.traditional) {
            expect(_row('Seoul'), findsOneWidget);

            return;
          }

          // The arrows are how a remote moves from one control to the next, so
          // the list stays shut and the focus goes on to the stop below.
          expect(_row('Seoul'), findsNothing);
          expect(after.hasPrimaryFocus, isTrue);

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          expect(holdsFocus(tester, find.byType(PlSelect<String>)), isTrue);

          // Enter and Select open it there.
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(_row('Seoul'), findsOneWidget);

          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(_row('Seoul'), findsNothing);

          await tester.sendKeyEvent(LogicalKeyboardKey.select);
          await tester.pumpAndSettle();
          expect(_row('Seoul'), findsOneWidget);
        });
      }

      testWidgets('hands the arrows on from a disabled select under directional navigation', (
        WidgetTester tester,
      ) async {
        // Directional navigation is where a disabled select can still hold the
        // focus, so the arrows reach it at all.
        await tester.pumpWidget(
          host(
            inNavigationMode(
              NavigationMode.directional,
              const _Harness(value: 'kr-11', disabled: true),
            ),
            width: 320,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();
        Focus.of(tester.element(_trigger())).requestFocus();
        await tester.pump();

        expect(holdsFocus(tester, find.byType(PlSelect<String>)), isTrue);
        expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown), isFalse);
      });
    });

    group('accessibility', () {
      testWidgets('is announced as a button holding what it says', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, const _Harness(value: 'kr-11'));

        expect(
          tester.getSemantics(_trigger()),
          isSemantics(isButton: true, value: 'Seoul', isExpanded: false),
        );

        handle.dispose();
      });

      testWidgets('is named by its label, and says what is chosen once', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, const _Harness(value: 'kr-11'));

        // One node carries the label as its name and the choice as its value,
        // rather than a label read on its own and a trigger named by its value.
        expect(find.semantics.byLabel('City').evaluate().single.value, 'Seoul');
        expect(find.semantics.byLabel('Seoul').evaluate(), isEmpty);

        handle.dispose();
      });

      testWidgets('and says so when the list is open', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, const _Harness(value: 'kr-11'));

        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        expect(tester.getSemantics(_trigger()), isSemantics(isButton: true, isExpanded: true));

        handle.dispose();
      });

      testWidgets('meets each option once, with its name, its state and a tap it can take', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, const _Harness(value: 'kr-11'));

        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        // The trigger, then every option that can be chosen. An unnamed node
        // round each option carried a tap of its own, round a disabled one as
        // well, so a screen reader met every option twice.
        expect(semanticsLabelsWithAction(tester, SemanticsAction.tap), <String>[
          'City',
          'Seoul',
          'Tokyo',
          'Taipei',
        ]);
        expect(
          semanticsNodeLabelled(tester, 'Seoul'),
          isSemantics(
            label: 'Seoul',
            hasSelectedState: true,
            isSelected: true,
            isInMutuallyExclusiveGroup: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(
          semanticsNodeLabelled(tester, 'Singapore'),
          isSemantics(
            label: 'Singapore',
            hasSelectedState: true,
            isInMutuallyExclusiveGroup: true,
            hasEnabledState: true,
            hasTapAction: false,
          ),
        );

        handle.dispose();
      });

      testWidgets('an error re-points the family at danger', (WidgetTester tester) async {
        await _pump(tester, const _Harness(error: Text('Pick one.')));

        expect(
          styleOf(tester, 'Pick one.').color,
          PlassTokens.light().family(PlassColor.danger).accent,
        );
      });
    });
    group('hotKeys', () {
      testWidgets('answers a chord pressed on the trigger, ahead of the list’s own keys', (
        WidgetTester tester,
      ) async {
        var cleared = 0;

        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              autofocus: true,
              hotKeys: <String, VoidCallback>{'Escape': () => cleared += 1},
            ),
            width: 320,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();

        expect(cleared, 1);
      });

      testWidgets('takes a bare Enter from the trigger when it is asked for', (
        WidgetTester tester,
      ) async {
        var saved = 0;
        String? chosen = 'kr-11';

        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: _cities,
              value: chosen,
              onChanged: (String? next) => chosen = next,
              autofocus: true,
              hotKeys: <String, VoidCallback>{'Enter': () => saved += 1},
            ),
            width: 320,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        // The trigger stands down rather than opening the list underneath it.
        expect(saved, 1);
        expect(_row('Tokyo'), findsNothing);
      });

      testWidgets('keeps Enter for itself when nobody asked for it', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              autofocus: true,
              hotKeys: <String, VoidCallback>{'Escape': () {}},
            ),
            width: 320,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsOneWidget);
      });
    });

    group('labelPlacement', () {
      testWidgets('puts the label in the trigger\'s own top edge', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: _cities,
              value: null,
              label: const Text('City'),
              labelPlacement: PlassFieldLabelPlacement.notch,
              onChanged: (String? _) {},
            ),
            width: 320,
          ),
        );

        final field = tester.getRect(find.byType(PlSelect<String>));

        expect(find.byType(PlassFieldNotch), findsOneWidget);
        expect(
          tester.getRect(find.text('City')).center.dy,
          closeTo(field.top + notchRise(PlassSize.md), 0.5),
        );
      });

      for (final PlassFieldLabelPlacement placement in <PlassFieldLabelPlacement>[
        PlassFieldLabelPlacement.notch,
        PlassFieldLabelPlacement.float,
      ]) {
        testWidgets(
          'names the trigger by semanticLabel alone with the label in its ${placement.name}',
          (WidgetTester tester) async {
            final handle = tester.ensureSemantics();

            await tester.pumpWidget(
              host(
                PlSelect<String>(
                  options: _cities,
                  value: 'jp-13',
                  label: const Text('City'),
                  labelPlacement: placement,
                  semanticLabel: 'Destination',
                  onChanged: (String? _) {},
                ),
                width: 320,
              ),
            );

            // The label sits inside the trigger's node there, and used to be added
            // to the name it gave way to: "Destination" then "City".
            expect(
              tester.getSemantics(_trigger()),
              isSemantics(label: 'Destination', isButton: true),
            );

            handle.dispose();
          },
        );
      }

      for (final PlassFieldLabelPlacement placement in <PlassFieldLabelPlacement>[
        PlassFieldLabelPlacement.notch,
        PlassFieldLabelPlacement.float,
      ]) {
        testWidgets(
          'names the trigger by a label it cannot read words from first in its ${placement.name}',
          (WidgetTester tester) async {
            final handle = tester.ensureSemantics();

            await tester.pumpWidget(
              host(
                PlSelect<String>(
                  options: _cities,
                  value: null,
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[_Flag(), Text('City')],
                  ),
                  labelPlacement: placement,
                  placeholder: const Text('Pick one'),
                  onChanged: (String? _) {},
                ),
                width: 320,
              ),
            );

            // A label that is not a lone `Text` is read inside the trigger's
            // node rather than given to it as its name, and used to be read
            // after the placeholder there: "Pick one", then "City".
            expect(
              tester.getSemantics(_trigger()),
              isSemantics(label: 'City\nPick one', isButton: true),
            );

            handle.dispose();
          },
        );
      }

      testWidgets('reads a label it cannot read words from on its own above the trigger', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: _cities,
              value: null,
              label: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[_Flag(), Text('City')],
              ),
              placeholder: const Text('Pick one'),
              onChanged: (String? _) {},
            ),
            width: 320,
          ),
        );

        expect(tester.getSemantics(find.text('City')), isSemantics(label: 'City'));
        expect(tester.getSemantics(_trigger()), isSemantics(label: 'Pick one', isButton: true));

        handle.dispose();
      });

      testWidgets('rests a floating label in an empty trigger and raises it for a value', (
        WidgetTester tester,
      ) async {
        Widget select(String? value) {
          return host(
            PlSelect<String>(
              options: _cities,
              value: value,
              label: const Text('City'),
              labelPlacement: PlassFieldLabelPlacement.float,
              placeholder: const Text('Pick one'),
              onChanged: (String? _) {},
            ),
            width: 320,
          );
        }

        // The label, and not the copy of its words laid out unseen in the
        // trigger to hold it wide enough for them, which comes before it.
        final Finder label = find.text('City').last;

        await tester.pumpWidget(select(null));

        final field = tester.getRect(find.byType(PlSelect<String>));
        final double edge = field.top + notchRise(PlassSize.md);

        // Resting on the middle of the trigger, half its height below the edge.
        expect(
          tester.getRect(label).center.dy,
          closeTo(edge + controlHeight[PlassSize.md]! / 2, 0.5),
        );

        await tester.pumpWidget(select('kr-11'));
        await tester.pumpAndSettle();

        expect(tester.getRect(label).center.dy, closeTo(edge, 0.5));
      });
    });

    group('multiple', () {
      testWidgets('a press adds a row at the end of the set and keeps the list open', (
        WidgetTester tester,
      ) async {
        final state = await _pumpSet(tester, const _SetHarness(values: <String>['tw-01']));

        await _open(tester);
        await tester.tap(_row('Seoul'));
        await tester.pumpAndSettle();

        expect(state.values, <String>['tw-01', 'kr-11']);
        expect(_row('Seoul'), findsOneWidget);
        // In the order they were chosen, not the order of the list.
        expect(find.text('Taipei, Seoul'), findsOneWidget);
      });

      testWidgets('a second press takes it off and leaves the rest in their order', (
        WidgetTester tester,
      ) async {
        final state = await _pumpSet(
          tester,
          const _SetHarness(values: <String>['kr-11', 'jp-13', 'tw-01']),
        );

        await _open(tester);
        await tester.tap(_row('Tokyo'));
        await tester.pumpAndSettle();

        expect(state.values, <String>['kr-11', 'tw-01']);
        expect(find.text('Seoul, Taipei'), findsOneWidget);
      });

      testWidgets('says the placeholder while the set is empty', (WidgetTester tester) async {
        await _pumpSet(tester, const _SetHarness());

        // Once for real, and once more holding the trigger's width open.
        expect(find.text('Choose cities'), findsNWidgets(2));
      });

      testWidgets('keeps a value no option holds, and does not say it', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        final state = await _pumpSet(tester, const _SetHarness(values: <String>['xx-00', 'jp-13']));

        expect(tester.getSemantics(_trigger()).value, 'Tokyo');

        await _open(tester);
        await tester.tap(_row('Seoul'));
        await tester.pumpAndSettle();

        expect(state.values, <String>['xx-00', 'jp-13', 'kr-11']);
        expect(tester.getSemantics(_trigger()).value, 'Tokyo, Seoul');

        handle.dispose();
      });

      testWidgets('draws a label that is not a plain text in place', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSelect<String>.multiple(
              options: const <PlSelectOption<String>>[
                PlSelectOption<String>(
                  value: 'kr',
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[_Flag(), Text('South Korea')],
                  ),
                ),
                PlSelectOption<String>(value: 'pt', label: Text('Portugal')),
              ],
              value: const <String>['pt', 'kr'],
              // Room for the whole set, and no samples: a label cut off by
              // the ellipsis is not laid out at all.
              fullWidth: true,
              onChanged: (List<String> _) {},
            ),
            width: 600,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();

        // Built where the set is written, after the label chosen before it.
        expect(find.byType(_Flag), findsOneWidget);
        expect(find.text('South Korea'), findsOneWidget);
        expect(
          tester.getRect(find.byType(_Flag)).left,
          greaterThan(tester.getRect(find.textContaining('Portugal, ')).left),
        );
      });

      testWidgets('an unavailable row cannot be taken', (WidgetTester tester) async {
        final state = await _pumpSet(tester, const _SetHarness());

        await _open(tester);
        await tester.tap(_row('Singapore'));
        await tester.pumpAndSettle();

        expect(state.reported, isEmpty);
        expect(_row('Singapore'), findsOneWidget);
      });

      testWidgets('Enter and Space take the lit row on and off, and keep the list open', (
        WidgetTester tester,
      ) async {
        final state = await _pumpSet(tester, const _SetHarness());

        // With nothing chosen, the list opens on its first row.
        await _open(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(state.values, <String>['kr-11']);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        expect(state.values, <String>['kr-11', 'jp-13']);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        expect(state.values, <String>['kr-11']);
        expect(_row('Tokyo'), findsOneWidget);
      });

      testWidgets('leaves Space alone while the list is shut', (WidgetTester tester) async {
        final state = await _pumpSet(tester, const _SetHarness());

        Focus.of(tester.element(_trigger())).requestFocus();
        await tester.pump();

        expect(await tester.sendKeyEvent(LogicalKeyboardKey.space), isFalse);
        await tester.pumpAndSettle();

        expect(state.reported, isEmpty);
        expect(_row('Seoul'), findsNothing);
      });

      testWidgets('opens on the first chosen row down the list, not the first one chosen', (
        WidgetTester tester,
      ) async {
        final state = await _pumpSet(tester, const _SetHarness(values: <String>['tw-01', 'jp-13']));

        await _open(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(state.values, <String>['tw-01']);
      });

      testWidgets('Escape, a press outside and a press on the trigger close it', (
        WidgetTester tester,
      ) async {
        final state = await _pumpSet(tester, const _SetHarness());

        await _open(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(_row('Seoul'), findsNothing);

        await _open(tester);
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        expect(_row('Seoul'), findsNothing);

        // The open list lays a shield over the trigger, so the press lands on
        // the shield rather than on the chevron, and the shield closes it.
        await _open(tester);
        await tester.tap(_trigger(), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(_row('Seoul'), findsNothing);

        expect(state.reported, isEmpty);
      });

      testWidgets('a read-only set does not open', (WidgetTester tester) async {
        await _pumpSet(tester, const _SetHarness(values: <String>['kr-11'], readOnly: true));

        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsNothing);
      });

      testWidgets('nor does a disabled one', (WidgetTester tester) async {
        await _pumpSet(tester, const _SetHarness(values: <String>['kr-11'], disabled: true));

        await tester.tap(_trigger(), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsNothing);
      });

      testWidgets('holds its width whatever the set says', (WidgetTester tester) async {
        Future<double> widthHolding(List<String> values) async {
          await tester.pumpWidget(
            host(
              PlSelect<String>.multiple(
                options: _cities,
                value: values,
                onChanged: (List<String> _) {},
              ),
              overlay: true,
            ),
          );
          await tester.pumpAndSettle();

          return tester.getSize(find.byType(PlSelect<String>)).width;
        }

        final empty = await widthHolding(const <String>[]);

        expect(await widthHolding(const <String>['kr-11']), empty);
        expect(await widthHolding(const <String>['kr-11', 'jp-13', 'sg-01', 'tw-01']), empty);

        // The set is longer than any one label, so it is cut short inside the
        // trigger rather than widening it.
        expect(
          tester
              .renderObject<RenderParagraph>(find.text('Seoul, Tokyo, Singapore, Taipei'))
              .didExceedMaxLines,
          isTrue,
        );
      });

      testWidgets('still fills its container', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSelect<String>.multiple(
              options: _cities,
              value: const <String>['kr-11', 'jp-13', 'sg-01', 'tw-01'],
              fullWidth: true,
              onChanged: (List<String> _) {},
            ),
            width: 200,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.getSize(find.byType(PlSelect<String>)).width, 200);
        expect(
          tester
              .renderObject<RenderParagraph>(find.text('Seoul, Tokyo, Singapore, Taipei'))
              .didExceedMaxLines,
          isTrue,
        );
      });
    });

    group('closeOnSelect', () {
      testWidgets('closes a set after each press when it is on', (WidgetTester tester) async {
        final state = await _pumpSet(tester, const _SetHarness(closeOnSelect: true));

        await _open(tester);
        await tester.tap(_row('Seoul'));
        await tester.pumpAndSettle();

        expect(state.values, <String>['kr-11']);
        expect(_row('Seoul'), findsNothing);
        expect(holdsFocus(tester, find.byType(PlSelect<String>)), isTrue);

        await _open(tester);
        await tester.tap(_row('Tokyo'));
        await tester.pumpAndSettle();

        expect(state.values, <String>['kr-11', 'jp-13']);
      });

      testWidgets('keeps a single select open when it is off, moving the choice', (
        WidgetTester tester,
      ) async {
        final state = await _pump(tester, const _Harness(closeOnSelect: false));

        await _open(tester);
        await tester.tap(_row('Tokyo'));
        await tester.pumpAndSettle();

        expect(state.value, 'jp-13');
        expect(_row('Tokyo'), findsOneWidget);

        await tester.tap(_row('Taipei'));
        await tester.pumpAndSettle();

        expect(state.value, 'tw-01');

        // A single select never empties itself: the chosen row stays chosen.
        await tester.tap(_row('Taipei'));
        await tester.pumpAndSettle();

        expect(state.value, 'tw-01');
        expect(_row('Taipei'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(_row('Taipei'), findsNothing);
        expect(state.value, 'tw-01');
      });
    });

    group('open', () {
      /// A select whose caller holds `open`, and follows what it asks for
      /// unless [follows] says otherwise. Hands back what the select reported,
      /// and a way for the caller to flip `open` itself.
      Future<(List<bool>, VoidCallback)> pumpHeld(
        WidgetTester tester, {
        bool open = false,
        bool follows = true,
        bool multiple = false,
        bool readOnly = false,
      }) async {
        final List<bool> reported = <bool>[];
        bool held = open;
        late StateSetter rebuild;
        String? value = 'jp-13';
        List<String> values = <String>['jp-13'];

        await tester.pumpWidget(
          host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                rebuild = setState;

                void onOpenChanged(bool next) {
                  reported.add(next);

                  if (follows) {
                    setState(() => held = next);
                  }
                }

                return multiple
                    ? PlSelect<String>.multiple(
                        options: _cities,
                        value: values,
                        open: held,
                        onOpenChanged: onOpenChanged,
                        readOnly: readOnly,
                        onChanged: (List<String> next) => setState(() => values = next),
                      )
                    : PlSelect<String>(
                        options: _cities,
                        value: value,
                        open: held,
                        onOpenChanged: onOpenChanged,
                        readOnly: readOnly,
                        onChanged: (String? next) => setState(() => value = next),
                      );
              },
            ),
            width: 320,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();

        return (reported, () => rebuild(() => held = !held));
      }

      testWidgets('reports each opening and closing of a list it holds', (
        WidgetTester tester,
      ) async {
        final List<bool> reported = <bool>[];

        await tester.pumpWidget(
          host(
            PlSelect<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              onOpenChanged: reported.add,
            ),
            width: 320,
            overlay: true,
          ),
        );
        await _open(tester);

        expect(reported, <bool>[true]);

        await tester.tap(_row('Tokyo'));
        await tester.pumpAndSettle();

        expect(reported, <bool>[true, false]);
        expect(_row('Tokyo'), findsNothing);
      });

      testWidgets('starts open when its caller says so, on the chosen row, with the keys', (
        WidgetTester tester,
      ) async {
        await pumpHeld(tester, open: true);

        expect(_row('Tokyo'), findsOneWidget);

        // From Tokyo past Singapore, which cannot be taken, to Taipei.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(find.text('Taipei'), findsNWidgets(2));
        expect(_row('Taipei'), findsNothing);
      });

      testWidgets('opens and closes as its caller flips `open`', (WidgetTester tester) async {
        final (List<bool> reported, VoidCallback flip) = await pumpHeld(tester);

        flip();
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsOneWidget);
        expect(holdsFocus(tester, find.byType(PlSelect<String>)), isTrue);

        flip();
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsNothing);
        // The caller did both, so there was nothing to tell it.
        expect(reported, isEmpty);
      });

      testWidgets('stays open while its caller keeps `open` on, and says it was asked', (
        WidgetTester tester,
      ) async {
        final (List<bool> reported, _) = await pumpHeld(tester, open: true, follows: false);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(reported, <bool>[false]);
        expect(_row('Tokyo'), findsOneWidget);
      });

      testWidgets('asks to open on an arrow, and opens with the keys', (WidgetTester tester) async {
        final (List<bool> reported, _) = await pumpHeld(tester);

        Focus.of(tester.element(_trigger())).requestFocus();
        await tester.pump();

        expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown), isTrue);
        await tester.pumpAndSettle();

        expect(reported, <bool>[true]);
        expect(_row('Tokyo'), findsOneWidget);
        expect(holdsFocus(tester, find.byType(PlSelect<String>)), isTrue);
      });

      testWidgets('reports no close for a press that leaves a set open', (
        WidgetTester tester,
      ) async {
        final (List<bool> reported, _) = await pumpHeld(tester, multiple: true);

        await _open(tester);
        await tester.tap(_row('Seoul'));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        expect(reported, <bool>[true]);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(reported, <bool>[true, false]);
      });

      testWidgets('keeps a read-only select shut whatever `open` says, and reports nothing', (
        WidgetTester tester,
      ) async {
        final (List<bool> reported, _) = await pumpHeld(tester, open: true, readOnly: true);

        expect(_row('Tokyo'), findsNothing);

        await tester.tap(_trigger());
        await tester.pumpAndSettle();

        expect(_row('Tokyo'), findsNothing);
        expect(reported, isEmpty);
      });

      testWidgets('closes its own list when the fieldset round it is disabled, and says so', (
        WidgetTester tester,
      ) async {
        final List<bool> reported = <bool>[];

        Future<void> pumpLocked(bool locked) async {
          await tester.pumpWidget(
            host(
              PlFieldset(
                disabled: locked,
                children: <Widget>[
                  PlSelect<String>(
                    key: const ValueKey<String>('select'),
                    options: _cities,
                    value: null,
                    onChanged: (String? _) {},
                    onOpenChanged: reported.add,
                  ),
                ],
              ),
              width: 320,
              overlay: true,
            ),
          );
          await tester.pumpAndSettle();
        }

        await pumpLocked(false);
        await _open(tester);
        await pumpLocked(true);

        expect(_row('Tokyo'), findsNothing);
        expect(reported, <bool>[true, false]);

        await pumpLocked(false);

        expect(_row('Tokyo'), findsNothing);
      });

      for (final bool viaDisabled in <bool>[false, true]) {
        testWidgets(
          'closes its own list when it is ${viaDisabled ? 'disabled' : 'made read-only'}, '
          'and says so',
          (WidgetTester tester) async {
            final List<bool> reported = <bool>[];
            final List<String?> taken = <String?>[];

            Future<void> pumpLocked(bool locked) async {
              await tester.pumpWidget(
                host(
                  PlSelect<String>(
                    key: const ValueKey<String>('select'),
                    options: _cities,
                    value: null,
                    readOnly: locked && !viaDisabled,
                    disabled: locked && viaDisabled,
                    onChanged: taken.add,
                    onOpenChanged: reported.add,
                  ),
                  width: 320,
                  overlay: true,
                ),
              );
              await tester.pumpAndSettle();
            }

            await pumpLocked(false);
            await _open(tester);
            await pumpLocked(true);

            // Gone, rather than left up with rows that still take a value.
            expect(_row('Tokyo'), findsNothing);
            expect(reported, <bool>[true, false]);

            // And it stays shut as the lock lifts.
            await pumpLocked(false);

            expect(_row('Tokyo'), findsNothing);
            expect(reported, <bool>[true, false]);
            expect(taken, isEmpty);
          },
        );
      }
    });

    group('indicator', () {
      testWidgets('ticks the chosen row of a single select by default', (
        WidgetTester tester,
      ) async {
        await _pump(tester, const _Harness(value: 'jp-13'));
        await _open(tester);

        expect(_ticks(), findsOneWidget);
        expect(_boxes(tester), isEmpty);
        expect(_rings(tester), isEmpty);
        expect(_weightOf(tester, 'Tokyo'), FontWeight.w600);
      });

      testWidgets('boxes every row of a set by default, ticked once chosen', (
        WidgetTester tester,
      ) async {
        await _pumpSet(tester, const _SetHarness(values: <String>['jp-13']));
        await _open(tester);

        expect(_boxes(tester).map((PlassTickPainter box) => box.drawn), <double>[0, 1, 0, 0]);
        expect(_ticks(), findsNothing);
        expect(_rings(tester), isEmpty);
      });

      testWidgets('draws the tick on as a row is taken, and off as it is taken off', (
        WidgetTester tester,
      ) async {
        await _pumpSet(tester, const _SetHarness());
        await _open(tester);

        await tester.tap(_row('Seoul'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        final double partway = _boxes(tester).first.drawn;

        expect(partway, greaterThan(0));
        expect(partway, lessThan(1));

        await tester.pumpAndSettle();

        expect(_boxes(tester).first.drawn, 1);
      });

      testWidgets('rings every row of a single select with radio, filled once chosen', (
        WidgetTester tester,
      ) async {
        await _pump(tester, const _Harness(value: 'jp-13', indicator: PlSelectIndicator.radio));
        await _open(tester);

        expect(_rings(tester).map((BoxDecoration ring) => ring.gradient != null), <bool>[
          false,
          true,
          false,
          false,
        ]);
        expect(_ticks(), findsNothing);
        expect(_boxes(tester), isEmpty);
      });

      testWidgets('ticks the chosen rows of a set with check', (WidgetTester tester) async {
        await _pumpSet(
          tester,
          const _SetHarness(values: <String>['kr-11', 'tw-01'], indicator: PlSelectIndicator.check),
        );
        await _open(tester);

        expect(_ticks(), findsNWidgets(2));
        expect(_boxes(tester), isEmpty);
      });

      testWidgets('leaves the words of a row with a box or a ring as they are', (
        WidgetTester tester,
      ) async {
        await _pumpSet(tester, const _SetHarness(values: <String>['jp-13']));
        await _open(tester);

        expect(_weightOf(tester, 'Tokyo'), FontWeight.w400);
        expect(_weightOf(tester, 'Seoul'), FontWeight.w400);
      });

      test('refuses a box on a single select, and a ring on a set', () {
        for (final PlSelectIndicator indicator in PlSelectIndicator.values) {
          final Matcher single = indicator == PlSelectIndicator.checkbox
              ? throwsAssertionError
              : returnsNormally;
          final Matcher set = indicator == PlSelectIndicator.radio
              ? throwsAssertionError
              : returnsNormally;

          expect(
            () => PlSelect<String>(options: _cities, value: null, indicator: indicator),
            single,
            reason: indicator.name,
          );
          expect(
            () => PlSelect<String>.multiple(
              options: _cities,
              value: const <String>[],
              indicator: indicator,
            ),
            set,
            reason: indicator.name,
          );
        }
      });
    });

    group('accessibility of a set', () {
      testWidgets('says the chosen labels as the trigger\'s value, in the order chosen', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pumpSet(tester, const _SetHarness(values: <String>['tw-01', 'kr-11']));

        expect(
          tester.getSemantics(_trigger()),
          isSemantics(isButton: true, label: 'Cities', value: 'Taipei, Seoul'),
        );
        expect(semanticsNodeLabelled(tester, 'Taipei, Seoul'), isNull);

        handle.dispose();
      });

      testWidgets('and nothing for an empty set', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await _pumpSet(tester, const _SetHarness());

        expect(tester.getSemantics(_trigger()).value, isEmpty);

        handle.dispose();
      });

      testWidgets('meets each option once, chosen on its own rather than one of a group', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pumpSet(tester, const _SetHarness(values: <String>['kr-11', 'tw-01']));
        await _open(tester);

        // The boxes put nothing on the tree: no node of their own, and no tap.
        expect(semanticsLabelsWithAction(tester, SemanticsAction.tap), <String>[
          'Cities',
          'Seoul',
          'Tokyo',
          'Taipei',
        ]);

        for (final (String label, bool chosen) in <(String, bool)>[
          ('Seoul', true),
          ('Tokyo', false),
          ('Taipei', true),
        ]) {
          expect(
            semanticsNodeLabelled(tester, label),
            isSemantics(
              label: label,
              hasSelectedState: true,
              isSelected: chosen,
              isInMutuallyExclusiveGroup: false,
              hasTapAction: true,
            ),
            reason: label,
          );
        }

        handle.dispose();
      });

      testWidgets('keeps a ring out of the semantics of a single select', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, const _Harness(value: 'kr-11', indicator: PlSelectIndicator.radio));
        await _open(tester);

        expect(semanticsLabelsWithAction(tester, SemanticsAction.tap), <String>[
          'City',
          'Seoul',
          'Tokyo',
          'Taipei',
        ]);
        expect(
          semanticsNodeLabelled(tester, 'Seoul'),
          isSemantics(isSelected: true, isInMutuallyExclusiveGroup: true),
        );

        handle.dispose();
      });
    });

    group('the highlight\'s fill', () {
      testWidgets('washes the highlighted row in the family\'s hover tint', (
        WidgetTester tester,
      ) async {
        await _pump(tester, const _Harness());

        await tester.tap(_trigger());
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        final DecoratedBox fill = tester.widget<DecoratedBox>(
          find.ancestor(of: _row('Tokyo'), matching: find.byType(DecoratedBox)).first,
        );

        // The React row's `--p-soft-hover`, whether the pointer or the arrow
        // keys lit it.
        expect(
          (fill.decoration as BoxDecoration).color,
          PlassTheme.of(tester.element(_row('Tokyo'))).family(PlassColor.primary).softHover,
        );
      });
    });
  });
}
