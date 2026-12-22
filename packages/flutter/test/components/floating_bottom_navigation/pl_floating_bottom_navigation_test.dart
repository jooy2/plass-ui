import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import 'package:plass_ui/src/internal/surface.dart';

import '../../support/host.dart';

const List<PlFloatingBottomNavigationItem<String>> _items =
    <PlFloatingBottomNavigationItem<String>>[
      PlFloatingBottomNavigationItem<String>(
        value: 'home',
        label: 'Home',
        icon: SizedBox(key: ValueKey<String>('home-glyph'), width: 16, height: 16),
      ),
      PlFloatingBottomNavigationItem<String>(value: 'search', label: 'Search'),
      PlFloatingBottomNavigationItem<String>(value: 'account', label: 'Account'),
    ];

/// A home indicator of a stated height. See the bottom-navigation suite.
class _Indicator extends StatelessWidget {
  const _Indicator({required this.inset, required this.child});

  final double inset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(padding: EdgeInsets.only(bottom: inset)),
      child: child,
    );
  }
}

/// A bar wired to a variable, which is how every caller uses it.
class _Harness extends StatefulWidget {
  const _Harness({this.disabled = false, this.items = _items});

  final bool disabled;
  final List<PlFloatingBottomNavigationItem<String>> items;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  String? _value = 'home';

  String? get value => _value;

  @override
  Widget build(BuildContext context) {
    return PlFloatingBottomNavigation<String>(
      items: widget.items,
      value: _value,
      disabled: widget.disabled,
      onChanged: (String next) => setState(() => _value = next),
    );
  }
}

/// The colour the glyph of the first destination is drawn in.
Color? _glyphInk(WidgetTester tester) => tester
    .widget<IconTheme>(
      find
          .ancestor(
            of: find.byKey(const ValueKey<String>('home-glyph')),
            matching: find.byType(IconTheme),
          )
          .first,
    )
    .data
    .color;

/// The key under an unavailable destination: whatever the disabled treatment
/// dims.
Finder _dimmedKey() => find.descendant(
  of: find.byType(AnimatedPositioned),
  matching: find.byWidgetPredicate(
    (Widget widget) => widget is PlassFiltered && widget.opacity < 1,
  ),
);

