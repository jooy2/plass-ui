import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import 'package:plass_ui/src/internal/icons.dart';

import '../../support/host.dart';

Finder _glyph(PlassGlyphShape shape) =>
    find.byWidgetPredicate((Widget widget) => widget is PlassGlyph && widget.shape == shape);

/// How lit the first of the three typing dots is drawn.
double _lit(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(find.byType(DecoratedBox))
    .map((DecoratedBox box) => box.decoration)
    .whereType<BoxDecoration>()
    .firstWhere((BoxDecoration decoration) => decoration.shape == BoxShape.circle)
    .color!
    .a;

void main() {
  group('PlChatBubble', () {
    group('shapes', () {
      testWidgets('is the message and nothing else by default', (WidgetTester tester) async {
        await tester.pumpWidget(host(const PlChatBubble(child: Text('On my way.')), width: 400));

        expect(find.text('On my way.'), findsOneWidget);
        expect(find.byType(PlassGlyph), findsNothing);
      });

      testWidgets('draws the name and the time above it', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const PlChatBubble(name: Text('Ada'), time: Text('09:12'), child: Text('On my way.')),
            width: 400,
          ),
        );

        expect(
          tester.getTopLeft(find.text('Ada')).dy,
          lessThan(tester.getTopLeft(find.text('On my way.')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Ada')).dx,
          lessThan(tester.getTopLeft(find.text('09:12')).dx),
        );
      });

      testWidgets('cuts the corner nearest the speaker', (WidgetTester tester) async {
        await tester.pumpWidget(host(const PlChatBubble(child: Text('Hello')), width: 400));

        final start =
            decorationWhere(
                  tester,
                  find.byType(PlChatBubble),
                  (BoxDecoration decoration) => decoration.borderRadius != null,
                ).borderRadius!
                as BorderRadius;

        expect(start.topLeft.x, lessThan(start.topRight.x));
        expect(start.bottomLeft, start.bottomRight);
      });

      testWidgets('and the other one for the reader’s own message', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlChatBubble(side: PlChatBubbleSide.end, child: Text('Hello')), width: 400),
        );

        final end =
            decorationWhere(
                  tester,
                  find.byType(PlChatBubble),
                  (BoxDecoration decoration) => decoration.borderRadius != null,
                ).borderRadius!
                as BorderRadius;

        expect(end.topRight.x, lessThan(end.topLeft.x));
      });

      testWidgets('a solid bubble is the gradient with its own ink', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlChatBubble(variant: PlassVariant.solid, child: Text('Mine')), width: 400),
        );

        final family = PlassTokens.light().family(PlassColor.primary);
        final sheet = decorationWhere(
          tester,
          find.byType(PlChatBubble),
          (BoxDecoration decoration) => decoration.gradient != null,
        );

        expect((sheet.gradient! as LinearGradient).colors.first, family.solid);
        expect(styleOf(tester, 'Mine').color, family.onSolid);
      });

      testWidgets('the reader’s own message runs from the other end', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const PlChatBubble(
              side: PlChatBubbleSide.end,
              avatar: SizedBox(width: 24, height: 24, child: Text('A')),
              child: Text('Mine'),
            ),
            width: 400,
          ),
        );

        expect(
          tester.getCenter(find.text('A')).dx,
          greaterThan(tester.getCenter(find.text('Mine')).dx),
        );
      });
    });

    group('status', () {
      testWidgets('draws nothing without one', (WidgetTester tester) async {
        await tester.pumpWidget(host(const PlChatBubble(child: Text('Hi')), width: 400));

        expect(_glyph(PlassGlyphShape.check), findsNothing);
      });

      testWidgets('one mark per step, and the double tick for two of them', (
        WidgetTester tester,
      ) async {
        for (final (PlChatBubbleStatus status, PlassGlyphShape shape)
            in <(PlChatBubbleStatus, PlassGlyphShape)>[
              (PlChatBubbleStatus.sending, PlassGlyphShape.clock),
              (PlChatBubbleStatus.sent, PlassGlyphShape.check),
              (PlChatBubbleStatus.delivered, PlassGlyphShape.doubleCheck),
              (PlChatBubbleStatus.read, PlassGlyphShape.doubleCheck),
              (PlChatBubbleStatus.failed, PlassGlyphShape.dangerMark),
            ]) {
          await tester.pumpWidget(
            host(PlChatBubble(status: status, child: const Text('Hi')), width: 400),
          );

          expect(_glyph(shape), findsOneWidget, reason: '$status');
        }
      });

      testWidgets('only what arrived and what did not carry a colour', (WidgetTester tester) async {
        final tokens = PlassTokens.light();

        Future<Color?> tone(PlChatBubbleStatus status) async {
          await tester.pumpWidget(
            host(PlChatBubble(status: status, child: const Text('Hi')), width: 400),
          );

          return tester.widgetList<PlassGlyph>(find.byType(PlassGlyph)).first.color;
        }

        expect(await tone(PlChatBubbleStatus.sent), tokens.mutedFg);
        expect(await tone(PlChatBubbleStatus.read), tokens.family(PlassColor.primary).accent);
        expect(await tone(PlChatBubbleStatus.failed), tokens.family(PlassColor.danger).accent);
      });

      testWidgets('the mark says what it means', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(const PlChatBubble(status: PlChatBubbleStatus.read, child: Text('Hi')), width: 400),
        );

        expect(find.bySemanticsLabel('Read'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('and says what it was told to instead', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          host(
            const PlChatBubble(
              status: PlChatBubbleStatus.read,
              statusLabel: '읽음',
              child: Text('Hi'),
            ),
            width: 400,
          ),
        );

        expect(find.bySemanticsLabel('읽음'), findsOneWidget);
        handle.dispose();
      });
    });

    group('typing', () {
      testWidgets('the dots take the message’s place without taking it away', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(const PlChatBubble(typing: true, child: Text('Draft')), width: 400),
        );

        expect(find.text('Draft'), findsNothing);

        await tester.pumpWidget(host(const PlChatBubble(child: Text('Draft')), width: 400));

        expect(find.text('Draft'), findsOneWidget);
      });

      testWidgets('and say what they are', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(host(const PlChatBubble(typing: true), width: 400));

        expect(find.bySemanticsLabel('Typing…'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('and keep lighting in turn, only slower, when motion is reduced', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(const PlChatBubble(typing: true), width: 400, disableAnimations: true),
        );
        await tester.pump();

        final start = _lit(tester);

        // Dots that were stopped would still be where they started.
        await tester.pump(const Duration(milliseconds: 600));
        expect(_lit(tester), isNot(closeTo(start, 0.01)));

        // A whole cycle at full speed, which slowed dots have not finished.
        await tester.pump(const Duration(milliseconds: 650));
        expect(_lit(tester), isNot(closeTo(start, 0.01)));

        await tester.pumpWidget(host(const SizedBox.shrink()));
      });

      testWidgets('and light in turn over the React build’s 1.25-second cycle', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(host(const PlChatBubble(typing: true), width: 400));
        await tester.pump();

        final start = _lit(tester);

        // Halfway through, the first dot is at its brightest.
        await tester.pump(const Duration(milliseconds: 625));
        expect(_lit(tester), isNot(closeTo(start, 0.01)));

        // And a whole cycle on, back where it started.
        await tester.pump(const Duration(milliseconds: 625));
        expect(_lit(tester), closeTo(start, 0.001));

        await tester.pumpWidget(host(const SizedBox.shrink()));
      });
    });

    group('preview', () {
      testWidgets('unfurls under the message and answers a press', (WidgetTester tester) async {
        var opened = 0;
        await tester.pumpWidget(
          host(
            PlChatBubble(
              preview: PlChatBubbleLinkPreview(
                onPressed: () => opened += 1,
                site: const Text('plass.cdget.com'),
                title: const Text('Prop conventions'),
              ),
              child: const Text('Have a look'),
            ),
            width: 400,
          ),
        );

        expect(
          tester.getTopLeft(find.text('Prop conventions')).dy,
          greaterThan(tester.getTopLeft(find.text('Have a look')).dy),
        );

        await tester.tap(find.text('Prop conventions'));
        expect(opened, 1);
      });

      testWidgets('can be read on the fill of a solid bubble, under the pointer as well', (
        WidgetTester tester,
      ) async {
        double contrast(Color one, Color two) {
          final List<double> ends = <double>[one.computeLuminance(), two.computeLuminance()]
            ..sort((double a, double b) => b.compareTo(a));

          return (ends[0] + 0.05) / (ends[1] + 0.05);
        }

        final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);

        for (final PlassColor color in PlassColor.values) {
          await mouse.moveTo(Offset.zero);
          await tester.pumpWidget(
            host(
              PlChatBubble(
                key: ValueKey<PlassColor>(color),
                variant: PlassVariant.solid,
                color: color,
                preview: PlChatBubbleLinkPreview(
                  onPressed: () {},
                  site: const Text('example.com'),
                  title: const Text('Notes'),
                  description: const Text('A summary.'),
                ),
                child: const Text('Look'),
              ),
              width: 400,
            ),
          );
          await mouse.moveTo(tester.getCenter(find.text('Notes')));
          await tester.pumpAndSettle();

          final PlassColorFamily family = PlassTheme.of(
            tester.element(find.text('Notes')),
          ).family(color);
          final Finder card = find.ancestor(
            of: find.text('Notes'),
            matching: find.byWidgetPredicate(
              (Widget widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).border != null,
            ),
          );
          final Color? wash =
              (tester.widget<DecoratedBox>(card.first).decoration as BoxDecoration).color;

          for (final Color fill in <Color>[family.solid, family.solidTo]) {
            final Color ground = wash == null ? fill : Color.alphaBlend(wash, fill);

            for (final String words in <String>['example.com', 'Notes', 'A summary.']) {
              final Color ink = DefaultTextStyle.of(tester.element(find.text(words))).style.color!;

              expect(
                contrast(Color.alphaBlend(ink, ground), ground),
                greaterThanOrEqualTo(4.5),
                reason: '$words on ${color.name}',
              );
            }
          }
        }
      });

      testWidgets('with nothing to open, is no focus stop in either navigation mode', (
        WidgetTester tester,
      ) async {
        final before = FocusNode();
        addTearDown(before.dispose);

        for (final NavigationMode mode in NavigationMode.values) {
          for (final bool pressable in <bool>[true, false]) {
            await tester.pumpWidget(
              host(
                MediaQuery(
                  data: MediaQueryData(navigationMode: mode),
                  child: afterFocusStop(
                    before,
                    PlChatBubble(
                      preview: PlChatBubbleLinkPreview(
                        onPressed: pressable ? () {} : null,
                        title: const Text('Prop conventions'),
                      ),
                      child: const Text('Have a look'),
                    ),
                  ),
                ),
                width: 400,
              ),
            );

            before.requestFocus();
            await tester.pump();
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pump();

            final BuildContext? focused = FocusManager.instance.primaryFocus?.context;

            // The card is the bubble's only stop, and only while it opens
            // something, as the React card is a link only with an `href`.
            expect(
              focused != null &&
                  find
                      .ancestor(
                        of: find.byElementPredicate((Element element) => element == focused),
                        matching: find.byType(PlChatBubble),
                      )
                      .evaluate()
                      .isNotEmpty,
              pressable,
              reason: '$mode, pressable $pressable',
            );
          }
        }
      });

      testWidgets('with nothing to open, lets a press through to what is round it', (
        WidgetTester tester,
      ) async {
        var round = 0;
        var opened = 0;

        for (final bool pressable in <bool>[true, false]) {
          await tester.pumpWidget(
            host(
              GestureDetector(
                onTap: () => round += 1,
                child: PlChatBubble(
                  preview: PlChatBubbleLinkPreview(
                    onPressed: pressable ? () => opened += 1 : null,
                    title: const Text('Prop conventions'),
                  ),
                  child: const Text('Have a look'),
                ),
              ),
              width: 400,
            ),
          );

          await tester.tap(find.text('Prop conventions'));
          await tester.pump();
        }

        // The card that opens something takes its press, and the one that
        // does not hands it on.
        expect(opened, 1);
        expect(round, 1);
      });

      testWidgets('with nothing to open, says nothing about the focus', (
        WidgetTester tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();

        await tester.pumpWidget(
          host(
            const PlChatBubble(
              preview: PlChatBubbleLinkPreview(title: Text('Prop conventions')),
              child: Text('Have a look'),
            ),
            width: 400,
          ),
        );

        expect(
          tester.getSemantics(find.text('Prop conventions')),
          isSemantics(
            isLink: false,
            isFocusable: false,
            hasTapAction: false,
            hasFocusAction: false,
          ),
        );
        expect(find.semantics.byFlag(SemanticsFlag.isFocusable), findsNothing);

        handle.dispose();
      });
    });
  });
}
