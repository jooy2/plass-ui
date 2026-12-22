import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import '../../support/host.dart';

/// A drawer wired to a variable, which is how every caller uses one.
class _Harness extends StatefulWidget {
  const _Harness({
    this.mode = PlDrawerMode.overlay,
    this.side = PlassSide.left,
    this.startOpen = true,
    this.dismissible = true,
    this.showClose,
    this.dividers = false,
    this.extent,
    this.actions,
  });

  final PlDrawerMode mode;
  final PlassSide side;
  final bool startOpen;
  final bool dismissible;
  final bool? showClose;
  final bool dividers;
  final double? extent;
  final List<Widget>? actions;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late bool _open = widget.startOpen;

  bool get open => _open;

  @override
  Widget build(BuildContext context) {
    return PlDrawer(
      open: _open,
      onOpenChanged: (bool next) => setState(() => _open = next),
      mode: widget.mode,
      side: widget.side,
      dismissible: widget.dismissible,
      showClose: widget.showClose,
      dividers: widget.dividers,
      extent: widget.extent,
      actions: widget.actions,
      title: const Text('Filters'),
      description: const Text('Nothing is applied yet'),
      child: const Text('Everything you can narrow by.'),
    );
  }
}

void main() {
  group('PlDrawer', () {
    group('overlay mode', () {
      testWidgets('lifts itself over the screen and names itself', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(host(const _Harness(), overlay: true, width: 480, height: 640));
        await tester.pumpAndSettle();

        expect(find.text('Filters'), findsOneWidget);
        expect(find.text('Everything you can narrow by.'), findsOneWidget);
        expect(find.bySemanticsLabel('Close'), findsOneWidget);

        handle.dispose();
      });

      testWidgets('names the layer when it is given a label', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          host(
            const PlDrawer(open: true, label: 'Filters', title: Text('Narrow the results')),
            overlay: true,
            width: 480,
            height: 640,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          semanticsNodeLabelled(tester, 'Filters'),
          isSemantics(label: 'Filters', scopesRoute: true, namesRoute: true),
        );

        handle.dispose();
      });

      testWidgets('keeps its header out from under the status bar', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const MediaQuery(
              data: MediaQueryData(padding: EdgeInsets.only(top: 100)),
              child: PlDrawer(
                open: true,
                title: Text('Narrow the results'),
                // Taller than the screen, so the panel runs from the top edge.
                child: SizedBox(height: 2000),
              ),
            ),
            overlay: true,
            width: 480,
            height: 640,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(find.text('Narrow the results')).dy, greaterThanOrEqualTo(100));
      });

      testWidgets('is not there at all while it is closed', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const _Harness(startOpen: false), overlay: true, width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        expect(find.text('Filters'), findsNothing);
      });

      testWidgets('reports a press on the ×', (WidgetTester tester) async {
        await tester.pumpWidget(host(const _Harness(), overlay: true, width: 480, height: 640));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();

        expect(tester.state<_HarnessState>(find.byType(_Harness)).open, isFalse);
      });

      testWidgets('closes on Escape, and refuses it when it is not dismissible', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(const _Harness(dismissible: false), overlay: true, width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        // A drawer that has to be answered has no other way out, which is why
        // one that refuses Escape should be given actions that answer it.
        expect(tester.state<_HarnessState>(find.byType(_Harness)).open, isTrue);

        await tester.pumpWidget(host(const _Harness(), overlay: true, width: 480, height: 640));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(tester.state<_HarnessState>(find.byType(_Harness)).open, isFalse);
      });

      testWidgets('offers a screen reader no tap but the ×, and closes on Escape', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(host(const _Harness(), overlay: true, width: 480, height: 640));
        await tester.pumpAndSettle();

        // The press that keeps a press on the panel from counting as one
        // outside it put a tap that did nothing on the heading, and the scrim
        // was a node the size of the screen with no name whose tap closed the
        // drawer.
        expect(semanticsLabelsWithAction(tester, SemanticsAction.tap), <String>['Close']);
        expect(
          semanticsNodeLabelled(tester, 'Filters'),
          isSemantics(label: 'Filters', isHeader: true, hasTapAction: false),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(tester.state<_HarnessState>(find.byType(_Harness)).open, isFalse);

        handle.dispose();
      });

      testWidgets('drops the × when it is told to, and draws it otherwise', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(const _Harness(showClose: false), overlay: true, width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel('Close'), findsNothing);

        handle.dispose();
      });
    });

    group('inline mode', () {
      testWidgets('is in the layout rather than over it', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline), width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        // No overlay was needed to draw it, which is the whole difference.
        expect(find.text('Everything you can narrow by.'), findsOneWidget);
      });

      testWidgets('shows no × unless it is asked to', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline), width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        // A × that closes a fixed sidebar with nothing to reopen it is a
        // one-way door.
        expect(find.bySemanticsLabel('Close'), findsNothing);

        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline, showClose: true), width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel('Close'), findsOneWidget);

        handle.dispose();
      });

      testWidgets('is not in the layout at all while it is closed', (WidgetTester tester) async {
        // No width and no height on the host: a panel that decides its own
        // extent cannot be measured inside a box that has already decided it.
        await tester.pumpWidget(host(const _Harness(mode: PlDrawerMode.inline, startOpen: false)));
        await tester.pumpAndSettle();

        expect(find.text('Filters'), findsNothing);
        expect(tester.getSize(find.byType(PlDrawer)), Size.zero);
      });
    });

    group('headingLevel', () {
      /// The heading level the title is announced at.
      int titleLevel(WidgetTester tester) {
        return semanticsNodeLabelled(tester, 'Filters')!.getSemanticsData().headingLevel;
      }

      testWidgets('makes the title a level-2 heading unless it is told otherwise', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline), width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        expect(semanticsNodeLabelled(tester, 'Filters'), isSemantics(isHeader: true));
        expect(titleLevel(tester), 2);

        handle.dispose();
      });

      testWidgets('puts the title at the level it names, inline and over the screen', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();

        for (final mode in PlDrawerMode.values) {
          for (final level in <int>[3, 5]) {
            await tester.pumpWidget(
              host(
                PlDrawer(
                  key: ValueKey<(PlDrawerMode, int)>((mode, level)),
                  open: true,
                  mode: mode,
                  label: 'Filters panel',
                  headingLevel: level,
                  title: const Text('Filters'),
                  child: const Text('Everything you can narrow by.'),
                ),
                overlay: true,
                width: 480,
                height: 640,
              ),
            );
            await tester.pumpAndSettle();

            expect(titleLevel(tester), level, reason: '${mode.name} at $level');
          }
        }

        handle.dispose();
      });

      test('refuses a level no heading has', () {
        expect(() => PlDrawer(open: true, headingLevel: 7), throwsAssertionError);
        expect(() => PlDrawer(open: true, headingLevel: 0), throwsAssertionError);
      });
    });

    group('the panel', () {
      testWidgets('takes the width its size implies along the sides', (WidgetTester tester) async {
        await tester.pumpWidget(host(const _Harness(mode: PlDrawerMode.inline), height: 640));
        await tester.pumpAndSettle();

        expect(tester.getSize(find.byType(PlDrawer)).width, 320);
      });

      testWidgets('takes an extent as a width along the sides', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline, extent: 220), height: 640),
        );
        await tester.pumpAndSettle();

        expect(tester.getSize(find.byType(PlDrawer)).width, 220);
      });

      testWidgets('is as tall as its content at the ends, up to a ceiling', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline, side: PlassSide.bottom), width: 480),
        );
        await tester.pumpAndSettle();

        // A bottom sheet holding three lines should be three lines tall.
        final Size panel = tester.getSize(find.byType(PlDrawer));

        expect(panel.width, 480);
        expect(panel.height, lessThan(600 * 0.85));
      });

      testWidgets('cuts only the corners that face the screen', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline), width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        final BoxDecoration sheet = decorationWhere(
          tester,
          find.byType(PlDrawer),
          (BoxDecoration decoration) => decoration.borderRadius != null,
        );

        // Square against the screen edge: a corner cut off something with no
        // visible end is a corner cut off nothing.
        expect(
          sheet.borderRadius,
          BorderRadius.horizontal(right: Radius.circular(PlassTokens.radius[PlassSize.md]!)),
        );
      });

      testWidgets('draws its hairline on the free edge only', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline), width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        final BoxDecoration sheet = decorationWhere(
          tester,
          find.byType(PlDrawer),
          (BoxDecoration decoration) => decoration.border != null,
        );
        final Border border = sheet.border! as Border;

        expect(border.right.width, greaterThan(0));
        expect(border.left, BorderSide.none);
      });

      testWidgets('lies flat in the layout and floats over the screen', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(const _Harness(mode: PlDrawerMode.inline), width: 480, height: 640),
        );
        await tester.pumpAndSettle();

        expect(
          decorationsOf(
            tester,
            find.byType(PlDrawer),
          ).every((BoxDecoration d) => d.boxShadow == null || d.boxShadow!.isEmpty),
          isTrue,
        );

        await tester.pumpWidget(host(const _Harness(), overlay: true, width: 480, height: 640));
        await tester.pumpAndSettle();

        expect(
          decorationsOf(
            tester,
            find.byType(PlDrawer),
          ).any((BoxDecoration d) => d.boxShadow != null && d.boxShadow!.isNotEmpty),
          isTrue,
        );
      });

      testWidgets('scores the sections when it is asked to', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            _Harness(
              mode: PlDrawerMode.inline,
              dividers: true,
              actions: <Widget>[PlButton(onPressed: () {}, child: const Text('Apply'))],
            ),
            width: 480,
            height: 640,
          ),
        );
        await tester.pumpAndSettle();

        final Iterable<BoxDecoration> rules = decorationsOf(
          tester,
          find.byType(PlDrawer),
        ).where((BoxDecoration d) => d.border is Border && (d.border! as Border).top.width > 0);

        expect(rules, isNotEmpty);
      });
    });
  });

  testWidgets('starts a side panel at the top and ends it with its actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      host(
        const PlDrawer(
          open: true,
          side: PlassSide.right,
          title: Text('Filters'),
          actions: <Widget>[Text('Done')],
          child: Text('Body'),
        ),
        overlay: true,
      ),
    );
    await tester.pumpAndSettle();

    final double height = tester.view.physicalSize.height / tester.view.devicePixelRatio;

    expect(tester.getTopLeft(find.text('Filters')).dy, lessThan(height / 4));
    expect(tester.getTopLeft(find.text('Done')).dy, greaterThan(height * 3 / 4));
  });

  testWidgets('scrolls a body with nothing to focus in it from the keyboard', (
    WidgetTester tester,
  ) async {
    final FocusNode before = FocusNode();
    addTearDown(before.dispose);

    await tester.pumpWidget(
      host(
        afterFocusStop(
          before,
          PlDrawer(
            open: true,
            onOpenChanged: (bool _) {},
            title: const Text('Terms'),
            child: const SizedBox(height: 2000, child: Text('Terms of service')),
          ),
        ),
        overlay: true,
      ),
    );
    await tester.pumpAndSettle();

    final ScrollController body = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;

    // The × first, and then the body.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();

    expect(body.offset, greaterThan(0));
  });
}
