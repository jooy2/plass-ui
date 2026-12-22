import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import '../../support/host.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  // No height on the host: the widget's own bound is what is under test, and a
  // tight constraint from outside would answer for it.
  await tester.pumpWidget(host(child, width: 300));
  await tester.pumpAndSettle();
}

/// Tall and wide content, so there is always something to scroll either way.
Widget _long() => const SizedBox(height: 900, width: 900, child: Text('Long'));

List<SingleChildScrollView> _views(WidgetTester tester) {
  return tester.widgetList<SingleChildScrollView>(find.byType(SingleChildScrollView)).toList();
}

List<RawScrollbar> _bars(WidgetTester tester) {
  return tester.widgetList<RawScrollbar>(find.byType(RawScrollbar)).toList();
}

void main() {
  group('PlScrollArea', () {
    group('the box', () {
      testWidgets('holds itself to the height it was given', (WidgetTester tester) async {
        await _pump(tester, PlScrollArea(height: 200, child: _long()));

        expect(tester.getSize(find.byType(PlScrollArea)).height, 200);
      });

      testWidgets('stops growing at a maximum without insisting on it', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          const PlScrollArea(maxHeight: 200, child: SizedBox(height: 60, child: Text('Short'))),
        );

        // Short content keeps its own height; the bound is a ceiling rather
        // than a size.
        expect(tester.getSize(find.byType(PlScrollArea)).height, 60);
      });

      testWidgets('scrolls what it was given', (WidgetTester tester) async {
        await _pump(tester, PlScrollArea(height: 200, child: _long()));

        final ScrollController controller = _views(tester).first.controller!;

        controller.jumpTo(120);
        await tester.pump();

        expect(controller.offset, 120);
      });

      testWidgets('clips to the house radius', (WidgetTester tester) async {
        await _pump(tester, PlScrollArea(height: 200, child: _long()));

        expect(find.byType(ClipRRect), findsWidgets);
      });
    });

    group('orientation', () {
      testWidgets('scrolls down the page by default', (WidgetTester tester) async {
        await _pump(tester, PlScrollArea(height: 200, child: _long()));

        expect(_views(tester).length, 1);
        expect(_views(tester).single.scrollDirection, Axis.vertical);
      });

      testWidgets('scrolls along the row when it was told to', (WidgetTester tester) async {
        await _pump(
          tester,
          PlScrollArea(orientation: PlScrollAreaAxis.horizontal, width: 200, child: _long()),
        );

        expect(_views(tester).length, 1);
        expect(_views(tester).single.scrollDirection, Axis.horizontal);
      });

      testWidgets('takes both axes, one scrollable inside the other', (WidgetTester tester) async {
        await _pump(
          tester,
          PlScrollArea(orientation: PlScrollAreaAxis.both, height: 200, width: 200, child: _long()),
        );

        expect(_views(tester).map((SingleChildScrollView view) => view.scrollDirection), <Axis>[
          Axis.vertical,
          Axis.horizontal,
        ]);
        expect(_bars(tester).length, 2);
      });
    });

    group('the scrollbars', () {
      testWidgets('are out of the way until the pointer arrives', (WidgetTester tester) async {
        await _pump(tester, PlScrollArea(height: 200, child: _long()));

        expect(_bars(tester).single.thumbVisibility, false);

        final TestGesture pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await pointer.addPointer(location: tester.getCenter(find.byType(PlScrollArea)));
        addTearDown(pointer.removePointer);
        await tester.pumpAndSettle();

        expect(_bars(tester).single.thumbVisibility, true);
      });

      testWidgets('are held open when they were asked to be', (WidgetTester tester) async {
        await _pump(
          tester,
          PlScrollArea(height: 200, scrollbars: PlScrollbars.always, child: _long()),
        );

        expect(_bars(tester).single.thumbVisibility, true);
      });

      testWidgets('are cut in the same neutral ink a rail is', (WidgetTester tester) async {
        await _pump(tester, PlScrollArea(height: 200, child: _long()));

        expect(
          _bars(tester).single.thumbColor,
          PlassTheme.of(tester.element(find.byType(PlScrollArea))).track,
        );
      });
    });

    group('the keyboard', () {
      testWidgets('takes the focus and scrolls while there is somewhere to go', (
        WidgetTester tester,
      ) async {
        final before = FocusNode();
        addTearDown(before.dispose);
        await _pump(tester, afterFocusStop(before, PlScrollArea(height: 200, child: _long())));

        before.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();

        expect(before.hasFocus, isFalse);

        final controller = _views(tester).single.controller!;

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(controller.offset, 40);

        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pumpAndSettle();
        expect(controller.offset, controller.position.maxScrollExtent);

        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        expect(controller.offset, 0);
      });

      testWidgets('is no tab stop while everything fits', (WidgetTester tester) async {
        final before = FocusNode();
        addTearDown(before.dispose);
        await _pump(
          tester,
          afterFocusStop(
            before,
            const PlScrollArea(height: 200, child: SizedBox(height: 50, child: Text('Short'))),
          ),
        );

        before.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();

        expect(tester.binding.focusManager.primaryFocus?.debugLabel, isNot('PlassKeyboardScroll'));
      });

      for (final NavigationMode mode in NavigationMode.values) {
        testWidgets('keeps an arrow at the end of the view only in traditional navigation, '
            '${mode.name}', (WidgetTester tester) async {
          final before = FocusNode(debugLabel: 'before');
          addTearDown(before.dispose);
          await _pump(
            tester,
            inNavigationMode(
              mode,
              afterFocusStop(before, PlScrollArea(height: 200, child: _long())),
            ),
          );

          before.requestFocus();
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();

          expect(before.hasFocus, isFalse);

          final controller = _views(tester).single.controller!;

          // The arrows scroll the view in both while it has somewhere to go.
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          expect(controller.offset, 0);
          expect(before.hasFocus, isFalse);

          // At the top. Under directional navigation the arrows are the only
          // way off the view, so the one that moves nothing goes on to the stop
          // above it.
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          expect(controller.offset, 0);
          expect(before.hasPrimaryFocus, mode == NavigationMode.directional);
        });
      }
    });

    group('the keyboard, from a control inside it', () {
      for (final NavigationMode mode in NavigationMode.values) {
        testWidgets('scrolls with the arrows only in traditional navigation, ${mode.name}', (
          WidgetTester tester,
        ) async {
          final top = FocusNode(debugLabel: 'top');
          final bottom = FocusNode(debugLabel: 'bottom');
          final before = FocusNode(debugLabel: 'before');
          addTearDown(top.dispose);
          addTearDown(bottom.dispose);
          addTearDown(before.dispose);

          // Two controls, one at each end of content far taller than the box.
          await _pump(
            tester,
            inNavigationMode(
              mode,
              afterFocusStop(
                before,
                PlScrollArea(
                  height: 200,
                  child: Column(
                    children: <Widget>[
                      Focus(focusNode: top, child: const SizedBox(height: 40, width: 200)),
                      const SizedBox(height: 800),
                      Focus(focusNode: bottom, child: const SizedBox(height: 40, width: 200)),
                    ],
                  ),
                ),
              ),
            ),
          );

          final controller = _views(tester).single.controller!;

          top.requestFocus();
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();

          if (mode == NavigationMode.traditional) {
            // As a browser does: the arrow scrolls the box a line, and the
            // focus stays where it was.
            expect(top.hasPrimaryFocus, isTrue);
            expect(controller.offset, 40);
          } else {
            // The arrow is how the focus moves on a remote. It goes to the
            // control below, which is scrolled into view, rather than the box
            // scrolling a line a press to its end first.
            expect(bottom.hasPrimaryFocus, isTrue);
            expect(controller.offset, controller.position.maxScrollExtent);
          }
        });
      }
    });

    group('semantics', () {
      testWidgets('is named when it was given a name', (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();

        await _pump(tester, PlScrollArea(height: 200, label: 'Release notes', child: _long()));

        expect(find.bySemanticsLabel('Release notes'), findsOneWidget);

        handle.dispose();
      });
    });

    testWidgets('leaves the caret its keys in a field inside it', (WidgetTester tester) async {
      final TextEditingController text = TextEditingController(text: 'one\ntwo\nthree');
      addTearDown(text.dispose);

      await tester.pumpWidget(
        host(
          // The keys a `WidgetsApp` gives a field.
          DefaultTextEditingShortcuts(
            child: PlScrollArea(
              height: 200,
              child: Column(
                children: <Widget>[
                  PlTextField(controller: text, multiline: true, rows: 4, autofocus: true),
                  const SizedBox(height: 900),
                ],
              ),
            ),
          ),
          width: 300,
          overlay: true,
        ),
      );
      await tester.pumpAndSettle();
      text.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      // Down a line of the text rather than down a line of the box.
      expect(text.selection.baseOffset, 5);
      expect(_views(tester).first.controller!.offset, 0);
    });
  });
}