void main() {
  group('PlFloatingBottomNavigation', () {
    group('the bar', () {
      testWidgets('draws no names at all', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );

        expect(find.text('Home'), findsNothing);
        expect(find.text('Search'), findsNothing);
      });

      testWidgets('reads every name back all the same', (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();

        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );

        expect(find.bySemanticsLabel('Home'), findsOneWidget);
        expect(find.bySemanticsLabel('Search'), findsOneWidget);

        handle.dispose();
      });

      testWidgets('draws the glyph it was given', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );

        expect(find.byKey(const ValueKey<String>('home-glyph')), findsOneWidget);
      });

      testWidgets('is named as one group', (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();

        await tester.pumpWidget(
          host(
            const PlFloatingBottomNavigation<String>(items: _items, value: 'home', label: 'Main'),
            width: 360,
          ),
        );

        expect(find.bySemanticsLabel('Main'), findsOneWidget);

        handle.dispose();
      });

      testWidgets('is as wide as its capsule rather than as wide as the screen', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );

        // Three 40px discs, two 6px gaps and 6px of air each side.
        expect(tester.getSize(find.byType(PlassSurfaceBox).first).width, 3 * 40 + 2 * 6 + 12);
      });

      testWidgets('holds itself off the floor', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );

        final Rect bar = tester.getRect(find.byType(PlFloatingBottomNavigation<String>));
        final Rect capsule = tester.getRect(find.byType(PlassSurfaceBox).first);

        expect(bar.bottom - capsule.bottom, 16);
      });

      testWidgets('adds the home indicator to the gap under it', (WidgetTester tester) async {
        const double indicator = 34;

        await tester.pumpWidget(
          host(
            const _Indicator(
              inset: indicator,
              child: PlFloatingBottomNavigation<String>(items: _items, value: 'home'),
            ),
            width: 360,
          ),
        );

        final Rect bar = tester.getRect(find.byType(PlFloatingBottomNavigation<String>));
        final Rect capsule = tester.getRect(find.byType(PlassSurfaceBox).first);

        expect(bar.bottom - capsule.bottom, 16 + indicator);
      });
    });

    group('choosing', () {
      testWidgets('reports the destination that was pressed', (WidgetTester tester) async {
        await tester.pumpWidget(host(const _Harness(), width: 360));

        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pump();

        expect(tester.state<_HarnessState>(find.byType(_Harness)).value, 'search');
      });

      testWidgets('says which destination the reader is on', (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();

        await tester.pumpWidget(
          host(
            const PlFloatingBottomNavigation<String>(items: _items, value: 'search'),
            width: 360,
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Search')),
          isSemantics(label: 'Search', isSelected: true, isButton: true),
        );

        handle.dispose();
      });

      testWidgets('stays where it is with no callback at all', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pump();

        // Nothing to change it: a frozen bar is a bar the app is driving from
        // somewhere else.
        expect(find.bySemanticsLabel('Search'), findsOneWidget);
      });

      testWidgets('still marks the current destination with no callback', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(host(const _Harness(), width: 360));
        await tester.pumpAndSettle();

        final Color? ink = _glyphInk(tester);

        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );
        await tester.pumpAndSettle();

        // Frozen is not unmarked: the key stays lit under the current disc and
        // the glyph on it keeps the ink that reads against the gradient,
        // instead of turning muted over a dimmed key.
        expect(_glyphInk(tester), ink);
        expect(_dimmedKey(), findsNothing);
      });

      testWidgets('does not answer an unavailable destination', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const _Harness(
              items: <PlFloatingBottomNavigationItem<String>>[
                PlFloatingBottomNavigationItem<String>(value: 'home', label: 'Home'),
                PlFloatingBottomNavigationItem<String>(
                  value: 'search',
                  label: 'Search',
                  disabled: true,
                ),
              ],
            ),
            width: 360,
          ),
        );

        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pump();

        expect(tester.state<_HarnessState>(find.byType(_Harness)).value, 'home');
      });

      testWidgets('goes unavailable with the whole bar', (WidgetTester tester) async {
        await tester.pumpWidget(host(const _Harness(disabled: true), width: 360));

        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pump();

        expect(tester.state<_HarnessState>(find.byType(_Harness)).value, 'home');
        // The bar is dimmed as one, outside everything in it.
        expect(tester.widget<PlassFiltered>(find.byType(PlassFiltered).first).opacity, 0.5);
      });

      testWidgets('adds no layer to an available bar for its opacity', (WidgetTester tester) async {
        await tester.pumpWidget(host(const _Harness(), width: 360));
        await tester.pumpAndSettle();

        expect(tester.layers.whereType<OpacityLayer>(), isEmpty);
      });

      for (final PlassVariant variant in PlassVariant.values) {
        testWidgets('keeps the key of a ${variant.name} bar as the whole bar is disabled', (
          WidgetTester tester,
        ) async {
          Widget bar({bool disabled = false}) {
            return host(
              PlFloatingBottomNavigation<String>(
                items: _items,
                value: 'home',
                variant: variant,
                disabled: disabled,
                onChanged: (String next) {},
              ),
              width: 360,
            );
          }

          await tester.pumpWidget(bar());
          await tester.pumpAndSettle();

          // What the key slides with. Built again from scratch, a key on its
          // way to a destination would jump there.
          final State held = tester.state(find.byType(AnimatedPositioned));

          for (final (String reason, Widget next) in <(String, Widget)>[
            ('disabled', bar(disabled: true)),
            ('enabled again', bar()),
          ]) {
            await tester.pumpWidget(next);
            await tester.pumpAndSettle();

            expect(tester.state(find.byType(AnimatedPositioned)), same(held), reason: reason);
          }
        });
      }
    });

    group('the capsule', () {
      testWidgets('is there by default and gone with ghost', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );

        final int withCapsule = find.byType(PlassSurfaceBox).evaluate().length;

        await tester.pumpWidget(
          host(
            const PlFloatingBottomNavigation<String>(
              items: _items,
              value: 'home',
              variant: PlassVariant.ghost,
            ),
            width: 360,
          ),
        );

        // One box per disc either way; the capsule is the extra one.
        expect(withCapsule - find.byType(PlassSurfaceBox).evaluate().length, 1);
      });
    });

    group('the key', () {
      /// The one box in the bar carrying the family's gradient.
      BoxDecoration keyOf(WidgetTester tester) {
        return decorationWhere(
          tester,
          find.byType(PlFloatingBottomNavigation<String>),
          (BoxDecoration decoration) => decoration.gradient != null,
        );
      }

      testWidgets('is a key of tinted glass, and only one of them', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );
        await tester.pumpAndSettle();

        final Iterable<BoxDecoration> tinted = decorationsOf(
          tester,
          find.byType(PlFloatingBottomNavigation<String>),
        ).where((BoxDecoration decoration) => decoration.gradient != null);

        expect(tinted, hasLength(1));
        expect(keyOf(tester).shape, BoxShape.circle);
        expect(keyOf(tester).boxShadow, isNotEmpty);
      });

      testWidgets('is not drawn while no destination is current', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: null), width: 360),
        );
        await tester.pumpAndSettle();

        expect(
          decorationsOf(
            tester,
            find.byType(PlFloatingBottomNavigation<String>),
          ).where((BoxDecoration decoration) => decoration.gradient != null),
          isEmpty,
        );
      });

      testWidgets('sits under the disc it belongs to', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const PlFloatingBottomNavigation<String>(items: _items, value: 'search'),
            width: 360,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.byType(AnimatedPositioned)),
          tester.getRect(find.bySemanticsLabel('Search')),
        );
      });

      testWidgets('travels to the destination that was pressed', (WidgetTester tester) async {
        await tester.pumpWidget(host(const _Harness(), width: 360));
        await tester.pumpAndSettle();

        final Rect from = tester.getRect(find.byType(AnimatedPositioned));

        await tester.tap(find.bySemanticsLabel('Account'));
        // Two frames: the first rebuilds the row on the new value and measures
        // it, the second hands the key its new rectangle and starts it moving.
        await tester.pump();
        await tester.pump();
        // Halfway through the house duration the key is between the two discs,
        // which is the whole of what "travels" means. A fill that appeared on
        // one disc as it vanished from another would be at its destination
        // already.
        await tester.pump(PlassTokens.duration ~/ 2);

        final Rect midway = tester.getRect(find.byType(AnimatedPositioned));

        expect(midway.left, greaterThan(from.left));
        expect(midway.left, lessThan(tester.getRect(find.bySemanticsLabel('Account')).left));

        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.byType(AnimatedPositioned)),
          tester.getRect(find.bySemanticsLabel('Account')),
        );
      });

      testWidgets('arrives in place rather than flying in', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const PlFloatingBottomNavigation<String>(items: _items, value: 'search'),
            width: 360,
          ),
        );

        // One frame past the measurement, and no settling: a key that has only
        // just mounted has nowhere to travel *from*, so the destination a bar
        // opens on is already under its own disc rather than sliding in from
        // the left edge of the capsule.
        await tester.pump();

        expect(
          tester.getRect(find.byType(AnimatedPositioned)),
          tester.getRect(find.bySemanticsLabel('Search')),
        );
      });

      testWidgets('is under the glyph the bar is built with before it takes the ink on it', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(const PlFloatingBottomNavigation<String>(items: _items, value: 'home'), width: 360),
        );

        final Color onFill = PlassTheme.of(
          tester.element(find.byType(PlFloatingBottomNavigation<String>)),
        ).family(PlassColor.primary).onSolid;

        // The key is placed by a measurement, so the first frame is drawn
        // without it: the current glyph stands on the pale capsule there, and
        // the white written on the key would be lost on it.
        expect(find.byType(AnimatedPositioned), findsNothing);
        expect(_glyphInk(tester), isNot(onFill));

        await tester.pump();

        // The key arrives with its fill whole, and the glyph takes the ink on
        // it in the same frame rather than easing to it over the gradient.
        expect(find.byType(AnimatedPositioned), findsOneWidget);
        expect(_glyphInk(tester), onFill);
      });

      testWidgets('goes out with the destination it is under', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            const _Harness(
              items: <PlFloatingBottomNavigationItem<String>>[
                PlFloatingBottomNavigationItem<String>(
                  value: 'home',
                  label: 'Home',
                  disabled: true,
                ),
                PlFloatingBottomNavigationItem<String>(value: 'search', label: 'Search'),
              ],
            ),
            width: 360,
          ),
        );
        await tester.pumpAndSettle();

        expect(_dimmedKey(), findsOneWidget);
      });
    });

    testWidgets('claims the navigation landmark', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();

      await tester.pumpWidget(
        host(
          const PlFloatingBottomNavigation<String>(items: _items, value: 'home', label: 'Main'),
          width: 640,
        ),
      );

      expect(
        semanticsOf(
          tester,
          find.byType(PlFloatingBottomNavigation<String>),
        ).getSemanticsData().role,
        SemanticsRole.navigation,
      );

      handle.dispose();
    });

    // Flutter throws on a landmark with no name as soon as there is a second one.
    testWidgets('is a plain group without a name, so it can stand beside a landmark', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();

      await tester.pumpWidget(
        host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PlBreadcrumb(items: <PlBreadcrumbItem>[PlBreadcrumbItem(label: Text('Here'))]),
              PlFloatingBottomNavigation<String>(items: _items, value: 'home'),
            ],
          ),
          width: 640,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        semanticsOf(
          tester,
          find.byType(PlFloatingBottomNavigation<String>),
        ).getSemanticsData().role,
        SemanticsRole.none,
      );

      handle.dispose();
    });
  });
}
