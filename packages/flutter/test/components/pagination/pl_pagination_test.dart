import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import '../../support/host.dart';

/// The page numbers the row is showing, in order.
List<String> pagesOf(WidgetTester tester) {
  return tester
      .widgetList<Text>(find.descendant(of: find.byType(PlPagination), matching: find.byType(Text)))
      .map((Text text) => text.data!)
      .toList();
}

void main() {
  group('PlPagination', () {
    group('the window', () {
      testWidgets('shows every page while they all fit', (WidgetTester tester) async {
        await tester.pumpWidget(host(const PlPagination(count: 5, page: 1), width: 640));

        expect(pagesOf(tester), <String>['1', '2', '3', '4', '5']);
      });

      testWidgets('folds the middle away and keeps the row one length', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(host(const PlPagination(count: 20, page: 1), width: 640));
        final atStart = pagesOf(tester);

        await tester.pumpWidget(host(const PlPagination(count: 20, page: 10), width: 640));
        final inMiddle = pagesOf(tester);

        expect(atStart, <String>['1', '2', '3', '4', '5', '20']);
        expect(inMiddle, <String>['1', '9', '10', '11', '20']);
      });

      testWidgets('fills a one-page gap with the page rather than an ellipsis', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(host(const PlPagination(count: 7, page: 4), width: 640));

        // `1 2 3 4 5 6 7` — nothing is hidden, so nothing is folded.
        expect(pagesOf(tester), <String>['1', '2', '3', '4', '5', '6', '7']);
      });

      testWidgets('draws nothing at all for one page', (WidgetTester tester) async {
        await tester.pumpWidget(host(const PlPagination(count: 1, page: 1), width: 640));

        expect(find.byType(PlButton), findsNothing);
      });
    });

    group('the steppers', () {
      testWidgets('shows the arrows and not the edges by default', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(host(const PlPagination(count: 9, page: 5), width: 640));

        expect(find.bySemanticsLabel('Previous page'), findsOneWidget);
        expect(find.bySemanticsLabel('First page'), findsNothing);
        handle.dispose();
      });

      testWidgets('leaves the arrows out when told to, and keeps the pages', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          host(const PlPagination(count: 9, page: 5, showArrows: false), width: 640),
        );

        expect(find.bySemanticsLabel('Previous page'), findsNothing);
        expect(find.bySemanticsLabel('Next page'), findsNothing);
        expect(find.bySemanticsLabel('Page 5'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('shows the edges when asked', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(const PlPagination(count: 9, page: 5, showEdges: true), width: 640),
        );

        expect(find.bySemanticsLabel('First page'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('goes back and forward a page', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        int? went;
        await tester.pumpWidget(
          host(
            PlPagination(count: 9, page: 5, onPageChanged: (int next) => went = next),
            width: 640,
          ),
        );

        await tester.tap(find.bySemanticsLabel('Next page'));
        expect(went, 6);
        handle.dispose();
      });

      testWidgets('is inert at the end of the row', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        int? went;
        await tester.pumpWidget(
          host(
            PlPagination(count: 9, page: 9, onPageChanged: (int next) => went = next),
            width: 640,
          ),
        );

        await tester.tap(find.bySemanticsLabel('Next page'));
        expect(went, isNull);
        handle.dispose();
      });
    });

    group('choosing a page', () {
      testWidgets('reports the number that was pressed', (WidgetTester tester) async {
        int? went;
        await tester.pumpWidget(
          host(
            PlPagination(count: 9, page: 1, onPageChanged: (int next) => went = next),
            width: 640,
          ),
        );

        await tester.tap(find.text('3'));
        expect(went, 3);
      });

      testWidgets('does not report the page it is already on', (WidgetTester tester) async {
        int? went;
        await tester.pumpWidget(
          host(
            PlPagination(count: 9, page: 3, onPageChanged: (int next) => went = next),
            width: 640,
          ),
        );

        await tester.tap(find.text('3'));
        expect(went, isNull);
      });

      testWidgets('stays on its page until the owner moves it', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        final asked = <int>[];
        Widget row(int page) =>
            host(PlPagination(count: 9, page: page, onPageChanged: asked.add), width: 640);
        bool current(String label) =>
            tester.getSemantics(find.bySemanticsLabel(label)).flagsCollection.isSelected ==
            Tristate.isTrue;

        await tester.pumpWidget(row(3));
        await tester.tap(find.text('4'));
        await tester.pumpAndSettle();

        // The press is a question, and nobody has answered it yet.
        expect(asked, <int>[4]);
        expect(current('Page 3'), isTrue);
        expect(current('Page 4'), isFalse);

        await tester.pumpWidget(row(4));
        await tester.pumpAndSettle();

        expect(current('Page 3'), isFalse);
        expect(current('Page 4'), isTrue);
        handle.dispose();
      });
    });

    group('a disabled row', () {
      testWidgets('answers no page and no stepper', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        final asked = <int>[];

        await tester.pumpWidget(
          host(
            PlPagination(
              count: 9,
              page: 5,
              showEdges: true,
              disabled: true,
              onPageChanged: asked.add,
            ),
            width: 640,
          ),
        );

        for (final String label in <String>[
          'First page',
          'Previous page',
          'Page 4',
          'Next page',
          'Last page',
        ]) {
          final Finder button = find.bySemanticsLabel(label);

          expect(tester.getSemantics(button).flagsCollection.isEnabled, Tristate.isFalse);
          await tester.tap(button, warnIfMissed: false);
        }

        await tester.pumpAndSettle();

        expect(asked, isEmpty);
        handle.dispose();
      });
    });

    group('accessibility', () {
      testWidgets('names the row and every page in it', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(host(const PlPagination(count: 9, page: 3), width: 640));

        expect(find.bySemanticsLabel('Pagination'), findsOneWidget);
        expect(find.bySemanticsLabel('Page 3'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('marks the page it is on, and no other', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(host(const PlPagination(count: 9, page: 3), width: 640));

        // A reader moving along the row hears which page is the current one, as
        // `aria-current` says on the web, rather than a row of the same buttons.
        expect(
          tester.getSemantics(find.bySemanticsLabel('Page 3')),
          isSemantics(isButton: true, isSelected: true),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Page 4')),
          isSemantics(isButton: true, isSelected: false),
        );
        handle.dispose();
      });

      testWidgets('leaves the ellipsis out of what is read', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(host(const PlPagination(count: 20, page: 10), width: 640));

        expect(find.bySemanticsLabel('…'), findsNothing);
        handle.dispose();
      });
    });

    testWidgets('claims the navigation landmark', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();

      await tester.pumpWidget(host(const PlPagination(count: 9, page: 5), width: 640));

      expect(
        semanticsOf(tester, find.byType(PlPagination)).getSemanticsData().role,
        SemanticsRole.navigation,
      );

      handle.dispose();
    });
  });
}
