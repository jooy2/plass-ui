import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import '../../support/host.dart';

void main() {
  group('PlSlider', () {
    group('rendering', () {
      testWidgets('draws one thumb per value', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSlider(values: const <double>[20, 60], onChanged: (List<double> _) {}),
            width: 300,
          ),
        );

        // One thumb per value: each is a `MouseRegion` with a grab cursor.
        expect(
          tester
              .widgetList<MouseRegion>(find.byType(MouseRegion))
              .where((MouseRegion region) => region.cursor == SystemMouseCursors.grab)
              .length,
          2,
        );
      });

      testWidgets('shows the value beside the label when asked', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const PlSlider(values: <double>[42], label: Text('Volume'), showValue: true),
            width: 300,
          ),
        );

        expect(find.text('Volume'), findsOneWidget);
        expect(find.text('42'), findsOneWidget);
      });

      testWidgets('formats the value when told how', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[42],
              showValue: true,
              formatValue: (List<double> values) => '${values.first.round()}%',
            ),
            width: 300,
          ),
        );

        expect(find.text('42%'), findsOneWidget);
      });
    });

    group('the rail', () {
      testWidgets('is the groove, and the run over it is the family gradient', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(host(const PlSlider(values: <double>[50]), width: 300));

        final painted = decorationsOf(tester, find.byType(PlSlider));

        expect(painted.any((BoxDecoration one) => one.color == PlassTokens.light().track), isTrue);
        expect(painted.any((BoxDecoration one) => one.gradient != null), isTrue);
      });

      testWidgets('starts a single value\'s run at the rail and ends it under the thumb', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(PlSlider(values: const <double>[20], onChanged: (List<double> _) {}), width: 300),
        );

        final run = _runOf(tester);

        expect(run.left, moreOrLessEquals(_railOf(tester).left));
        expect(run.right, moreOrLessEquals(_thumbCentres(tester).single));
      });

      testWidgets('runs a range from the centre of one thumb to the centre of the other', (
        WidgetTester tester,
      ) async {
        // Off the middle on both sides, where a run measured along the whole
        // rail would miss each thumb by a fraction of its size.
        await tester.pumpWidget(
          host(
            PlSlider(values: const <double>[20, 80], onChanged: (List<double> _) {}),
            width: 300,
          ),
        );

        final run = _runOf(tester);
        final centres = _thumbCentres(tester);

        expect(run.left, moreOrLessEquals(centres.first));
        expect(run.right, moreOrLessEquals(centres.last));
      });
    });

    group('dragging', () {
      testWidgets('moves the nearest thumb when the rail is pressed', (WidgetTester tester) async {
        List<double>? reported;
        await tester.pumpWidget(
          host(
            PlSlider(values: const <double>[0], onChanged: (List<double> next) => reported = next),
            width: 300,
          ),
        );

        final rail = tester.getRect(find.byType(PlSlider));
        await tester.tapAt(Offset(rail.center.dx, rail.center.dy));

        expect(reported!.first, closeTo(50, 2));
      });

      testWidgets('keeps the value when a thumb is pressed on its centre', (
        WidgetTester tester,
      ) async {
        for (final TextDirection direction in TextDirection.values) {
          for (final double value in <double>[0, 100]) {
            List<double>? reported;
            await tester.pumpWidget(
              host(
                Directionality(
                  textDirection: direction,
                  child: PlSlider(
                    values: <double>[value],
                    onChanged: (List<double> next) => reported = next,
                  ),
                ),
                width: 300,
              ),
            );
            await tester.pumpAndSettle();

            final thumb = find.byWidgetPredicate(
              (Widget widget) => widget is MouseRegion && widget.cursor == SystemMouseCursors.grab,
            );
            await tester.tapAt(tester.getCenter(thumb));

            expect(reported, <double>[value], reason: '$direction at $value');
          }
        }
      });

      testWidgets('does not move while disabled', (WidgetTester tester) async {
        List<double>? reported;
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[0],
              disabled: true,
              onChanged: (List<double> next) => reported = next,
            ),
            width: 300,
          ),
        );

        await tester.tapAt(tester.getCenter(find.byType(PlSlider)));
        expect(reported, isNull);
      });
    });

    group('the keyboard', () {
      testWidgets('moves a thumb by one step', (WidgetTester tester) async {
        List<double>? reported;
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[50],
              autofocus: true,
              onChanged: (List<double> next) => reported = next,
            ),
            width: 300,
          ),
        );
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        expect(reported!.first, 51);
      });

      testWidgets('takes the step it was given', (WidgetTester tester) async {
        List<double>? reported;
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[50],
              step: 10,
              autofocus: true,
              onChanged: (List<double> next) => reported = next,
            ),
            width: 300,
          ),
        );
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        expect(reported!.first, 40);
      });

      testWidgets('travels to the new value rather than jumping to it', (
        WidgetTester tester,
      ) async {
        double value = 50;

        await tester.pumpWidget(
          host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return PlSlider(
                  values: <double>[value],
                  autofocus: true,
                  onChanged: (List<double> next) => setState(() => value = next.first),
                );
              },
            ),
            width: 300,
          ),
        );
        await tester.pump();

        // The thumb is the last thing placed in the slider's stack, and what is
        // read here is the `Positioned` the implicit animation *built* rather
        // than the one it is heading for — so a value that jumped would read
        // its destination on the first frame.
        double thumb() {
          return tester
              .widgetList<Positioned>(
                find.descendant(of: find.byType(PlSlider), matching: find.byType(Positioned)),
              )
              .last
              .left!;
        }

        final double before = thumb();

        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pump();
        await tester.pump(PlassTokens.duration ~/ 2);

        final double halfway = thumb();

        await tester.pumpAndSettle();

        final double after = thumb();

        expect(halfway, greaterThan(before));
        expect(halfway, lessThan(after));
      });

      testWidgets('goes to the ends on Home and End', (WidgetTester tester) async {
        List<double>? reported;
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[50],
              autofocus: true,
              onChanged: (List<double> next) => reported = next,
            ),
            width: 300,
          ),
        );
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        expect(reported!.first, 0);
      });

      for (final NavigationMode mode in NavigationMode.values) {
        testWidgets('keeps an arrow that moves nothing only in traditional navigation, '
            '${mode.name}', (WidgetTester tester) async {
          await tester.pumpWidget(
            host(
              inNavigationMode(
                mode,
                PlSlider(values: const <double>[100], autofocus: true, onChanged: (_) {}),
              ),
              width: 300,
            ),
          );
          await tester.pump();

          expect(holdsFocus(tester, find.byType(PlSlider)), isTrue);

          // At the end of the rail. Under directional navigation the arrows are
          // the only way off the slider, so one that moves nothing goes on to
          // the focus system.
          final bool traditional = mode == NavigationMode.traditional;

          expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight), traditional);
          expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp), traditional);

          // An arrow that moves the thumb, and a key that is the slider's
          // alone, are kept in both.
          expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft), isTrue);
          expect(await tester.sendKeyEvent(LogicalKeyboardKey.end), isTrue);
        });

        testWidgets('reports nothing for a key that moves the thumb nowhere, ${mode.name}', (
          WidgetTester tester,
        ) async {
          final List<List<double>> changed = <List<double>>[];
          final List<List<double>> ended = <List<double>>[];

          await tester.pumpWidget(
            host(
              inNavigationMode(
                mode,
                PlSlider(
                  values: const <double>[100],
                  autofocus: true,
                  onChanged: changed.add,
                  onChangeEnd: ended.add,
                ),
              ),
              width: 300,
            ),
          );
          await tester.pump();

          // At the end of the rail, as Base UI's slider reports nothing there.
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.sendKeyEvent(LogicalKeyboardKey.end);

          expect(changed, isEmpty);
          expect(ended, isEmpty);
        });

        testWidgets('moves with the arrows across the rail only in traditional navigation, '
            '${mode.name}', (WidgetTester tester) async {
          for (final PlassOrientation orientation in PlassOrientation.values) {
            final bool vertical = orientation == PlassOrientation.vertical;
            double? reported;

            await tester.pumpWidget(
              host(
                inNavigationMode(
                  mode,
                  PlSlider(
                    key: ValueKey<PlassOrientation>(orientation),
                    values: const <double>[50],
                    orientation: orientation,
                    autofocus: true,
                    onChanged: (List<double> next) => reported = next.first,
                  ),
                ),
                width: 300,
                height: 300,
              ),
            );
            await tester.pump();

            expect(holdsFocus(tester, find.byType(PlSlider)), isTrue);

            // Under directional navigation the arrows across the rail are how
            // a remote moves on to the control beside it, so they go on to the
            // focus system with the thumb where it was, as Material's slider
            // leaves them.
            final bool traditional = mode == NavigationMode.traditional;
            final LogicalKeyboardKey across = vertical
                ? LogicalKeyboardKey.arrowRight
                : LogicalKeyboardKey.arrowUp;
            final LogicalKeyboardKey along = vertical
                ? LogicalKeyboardKey.arrowUp
                : LogicalKeyboardKey.arrowRight;

            expect(await tester.sendKeyEvent(across), traditional, reason: orientation.name);
            expect(reported, traditional ? 51 : isNull, reason: orientation.name);

            // The arrows along it move the thumb in both.
            reported = null;

            expect(await tester.sendKeyEvent(along), isTrue, reason: orientation.name);
            expect(reported, isNotNull, reason: orientation.name);
          }
        });
      }
    });

    group('a range', () {
      testWidgets('does not let the thumbs cross', (WidgetTester tester) async {
        List<double>? reported;
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[40, 60],
              autofocus: true,
              step: 100,
              onChanged: (List<double> next) => reported = next,
            ),
            width: 300,
          ),
        );
        await tester.pump();

        // A step of 100 would take the first thumb past the second.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        expect(reported!.first, 60);
      });
    });

    group('accessibility', () {
      testWidgets('is a slider with a value', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[42],
              semanticLabel: 'Volume',
              onChanged: (List<double> _) {},
            ),
            width: 300,
          ),
        );

        expect(
          semanticsOf(tester, find.byType(PlSlider)),
          isSemantics(isSlider: true, label: 'Volume', value: '42'),
        );

        handle.dispose();
      });

      testWidgets('says a semanticLabel in place of its label rather than before it', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[42],
              semanticLabel: 'Volume',
              label: const Text('Loudness'),
              onChanged: (List<double> _) {},
            ),
            width: 300,
          ),
        );

        expect(
          semanticsOf(tester, find.byType(PlSlider)),
          isSemantics(isSlider: true, label: 'Volume', value: '42'),
        );

        handle.dispose();
      });

      testWidgets('is moved a step by the adjust actions of a screen reader', (
        WidgetTester tester,
      ) async {
        List<double> values = <double>[42];

        await tester.pumpWidget(
          host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlSlider(
                values: values,
                semanticLabel: 'Volume',
                onChanged: (List<double> next) => setState(() => values = next),
              ),
            ),
            width: 300,
          ),
        );

        expect(
          semanticsOf(tester, find.byType(PlSlider)),
          isSemantics(
            isSlider: true,
            value: '42',
            increasedValue: '43',
            decreasedValue: '41',
            hasIncreaseAction: true,
            hasDecreaseAction: true,
          ),
        );

        tester.semantics.increase(find.semantics.byLabel('Volume'));
        await tester.pump();
        expect(values, <double>[43]);

        tester.semantics.decrease(find.semantics.byLabel('Volume'));
        await tester.pump();
        tester.semantics.decrease(find.semantics.byLabel('Volume'));
        await tester.pump();
        expect(values, <double>[41]);
      });

      testWidgets('reads a value in the decimals its step has', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[0.4],
              min: 0,
              max: 1,
              step: 0.1,
              semanticLabel: 'Opacity',
              onChanged: (List<double> _) {},
            ),
            width: 300,
          ),
        );

        expect(
          semanticsOf(tester, find.byType(PlSlider)),
          isSemantics(value: '0.4', increasedValue: '0.5', decreasedValue: '0.3'),
        );
      });

      testWidgets('reads a value in the caller’s words, a step either side included', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[40],
              semanticLabel: 'Opacity',
              semanticValue: (String formatted, double value, int index) => '$formatted%',
              onChanged: (List<double> _) {},
            ),
            width: 300,
          ),
        );

        expect(
          semanticsOf(tester, find.byType(PlSlider)),
          isSemantics(value: '40%', increasedValue: '41%', decreasedValue: '39%'),
        );
      });

      testWidgets('words each end of a range on its own', (WidgetTester tester) async {
        final List<(String, double, int)> asked = <(String, double, int)>[];

        await tester.pumpWidget(
          host(
            PlSlider(
              values: const <double>[20, 80],
              min: 0,
              max: 100,
              step: 0.5,
              semanticLabel: 'Price',
              semanticValue: (String formatted, double value, int index) {
                asked.add((formatted, value, index));

                return index == 0 ? 'from €$formatted' : 'to €$formatted';
              },
              onChanged: (List<double> _) {},
            ),
            width: 300,
          ),
        );

        final Iterable<SemanticsNode> ends = find.semantics
            .byAction(SemanticsAction.increase)
            .evaluate();

        expect(ends.map((SemanticsNode node) => node.value), <String>['from €20.0', 'to €80.0']);
        // The number is handed over as well as its text, for a caller who
        // words it in a way of their own.
        expect(asked, contains(('80.0', 80.0, 1)));
      });

      testWidgets('gives each end of a range its own slider to move', (WidgetTester tester) async {
        List<double> values = <double>[20, 80];

        await tester.pumpWidget(
          host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlSlider(
                values: values,
                semanticLabel: 'Price',
                onChanged: (List<double> next) => setState(() => values = next),
              ),
            ),
            width: 300,
          ),
        );

        final Iterable<SemanticsNode> ends = find.semantics
            .byAction(SemanticsAction.increase)
            .evaluate();

        expect(ends.map((SemanticsNode node) => node.value), <String>['20', '80']);

        tester.semantics.increase(find.semantics.byValue('80'));
        await tester.pump();
        expect(values, <double>[20, 81]);
      });
    });

    testWidgets('draws a range whose values are past the end of it', (WidgetTester tester) async {
      List<double>? reported;

      // A saved filter, on a price range that has since come down.
      await tester.pumpWidget(
        host(
          PlSlider(
            values: const <double>[120, 200],
            autofocus: true,
            onChanged: (List<double> next) => reported = next,
          ),
          width: 300,
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(reported!.first, lessThanOrEqualTo(100));
    });
  });
}

/// The filled run: the rectangle on the family gradient. A thumb is on the same
/// gradient, but it is a circle.
Rect _runOf(WidgetTester tester) {
  return tester.getRect(
    find.byWidgetPredicate(
      (Widget widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.rectangle &&
          (widget.decoration as BoxDecoration).gradient != null,
    ),
  );
}

/// The groove the run is drawn over.
Rect _railOf(WidgetTester tester) {
  return tester.getRect(
    find.byWidgetPredicate(
      (Widget widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == PlassTokens.light().track,
    ),
  );
}

/// Where each thumb's centre sits along the rail, in order.
List<double> _thumbCentres(WidgetTester tester) {
  final thumbs = find.byWidgetPredicate(
    (Widget widget) => widget is MouseRegion && widget.cursor == SystemMouseCursors.grab,
  );

  return <double>[
    for (var index = 0; index < thumbs.evaluate().length; index += 1)
      tester.getCenter(thumbs.at(index)).dx,
  ]..sort();
}
