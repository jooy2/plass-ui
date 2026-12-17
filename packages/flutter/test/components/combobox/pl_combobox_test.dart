import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';

import 'package:plass_ui/src/internal/anchored.dart';
import 'package:plass_ui/src/internal/glow.dart';
import 'package:plass_ui/src/internal/notch.dart';
import 'package:plass_ui/src/internal/scales.dart';
import 'package:plass_ui/src/internal/surface.dart';

import '../../support/host.dart';
import '../../support/text_input.dart';

const List<PlComboboxOption<String>> _cities = <PlComboboxOption<String>>[
  PlComboboxOption<String>(value: 'seoul', label: 'Seoul'),
  PlComboboxOption<String>(value: 'lisbon', label: 'Lisbon'),
  PlComboboxOption<String>(value: 'quito', label: 'Quito', disabled: true),
];

/// Long enough that the first row, the last one and the chosen ones are all
/// different rows.
const List<PlComboboxOption<String>> _more = <PlComboboxOption<String>>[
  ..._cities,
  PlComboboxOption<String>(value: 'osaka', label: 'Osaka'),
  PlComboboxOption<String>(value: 'porto', label: 'Porto'),
  PlComboboxOption<String>(value: 'rome', label: 'Rome'),
];

/// What a server answered for `mario`: options it matched on a spelling their
/// labels do not have.
const List<PlComboboxOption<String>> _searched = <PlComboboxOption<String>>[
  PlComboboxOption<String>(value: 'super-mario', label: '슈퍼 마리오'),
  PlComboboxOption<String>(value: 'mario-kart', label: '마리오 카트'),
];

/// One of the two glyphs at the end of the field, by the name a screen reader
/// gives it.
Finder _adornment(String label) {
  return find.byWidgetPredicate(
    (Widget widget) => widget is Semantics && widget.properties.label == label,
  );
}

/// The rows the list is currently showing, by their text.
List<String> _rows(WidgetTester tester) {
  return tester
      .widgetList<Text>(find.byType(Text))
      .map((Text text) => text.data ?? '')
      .where((String data) => data.isNotEmpty)
      .toList();
}

/// The rows the open list shows, by their text, in order.
///
/// Read from the list alone: the field's own text would be counted otherwise.
List<String> _listed(WidgetTester tester) {
  return tester
      .widgetList<Text>(
        find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Text)),
      )
      .map((Text text) => text.data ?? '')
      .toList();
}

/// A row of the open list, by its text, and not the field's text or a chip.
Finder _inList(String label) {
  return find.descendant(of: find.byType(SingleChildScrollView), matching: find.text(label));
}

/// The row the keyboard is on, by its text, or `null` for none.
///
/// A lit row is the one painting its wash, which it does in a group of its own.
/// The list's sheet and the field's paint groups as well, round the rows and
/// round the text, so the row's is the painting group inside the list with no
/// painting group under it.
String? _lit(WidgetTester tester) {
  bool paints(Widget widget) => widget is PlassContentsGroup && widget.paints;

  final Finder lit = find.descendant(
    of: find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byElementPredicate(
        (Element element) =>
            paints(element.widget) &&
            find
                .descendant(
                  of: find.byElementPredicate((Element other) => other == element),
                  matching: find.byWidgetPredicate(paints),
                )
                .evaluate()
                .isEmpty,
      ),
    ),
    matching: find.byType(Text),
  );

  return lit.evaluate().isEmpty ? null : tester.widget<Text>(lit).data;
}

/// The opacity [finder] is painted at, every fade above it multiplied in.
double _opacityOf(WidgetTester tester, Finder finder) {
  return tester
      .widgetList<PlassFiltered>(find.ancestor(of: finder, matching: find.byType(PlassFiltered)))
      .fold(1, (double opacity, PlassFiltered filtered) => opacity * filtered.opacity);
}

/// How many filters above [finder] drain its colour.
int _drainsOf(WidgetTester tester, Finder finder) {
  return tester
      .widgetList<PlassFiltered>(find.ancestor(of: finder, matching: find.byType(PlassFiltered)))
      .where((PlassFiltered filtered) => filtered.colorFilter != null)
      .length;
}

/// The colour the words [text] are drawn in.
Color _inkOf(WidgetTester tester, String text) {
  return tester.renderObject<RenderParagraph>(find.text(text)).text.style!.color!;
}

/// Puts a combobox on screen with an overlay for its list to go into.
Widget _host(Widget child) => host(SizedBox(width: 320, child: child), overlay: true, width: 420);

/// A `multiple` combobox holding Seoul and Lisbon, whose chips come off as they
/// would for a caller.
///
/// With [tapRegions], the tree has the surface a `WidgetsApp` puts under every
/// app, which is what tells a text field about a press outside it.
Future<void> _pumpChips(WidgetTester tester, {bool tapRegions = false}) async {
  List<String> values = <String>['seoul', 'lisbon'];

  final Widget tree = _host(
    StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) => PlCombobox<String>.multiple(
        options: _cities,
        value: values,
        onChanged: (List<String> next) => setState(() => values = next),
      ),
    ),
  );

  await tester.pumpWidget(tapRegions ? TapRegionSurface(child: tree) : tree);
}

void main() {
  group('PlCombobox', () {
    group('a long list', () {
      final List<PlComboboxOption<int>> many = <PlComboboxOption<int>>[
        for (int i = 0; i < 500; i += 1) PlComboboxOption<int>(value: i, label: 'Option $i'),
      ];

      Future<void> open(WidgetTester tester) async {
        await tester.pumpWidget(
          _host(PlCombobox<int>(options: many, value: null, onChanged: (int? _) {})),
        );
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
      }

      testWidgets('builds only the rows near the view', (WidgetTester tester) async {
        await open(tester);

        expect(find.text('Option 0'), findsOneWidget);
        expect(find.text('Option 499'), findsNothing);
      });

      testWidgets('keeps the highlighted row in view, even round the end', (
        WidgetTester tester,
      ) async {
        await open(tester);

        // Opened by a press with nothing chosen, so nothing is lit until the
        // first arrow key lights the first row.
        for (int i = 0; i < 21; i += 1) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
        }
        await tester.pumpAndSettle();

        Rect list = tester.getRect(find.byType(ListView));
        Rect row = tester.getRect(find.text('Option 20'));

        expect(row.top, greaterThanOrEqualTo(list.top));
        expect(row.bottom, lessThanOrEqualTo(list.bottom));

        // Back past the first row, to the last one, which was never built.
        for (int i = 0; i < 21; i += 1) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pump();
        }
        await tester.pumpAndSettle();

        list = tester.getRect(find.byType(ListView));
        row = tester.getRect(find.text('Option 499'));

        expect(row.top, greaterThanOrEqualTo(list.top));
        expect(row.bottom, lessThanOrEqualTo(list.bottom));
      });
    });

    group('rendering', () {
      testWidgets('renders a field with its label, description and error', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              label: const Text('City'),
              description: const Text('Where the team sits.'),
              error: const Text('Pick one.'),
            ),
          ),
        );

        expect(find.text('City'), findsOneWidget);
        expect(find.text('Where the team sits.'), findsOneWidget);
        expect(find.text('Pick one.'), findsOneWidget);
      });

      testWidgets('shows the chosen option by its label, not its value', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'seoul', onChanged: (String? _) {})),
        );

        expect(find.text('Seoul'), findsOneWidget);
      });

      testWidgets('follows a value handed in from outside', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'seoul', onChanged: (String? _) {})),
        );
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'lisbon', onChanged: (String? _) {})),
        );

        expect(find.text('Lisbon'), findsOneWidget);
      });

      for (final (String length, int count) in <(String, int)>[('short', 3), ('long', 500)]) {
        testWidgets('drops a $length list exactly as wide as the field', (
          WidgetTester tester,
        ) async {
          await tester.pumpWidget(
            _host(
              PlCombobox<int>(
                options: <PlComboboxOption<int>>[
                  for (int i = 0; i < count; i += 1)
                    PlComboboxOption<int>(value: i, label: 'Option $i'),
                ],
                value: null,
                onChanged: (int? _) {},
              ),
            ),
          );
          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();

          final Rect field = tester.getRect(find.byType(PlassAnchoredPortal));
          final Rect list = tester.getRect(
            find.ancestor(of: find.text('Option 0'), matching: find.byType(PlassSurfaceBox)).first,
          );

          expect(list.width, field.width);
          expect(list.left, field.left);
        });
      }

      testWidgets('shows the placeholder while nothing is typed', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              placeholder: 'Search…',
            ),
          ),
        );

        expect(find.text('Search…'), findsOneWidget);
      });
    });

    group('choosing', () {
      testWidgets('opens the list and takes a row', (WidgetTester tester) async {
        String? chosen;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? next) => chosen = next,
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(find.text('Lisbon'), findsOneWidget);

        await tester.tap(find.text('Lisbon'));
        await tester.pumpAndSettle();

        expect(chosen, equals('lisbon'));
      });

      testWidgets('adds an opacity layer only for the row that cannot be taken', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
        );
        await tester.tap(_adornment('Open'));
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

      group('a press on the field', () {
        Future<void> pump(WidgetTester tester) {
          return tester.pumpWidget(
            _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
          );
        }

        testWidgets('on the text opens the list, and opens it again once it is shut', (
          WidgetTester tester,
        ) async {
          await pump(tester);

          // The field is the chevron's equivalent: the glyph keeps the size it
          // is drawn at, and the field is a target the size of a control.
          await tester.tap(find.byType(EditableText));
          await tester.pumpAndSettle();

          expect(find.text('Lisbon'), findsOneWidget);

          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(find.text('Lisbon'), findsNothing);

          // Already focused, with the caret where the press puts it again.
          await tester.tap(find.byType(EditableText));
          await tester.pumpAndSettle();

          expect(find.text('Lisbon'), findsOneWidget);
        });

        testWidgets('beside the text opens the list too', (WidgetTester tester) async {
          await pump(tester);

          final Rect box = tester.getRect(
            find
                .descendant(
                  of: find.byType(PlCombobox<String>),
                  matching: find.byType(PlassSurfaceBox),
                )
                .first,
          );
          await tester.tapAt(box.centerLeft + const Offset(4, 0));
          await tester.pumpAndSettle();

          expect(find.text('Lisbon'), findsOneWidget);
        });

        testWidgets('brings the keyboard back, on the text and beside it', (
          WidgetTester tester,
        ) async {
          await pump(tester);

          final Finder editor = find.byType(EditableText);
          final Rect box = tester.getRect(
            find
                .descendant(
                  of: find.byType(PlCombobox<String>),
                  matching: find.byType(PlassSurfaceBox),
                )
                .first,
          );

          await tester.tap(editor);
          await tester.pumpAndSettle();

          expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
          expect(tester.testTextInput.isVisible, isTrue);

          // The keyboard put away under the focus, as Android's back does. A
          // press on the empty text leaves the caret where it is, which on its
          // own asks for no keyboard.
          await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
          expect(tester.testTextInput.isVisible, isFalse);

          await tester.tap(editor);
          await tester.pumpAndSettle();

          expect(tester.testTextInput.isVisible, isTrue);

          await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
          await tester.tapAt(box.centerLeft + const Offset(4, 0));
          await tester.pumpAndSettle();

          expect(tester.testTextInput.isVisible, isTrue);
        });

        testWidgets('takes the focus and no keyboard while read-only, and neither while disabled', (
          WidgetTester tester,
        ) async {
          Future<Rect> pumpAs({bool readOnly = false, bool disabled = false}) async {
            await tester.pumpWidget(
              _host(
                PlCombobox<String>(
                  options: _cities,
                  value: 'seoul',
                  readOnly: readOnly,
                  disabled: disabled,
                  onChanged: (String? _) {},
                ),
              ),
            );

            return tester.getRect(
              find
                  .descendant(
                    of: find.byType(PlCombobox<String>),
                    matching: find.byType(PlassSurfaceBox),
                  )
                  .first,
            );
          }

          final Rect box = await pumpAs(readOnly: true);
          await tester.tapAt(box.centerLeft + const Offset(4, 0));
          await tester.pumpAndSettle();

          expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
          expect(tester.testTextInput.hasAnyClients, isFalse);

          FocusManager.instance.primaryFocus!.unfocus();
          await pumpAs(disabled: true);
          await tester.tapAt(box.centerLeft + const Offset(4, 0));
          await tester.pumpAndSettle();

          expect(
            tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
            isFalse,
          );
          expect(tester.testTextInput.hasAnyClients, isFalse);
        });

        testWidgets('that drags across the text leaves the list shut', (WidgetTester tester) async {
          await pump(tester);

          await tester.drag(find.byType(EditableText), const Offset(-60, 0));
          await tester.pumpAndSettle();

          expect(find.text('Lisbon'), findsNothing);
        });
      });

      testWidgets('leaves a row that cannot be taken alone', (WidgetTester tester) async {
        String? chosen;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? next) => chosen = next,
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        // Still listed: an option that vanishes when it cannot be picked is an
        // option the reader will look for.
        expect(find.text('Quito'), findsOneWidget);

        await tester.tap(find.text('Quito'));
        await tester.pumpAndSettle();

        expect(chosen, isNull);
      });

      testWidgets('takes the row a mouse presses on a desktop, after a query', (
        WidgetTester tester,
      ) async {
        // Where a press outside the text takes the focus out of it, and puts the
        // chosen label back in the field. Put back however the test ends.
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

        try {
          String? chosen;

          await tester.pumpWidget(
            TapRegionSurface(
              child: _host(
                PlCombobox<String>(
                  options: _cities,
                  value: null,
                  onChanged: (String? next) => chosen = next,
                ),
              ),
            ),
          );

          await tester.tap(find.byType(EditableText), kind: PointerDeviceKind.mouse);
          await tester.pumpAndSettle();
          tester.testTextInput.enterText('lis');
          await tester.pumpAndSettle();

          await tester.tap(_inList('Lisbon'), kind: PointerDeviceKind.mouse);
          await tester.pumpAndSettle();

          expect(chosen, 'lisbon');
          expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

      group('while read-only', () {
        testWidgets('opens to be looked through, and takes nothing from it', (
          WidgetTester tester,
        ) async {
          int changed = 0;

          await tester.pumpWidget(
            _host(
              PlCombobox<String>(
                options: _cities,
                value: null,
                onChanged: (String? _) => changed += 1,
                readOnly: true,
              ),
            ),
          );

          // As Base UI opens a read-only combobox: the value is locked, not
          // the list.
          await tester.tap(find.byType(EditableText));
          await tester.pumpAndSettle();

          expect(find.text('Lisbon'), findsOneWidget);

          await tester.tap(find.text('Lisbon'));
          await tester.pumpAndSettle();

          expect(changed, 0);
          expect(find.text('Lisbon'), findsOneWidget);
          expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);

          // The chevron closes it and opens it again.
          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();
          expect(find.text('Lisbon'), findsNothing);

          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();
          expect(find.text('Lisbon'), findsOneWidget);
        });

        testWidgets('lists every row with one of them chosen', (WidgetTester tester) async {
          await tester.pumpWidget(
            _host(
              PlCombobox<String>(
                options: _cities,
                value: 'seoul',
                onChanged: (String? _) {},
                readOnly: true,
              ),
            ),
          );

          await tester.tap(find.byType(EditableText));
          await tester.pumpAndSettle();

          expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito']);
          expect(_lit(tester), 'Seoul');
        });

        testWidgets('opens with the arrow keys and takes nothing on Enter', (
          WidgetTester tester,
        ) async {
          final List<List<String>> reported = <List<String>>[];

          await tester.pumpWidget(
            _host(
              PlCombobox<String>.multiple(
                options: _cities,
                value: const <String>['seoul'],
                onChanged: reported.add,
                readOnly: true,
              ),
            ),
          );

          await tester.tap(find.byType(EditableText));
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(find.text('Lisbon'), findsNothing);

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(find.text('Lisbon'), findsOneWidget);

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();

          expect(reported, isEmpty);
          expect(find.byType(PlChip), findsOneWidget);
        });

        testWidgets('does not open while disabled as well', (WidgetTester tester) async {
          await tester.pumpWidget(
            _host(
              PlCombobox<String>(
                options: _cities,
                value: null,
                onChanged: (String? _) {},
                readOnly: true,
                disabled: true,
              ),
            ),
          );

          await tester.tap(_adornment('Open'), warnIfMissed: false);
          await tester.pumpAndSettle();
          await tester.tap(find.byType(EditableText), warnIfMissed: false);
          await tester.pumpAndSettle();

          expect(find.text('Lisbon'), findsNothing);
        });
      });

      group('a press on the field while the list is up', () {
        testWidgets('on the text leaves it open and moves the caret', (WidgetTester tester) async {
          await tester.pumpWidget(
            _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
          );

          await tester.enterText(find.byType(EditableText), 'lis');
          await tester.pumpAndSettle();

          final TextEditingController text = tester
              .widget<EditableText>(find.byType(EditableText))
              .controller;
          expect(find.text('Lisbon'), findsOneWidget);
          expect(text.selection, const TextSelection.collapsed(offset: 3));

          await tester.tapAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(1, 8));
          await tester.pumpAndSettle();

          expect(find.text('Lisbon'), findsOneWidget);
          expect(text.selection, const TextSelection.collapsed(offset: 0));
        });

        testWidgets('on a chip’s × takes the chip off and leaves it open', (
          WidgetTester tester,
        ) async {
          await _pumpChips(tester);

          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();
          expect(find.text('Quito'), findsOneWidget);

          await tester.tap(_adornment('Remove Seoul'));
          await tester.pumpAndSettle();

          expect(find.byType(PlChip), findsOneWidget);
          expect(find.text('Quito'), findsOneWidget);
        });

        testWidgets('on a chip’s × does the same with a mouse on a desktop', (
          WidgetTester tester,
        ) async {
          // Where a press outside the text takes the focus out of it, and the
          // list goes with the focus. Put back however the test ends, so a
          // failure here is not a failure of every test after it.
          debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

          try {
            await _pumpChips(tester, tapRegions: true);

            await tester.tap(find.byType(EditableText), kind: PointerDeviceKind.mouse);
            await tester.pumpAndSettle();
            expect(find.text('Quito'), findsOneWidget);

            await tester.tap(_adornment('Remove Seoul'), kind: PointerDeviceKind.mouse);
            await tester.pumpAndSettle();

            expect(find.byType(PlChip), findsOneWidget);
            expect(find.text('Quito'), findsOneWidget);
            expect(
              tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
              isTrue,
            );
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });

        testWidgets('on the chevron closes it', (WidgetTester tester) async {
          await _pumpChips(tester);

          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();
          expect(find.text('Quito'), findsOneWidget);

          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();

          expect(find.text('Quito'), findsNothing);
          expect(find.byType(PlChip), findsNWidgets(2));
        });

        testWidgets('beside the field closes it', (WidgetTester tester) async {
          await _pumpChips(tester);

          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();
          expect(find.text('Quito'), findsOneWidget);

          await tester.tapAt(const Offset(4, 4));
          await tester.pumpAndSettle();

          expect(find.text('Quito'), findsNothing);
        });
      });
    });

    group('filtering', () {
      testWidgets('narrows the list to what was typed', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
        );

        await tester.enterText(find.byType(EditableText), 'lis');
        await tester.pumpAndSettle();

        expect(find.text('Lisbon'), findsOneWidget);
        expect(find.text('Seoul'), findsNothing);
      });

      testWidgets('moves the list below the field once the query leaves room for it there', (
        WidgetTester tester,
      ) async {
        // 120 under the field: too little for every row, and enough for one.
        await tester.pumpWidget(
          host(
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 120),
                child: SizedBox(
                  width: 320,
                  child: PlCombobox<String>(options: _more, value: null, onChanged: (String? _) {}),
                ),
              ),
            ),
            overlay: true,
          ),
        );

        final Rect field = tester.getRect(find.byType(EditableText));

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(SingleChildScrollView)).bottom, lessThan(field.top));

        tester.testTextInput.enterText('rom');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Rome']);
        expect(tester.getRect(find.byType(SingleChildScrollView)).top, greaterThan(field.bottom));

        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(SingleChildScrollView)).bottom, lessThan(field.top));
      });

      testWidgets('lists every row as it opens on a chosen one, until the text changes', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'lisbon', onChanged: (String? _) {})),
        );

        // The chosen row's label is in the field, and it is not a query.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito']);
        expect(_lit(tester), 'Lisbon');

        // Down from the chosen row, onto the one that cannot be taken, and
        // round to the first.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(_lit(tester), 'Quito');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(_lit(tester), 'Seoul');

        // Typed, even back to the chosen label, the text filters.
        tester.testTextInput.enterText('Lis');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Lisbon']);

        tester.testTextInput.enterText('Lisbon');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Lisbon']);

        // Until the list opens again on the label it holds.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        expect(_listed(tester), isEmpty);

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito']);
        expect(_lit(tester), 'Lisbon');
      });

      testWidgets('puts the chosen label back as Escape closes it, and opens on every row again', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'lisbon', onChanged: (String? _) {})),
        );

        final EditableText editor = tester.widget<EditableText>(find.byType(EditableText));

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('se');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Seoul']);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();

        expect(editor.controller.text, 'Lisbon');
        expect(editor.focusNode.hasFocus, isTrue);

        // On its way out the list is still the one the query left, rather than
        // every row the label that has just gone back in lists.
        await tester.pump(const Duration(milliseconds: 50));
        expect(_listed(tester), <String>['Seoul']);

        await tester.pumpAndSettle();
        expect(_listed(tester), isEmpty);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito']);
        expect(_lit(tester), 'Lisbon');
      });

      testWidgets('empties the text as the list closes with nothing chosen, or with `multiple`', (
        WidgetTester tester,
      ) async {
        for (final Widget combobox in <Widget>[
          PlCombobox<String>(
            key: const ValueKey<String>('single'),
            options: _cities,
            value: null,
            onChanged: (String? _) {},
          ),
          PlCombobox<String>.multiple(
            key: const ValueKey<String>('multiple'),
            options: _cities,
            value: const <String>['seoul'],
            onChanged: (List<String> _) {},
          ),
        ]) {
          await tester.pumpWidget(_host(combobox));

          final EditableText editor = tester.widget<EditableText>(find.byType(EditableText));

          await tester.tap(find.byType(EditableText));
          await tester.pumpAndSettle();
          tester.testTextInput.enterText('lis');
          await tester.pumpAndSettle();
          expect(_listed(tester), <String>['Lisbon']);

          // Closed by the chevron this time, which is a close all the same.
          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();
          expect(editor.controller.text, isEmpty);

          await tester.tap(_adornment('Open'));
          await tester.pumpAndSettle();
          expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito']);
        }
      });

      testWidgets('reports what is typed as it changes', (WidgetTester tester) async {
        final typed = <String>[];

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              onQueryChanged: typed.add,
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'qui');
        await tester.pumpAndSettle();

        expect(typed, contains('qui'));
      });

      testWidgets('reports the text it puts back, and the text a pick empties', (
        WidgetTester tester,
      ) async {
        final List<String> typed = <String>[];

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: 'seoul',
              onChanged: (String? _) {},
              onQueryChanged: typed.add,
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('Seo');
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(typed, <String>['Seo', 'Seoul']);

        typed.clear();
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>[],
              onChanged: (List<String> _) {},
              onQueryChanged: typed.add,
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('lis');
        await tester.pumpAndSettle();
        await tester.tap(_inList('Lisbon'));
        await tester.pumpAndSettle();

        expect(typed, <String>['lis', '']);
      });

      testWidgets('reports the label a value from outside writes, once the frame is over', (
        WidgetTester tester,
      ) async {
        final List<String> typed = <String>[];
        String? value = 'seoul';
        List<String> values = const <String>['seoul'];
        late StateSetter update;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                update = setState;

                // A caller that keeps the query in its own state, which it
                // cannot set while it is being built.
                void follow(String query) => setState(() => typed.add(query));

                return Column(
                  children: <Widget>[
                    PlCombobox<String>(
                      options: _cities,
                      value: value,
                      onChanged: (String? next) => setState(() => value = next),
                      onQueryChanged: follow,
                      clearable: true,
                    ),
                    PlCombobox<String>.multiple(
                      options: _cities,
                      value: values,
                      onChanged: (List<String> next) => setState(() => values = next),
                      onQueryChanged: follow,
                    ),
                  ],
                );
              },
            ),
          ),
        );

        final EditableText editor = tester.widget<EditableText>(find.byType(EditableText).first);

        update(() => value = 'lisbon');
        await tester.pump();

        expect(editor.controller.text, 'Lisbon');
        expect(typed, <String>['Lisbon']);

        // A `multiple` field's text is its query, which the set leaves alone.
        typed.clear();
        update(() => values = const <String>['seoul', 'lisbon']);
        await tester.pumpAndSettle();
        expect(typed, isEmpty);

        // A value the field wrote itself has been reported already.
        await tester.tap(_adornment('Clear'));
        await tester.pumpAndSettle();

        expect(value, isNull);
        expect(editor.controller.text, isEmpty);
        expect(typed, <String>['']);
      });

      testWidgets('writes and reports a new label for the value it holds, until a query is typed', (
        WidgetTester tester,
      ) async {
        final List<String> typed = <String>[];
        String seoul = 'Seoul';
        late StateSetter update;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                update = setState;

                return PlCombobox<String>(
                  options: <PlComboboxOption<String>>[
                    PlComboboxOption<String>(value: 'seoul', label: seoul),
                    ..._cities.skip(1),
                  ],
                  value: 'seoul',
                  onChanged: (String? _) {},
                  onQueryChanged: (String query) => setState(() => typed.add(query)),
                );
              },
            ),
          ),
        );

        final EditableText editor = tester.widget<EditableText>(find.byType(EditableText));

        update(() => seoul = 'Seoul City');
        await tester.pump();

        expect(editor.controller.text, 'Seoul City');
        expect(typed, <String>['Seoul City']);

        // With the list open on every row, which it goes on listing.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        update(() => seoul = 'Seoul Special City');
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Seoul Special City');
        expect(_listed(tester), <String>['Seoul Special City', 'Lisbon', 'Quito']);

        // But not over a query the reader has typed.
        tester.testTextInput.enterText('Se');
        await tester.pumpAndSettle();
        update(() => seoul = 'Soul');
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Se');
        expect(typed.last, 'Se');
      });

      testWidgets('writes a new label over text emptied in one go, which is not a query', (
        WidgetTester tester,
      ) async {
        String seoul = 'Seoul';
        late StateSetter update;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                update = setState;

                // A parent that keeps its value when the text is emptied.
                return PlCombobox<String>(
                  options: <PlComboboxOption<String>>[
                    PlComboboxOption<String>(value: 'seoul', label: seoul),
                    ..._cities.skip(1),
                  ],
                  value: 'seoul',
                  onChanged: (String? _) {},
                );
              },
            ),
          ),
        );

        final EditableText editor = tester.widget<EditableText>(find.byType(EditableText));

        // With the list closed.
        await tester.showKeyboard(find.byType(EditableText));
        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        expect(find.byType(SingleChildScrollView), findsNothing);

        update(() => seoul = 'Seoul City');
        await tester.pump();

        expect(editor.controller.text, 'Seoul City');

        // And with it open on every row, which it goes on listing.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        update(() => seoul = 'Seoul Special City');
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Seoul Special City');
        expect(_listed(tester), <String>['Seoul Special City', 'Lisbon', 'Quito']);

        // A query the reader has typed is theirs until the list closes, even
        // once they have deleted it.
        tester.testTextInput.enterText('Se');
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        update(() => seoul = 'Soul');
        await tester.pumpAndSettle();

        expect(editor.controller.text, isEmpty);

        // Closing the list spends it.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        expect(editor.controller.text, 'Soul');

        update(() => seoul = 'Seoul');
        await tester.pump();

        expect(editor.controller.text, 'Seoul');
      });

      testWidgets('writes a value handed in to a focused field, until a query is typed', (
        WidgetTester tester,
      ) async {
        String value = 'seoul';
        String lisbon = 'Lisbon';
        late StateSetter update;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                update = setState;

                return PlCombobox<String>(
                  options: <PlComboboxOption<String>>[
                    _cities.first,
                    PlComboboxOption<String>(value: 'lisbon', label: lisbon),
                  ],
                  value: value,
                  onChanged: (String? _) {},
                );
              },
            ),
          ),
        );

        final EditableText editor = tester.widget<EditableText>(find.byType(EditableText));

        // With the focus and the list closed.
        await tester.showKeyboard(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(find.byType(SingleChildScrollView), findsNothing);

        update(() => value = 'lisbon');
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Lisbon');

        // And with the list open on every row, which it goes on listing.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        update(() => value = 'seoul');
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Seoul');
        expect(_listed(tester), <String>['Seoul', 'Lisbon']);

        // But not over a query the reader has typed, which stays theirs.
        tester.testTextInput.enterText('Li');
        await tester.pumpAndSettle();
        update(() => value = 'lisbon');
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Li');

        // Closing the list spends it, and the field shows what it holds.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Lisbon');

        // The new label of the option it holds is written in as well.
        update(() => lisbon = 'Lisboa');
        await tester.pumpAndSettle();

        expect(editor.controller.text, 'Lisboa');
      });

      testWidgets('says so when nothing matched and nothing may be added', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
        );

        await tester.enterText(find.byType(EditableText), 'nowhere');
        await tester.pumpAndSettle();

        expect(find.text('Nothing here'), findsOneWidget);
      });

      testWidgets('shows only as many rows as it was allowed', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {}, limit: 1),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(find.text('Seoul'), findsOneWidget);
        expect(find.text('Lisbon'), findsNothing);
      });
    });

    group('filter', () {
      testWidgets('keeps every option as given when it keeps everything', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _searched,
              value: null,
              onChanged: (String? _) {},
              filter: (_, _) => true,
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'mario');
        await tester.pumpAndSettle();

        expect(_listed(tester), <String>['슈퍼 마리오', '마리오 카트']);
      });

      testWidgets(
        'keeps every option of a `multiple` field, with the row that offers the query after them',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            _host(
              PlCombobox<String>.multiple(
                options: _searched,
                value: const <String>[],
                onChanged: (List<String> _) {},
                onCreate: (String query) => query,
                filter: (_, _) => true,
              ),
            ),
          );

          await tester.enterText(find.byType(EditableText), 'mario');
          await tester.pumpAndSettle();

          expect(_listed(tester), <String>['슈퍼 마리오', '마리오 카트', 'Add “mario”']);
        },
      );

      testWidgets(
        'is asked about each option with the trimmed query, and keeps the row that offers it',
        (WidgetTester tester) async {
          final List<(String, String)> asked = <(String, String)>[];

          await tester.pumpWidget(
            _host(
              PlCombobox<String>(
                options: _cities,
                value: null,
                onChanged: (String? _) {},
                onCreate: (String query) => query,
                filter: (PlComboboxOption<String> option, String query) {
                  asked.add((option.value, query));

                  return option.value.startsWith(query);
                },
              ),
            ),
          );

          await tester.enterText(find.byType(EditableText), ' se ');
          await tester.pumpAndSettle();

          expect(_listed(tester), <String>['Seoul', 'Add “se”']);
          expect(asked, contains(('lisbon', 'se')));
        },
      );
    });

    group('autoHighlight', () {
      /// A combobox whose options the test hands in after the query, as a
      /// server answers one, reporting what it takes into [taken].
      Future<void Function(List<PlComboboxOption<String>>)> searching(
        WidgetTester tester,
        List<String?> taken, {
        required PlComboboxHighlight autoHighlight,
      }) async {
        List<PlComboboxOption<String>> options = const <PlComboboxOption<String>>[];
        late StateSetter rebuild;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                rebuild = setState;

                return PlCombobox<String>(
                  options: options,
                  value: null,
                  onChanged: taken.add,
                  filter: (_, _) => true,
                  autoHighlight: autoHighlight,
                );
              },
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.enterText(find.byType(EditableText), 'mario');
        await tester.pumpAndSettle();
        expect(find.text('Nothing here'), findsOneWidget);

        return (List<PlComboboxOption<String>> next) => rebuild(() => options = next);
      }

      testWidgets('lights the first row of a list filled after the query changed, with `always`, '
          'and Enter takes it', (WidgetTester tester) async {
        final List<String?> taken = <String?>[];
        final answer = await searching(tester, taken, autoHighlight: PlComboboxHighlight.always);

        answer(_searched);
        await tester.pumpAndSettle();
        expect(_lit(tester), '슈퍼 마리오');

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, <String?>['super-mario']);
      });

      testWidgets('keeps the list and the query on Enter while it has no rows, with `always`, '
          'and takes the first row once they arrive', (WidgetTester tester) async {
        final List<String?> taken = <String?>[];
        final answer = await searching(tester, taken, autoHighlight: PlComboboxHighlight.always);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Nothing here'), findsOneWidget);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'mario');

        answer(_searched);
        await tester.pumpAndSettle();
        expect(_lit(tester), '슈퍼 마리오');

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, <String?>['super-mario']);
      });

      testWidgets('lights the first row of a list filled after the query changed, by default, '
          'and Enter takes it', (WidgetTester tester) async {
        final List<String?> taken = <String?>[];
        final answer = await searching(tester, taken, autoHighlight: PlComboboxHighlight.query);

        answer(_searched);
        await tester.pumpAndSettle();
        expect(_lit(tester), '슈퍼 마리오');

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, <String?>['super-mario']);
      });

      testWidgets('lights no row of a list filled after the query changed, with `none`', (
        WidgetTester tester,
      ) async {
        final List<String?> taken = <String?>[];
        final answer = await searching(tester, taken, autoHighlight: PlComboboxHighlight.none);

        answer(_searched);
        await tester.pumpAndSettle();
        expect(_lit(tester), isNull);

        // With rows and none lit, Enter closes the list and takes nothing.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, isEmpty);
        expect(_inList('슈퍼 마리오'), findsNothing);
      });

      testWidgets('lights no row of options that arrive once the query is emptied, by default', (
        WidgetTester tester,
      ) async {
        final List<String?> taken = <String?>[];
        final answer = await searching(tester, taken, autoHighlight: PlComboboxHighlight.query);

        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();

        answer(_searched);
        await tester.pumpAndSettle();
        expect(_inList('슈퍼 마리오'), findsOneWidget);
        expect(_lit(tester), isNull);
      });

      testWidgets('lights the first row as the list opens, with `always`', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              autoHighlight: PlComboboxHighlight.always,
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(_lit(tester), 'Seoul');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();

        expect(_lit(tester), 'Lisbon');
      });

      testWidgets('lights nothing as the query changes with `none`', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              autoHighlight: PlComboboxHighlight.none,
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'lis');
        await tester.pumpAndSettle();

        expect(_inList('Lisbon'), findsOneWidget);
        expect(_lit(tester), isNull);
      });
    });

    group('a chosen value the options no longer hold', () {
      /// A field whose options the test swaps, holding what it is given.
      Future<void Function(List<PlComboboxOption<String>>)> swapping(
        WidgetTester tester,
        Widget Function(List<PlComboboxOption<String>> options) field,
      ) async {
        List<PlComboboxOption<String>> options = _searched;
        late StateSetter rebuild;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                rebuild = setState;

                return field(options);
              },
            ),
          ),
        );

        return (List<PlComboboxOption<String>> next) => rebuild(() => options = next);
      }

      testWidgets('keeps the label on its chip', (WidgetTester tester) async {
        final swap = await swapping(
          tester,
          (List<PlComboboxOption<String>> options) => PlCombobox<String>.multiple(
            options: options,
            value: const <String>['super-mario'],
            onChanged: (List<String> _) {},
          ),
        );

        swap(const <PlComboboxOption<String>>[]);
        await tester.pumpAndSettle();

        expect(
          find.descendant(of: find.byType(PlChip), matching: find.text('슈퍼 마리오')),
          findsOneWidget,
        );
        expect(find.text('super-mario'), findsNothing);
      });

      testWidgets('keeps the label of a row taken from options a new query empties', (
        WidgetTester tester,
      ) async {
        List<String> values = <String>[];
        String query = '';

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>.multiple(
                options: query == 'mario' ? _searched : const <PlComboboxOption<String>>[],
                value: values,
                onChanged: (List<String> next) => setState(() => values = next),
                onQueryChanged: (String next) => setState(() => query = next),
                filter: (_, _) => true,
              ),
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.enterText(find.byType(EditableText), 'mario');
        await tester.pumpAndSettle();
        await tester.tap(_inList('마리오 카트'));
        await tester.pumpAndSettle();

        expect(values, <String>['mario-kart']);
        expect(
          find.descendant(of: find.byType(PlChip), matching: find.text('마리오 카트')),
          findsOneWidget,
        );
        expect(find.text('mario-kart'), findsNothing);
      });

      testWidgets('keeps the label in a single field', (WidgetTester tester) async {
        final swap = await swapping(
          tester,
          (List<PlComboboxOption<String>> options) =>
              PlCombobox<String>(options: options, value: 'super-mario', onChanged: (String? _) {}),
        );

        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, '슈퍼 마리오');

        swap(const <PlComboboxOption<String>>[]);
        await tester.pumpAndSettle();

        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, '슈퍼 마리오');
      });
    });

    group('content', () {
      const Key row = ValueKey<String>('mario-row');
      const List<PlComboboxOption<String>> archives = <PlComboboxOption<String>>[
        PlComboboxOption<String>(
          value: 'mario',
          label: 'Mario',
          content: Row(
            key: row,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[Text('Mario'), Text(' v1.2')],
          ),
        ),
        PlComboboxOption<String>(value: 'zelda', label: 'Zelda'),
      ];

      testWidgets('draws an option’s content in its row', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: archives, value: null, onChanged: (String? _) {})),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(of: find.byType(SingleChildScrollView), matching: find.byKey(row)),
          findsOneWidget,
        );
        expect(_listed(tester), <String>['Mario', ' v1.2', 'Zelda']);
      });

      testWidgets('writes the label into the field once the row is taken', (
        WidgetTester tester,
      ) async {
        String? value;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>(
                options: archives,
                value: value,
                onChanged: (String? next) => setState(() => value = next),
              ),
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(row));
        await tester.pumpAndSettle();

        expect(value, 'mario');
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'Mario');
      });

      testWidgets('puts the label on the chip', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: archives,
              value: const <String>['mario'],
              onChanged: (List<String> _) {},
            ),
          ),
        );

        expect(
          find.descendant(of: find.byType(PlChip), matching: find.text('Mario')),
          findsOneWidget,
        );
        expect(find.byKey(row), findsNothing);
      });

      testWidgets('filters by the label rather than by the content', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: archives, value: null, onChanged: (String? _) {})),
        );

        await tester.enterText(find.byType(EditableText), 'v1.2');
        await tester.pumpAndSettle();

        expect(find.text('Nothing here'), findsOneWidget);
        expect(find.byKey(row), findsNothing);
      });
    });

    group('the highlight', () {
      testWidgets('lights no row as a press opens the list with nothing chosen', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _more, value: null, onChanged: (String? _) {})),
        );

        // A press on the text, and one on the chevron.
        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(_listed(tester), isNotEmpty);
        expect(_lit(tester), isNull);

        // From there up is the last row, rather than one short of it.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump();
        expect(_lit(tester), 'Rome');

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        expect(_lit(tester), isNull);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(_lit(tester), 'Seoul');

        // Opened from the keyboard, the first row is lit straight away.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Seoul');
      });

      testWidgets('opens on the last row from the up arrow, with nothing chosen', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _more, value: null, onChanged: (String? _) {})),
        );

        tester.widget<EditableText>(find.byType(EditableText)).focusNode.requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        expect(_lit(tester), 'Rome');

        // The last row cannot be taken here, and the one above it is lit.
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              key: const ValueKey<String>('cities'),
              options: _cities,
              value: null,
              onChanged: (String? _) {},
            ),
          ),
        );
        tester.widget<EditableText>(find.byType(EditableText)).focusNode.requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        expect(_lit(tester), 'Lisbon');
      });

      testWidgets('stops on a row that cannot be taken, and takes nothing from it', (
        WidgetTester tester,
      ) async {
        final List<String?> taken = <String?>[];

        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _more, value: null, onChanged: taken.add)),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();

        for (final String row in <String>['Seoul', 'Lisbon', 'Quito']) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
          expect(_lit(tester), row);
        }

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, isEmpty);
        expect(_lit(tester), 'Quito');

        // And from the row under it, back up onto it.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump();
        expect(_lit(tester), 'Quito');
      });

      testWidgets('lights the first row as the text changes, even one that cannot be taken', (
        WidgetTester tester,
      ) async {
        final List<String?> taken = <String?>[];

        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _more, value: null, onChanged: taken.add)),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();

        // Quito, which cannot be taken, and Porto under it.
        tester.testTextInput.enterText('to');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Quito', 'Porto']);
        expect(_lit(tester), 'Quito');

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(taken, isEmpty);

        // The only row there is, all the same.
        tester.testTextInput.enterText('qu');
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Quito');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(_lit(tester), 'Quito');

        tester.testTextInput.enterText('por');
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Porto');
      });

      testWidgets('keeps the light where it was as the text is emptied', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _more, value: null, onChanged: (String? _) {})),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('r');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Porto', 'Rome']);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(_lit(tester), 'Rome');

        // The second row of the whole list, where the light was, rather than
        // the first.
        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito', 'Osaka', 'Porto', 'Rome']);
        expect(_lit(tester), 'Lisbon');
      });

      testWidgets('lights the first chosen row of a `multiple` list as its text is emptied', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _more,
              value: const <String>['rome', 'osaka'],
              onChanged: (List<String> _) {},
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('r');
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Porto');

        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Osaka');
      });

      testWidgets('follows the pointer onto any row, and goes out as it leaves them', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);

        await mouse.moveTo(tester.getCenter(_inList('Lisbon')));
        await tester.pump();
        expect(_lit(tester), 'Lisbon');

        await mouse.moveTo(tester.getCenter(_inList('Quito')));
        await tester.pump();
        expect(_lit(tester), 'Quito');

        await mouse.moveTo(Offset.zero);
        await tester.pump();
        expect(_lit(tester), isNull);
        expect(_inList('Lisbon'), findsOneWidget);
      });

      testWidgets('keeps the row the keys chose as the list scrolls under a resting pointer', (
        WidgetTester tester,
      ) async {
        final List<int?> taken = <int?>[];

        await tester.pumpWidget(
          _host(
            PlCombobox<int>(
              options: <PlComboboxOption<int>>[
                for (int i = 0; i < 30; i += 1) PlComboboxOption<int>(value: i, label: 'Option $i'),
              ],
              value: null,
              onChanged: taken.add,
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(find.text('Option 2')));
        await tester.pump();

        // Down from the row the pointer lit, past the foot of the list, which
        // scrolls other rows under the pointer as it follows the keys.
        for (int i = 0; i < 15; i += 1) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
        }

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, <int?>[17]);

        // Nor does a list opening under it light the row it lands on.
        taken.clear();
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, isEmpty);

        // A pointer that moves again lights the row it is on.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await mouse.moveTo(tester.getCenter(find.text('Option 5')));
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, <int?>[5]);
      });

      testWidgets('opens a `multiple` list on its first chosen row, and keeps the row just taken', (
        WidgetTester tester,
      ) async {
        List<String> values = <String>['osaka', 'lisbon'];

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>.multiple(
                options: _more,
                value: values,
                onChanged: (List<String> next) => setState(() => values = next),
              ),
            ),
          ),
        );

        // The first chosen row down the list, not the first value in the set.
        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Lisbon');

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Lisbon');

        // Three rows down, stopping on the one that cannot be taken.
        for (int i = 0; i < 3; i += 1) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
        }
        expect(_lit(tester), 'Porto');

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(values, <String>['osaka', 'lisbon', 'porto']);
        expect(_lit(tester), 'Porto');

        // After a query, where the whole list puts the row once it is spent.
        tester.testTextInput.enterText('rom');
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(values, <String>['osaka', 'lisbon', 'porto', 'rome']);
        expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito', 'Osaka', 'Porto', 'Rome']);
        expect(_lit(tester), 'Rome');
      });

      testWidgets('opens on a chosen row that cannot be taken, by a press and by the keys', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _more, value: 'quito', onChanged: (String? _) {})),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Quito');

        // Down and up alike, rather than the row after or before it.
        for (final LogicalKeyboardKey key in <LogicalKeyboardKey>[
          LogicalKeyboardKey.arrowDown,
          LogicalKeyboardKey.arrowUp,
        ]) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(_listed(tester), isEmpty);

          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          expect(_lit(tester), 'Quito');
        }

        // With `multiple`, the first chosen row down the list is the one that
        // cannot be taken.
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              key: const ValueKey<String>('multiple'),
              options: _more,
              value: const <String>['porto', 'quito'],
              onChanged: (List<String> _) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(_lit(tester), 'Quito');
      });
    });

    group('a value the list does not have', () {
      testWidgets('offers what was typed as its own row', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              onCreate: (String query) => query,
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'Osaka');
        await tester.pumpAndSettle();

        expect(find.text('Add “Osaka”'), findsOneWidget);
      });

      testWidgets('commits it when that row is taken', (WidgetTester tester) async {
        String? chosen;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? next) => chosen = next,
              onCreate: (String query) => query,
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'Osaka');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add “Osaka”'));
        await tester.pumpAndSettle();

        expect(chosen, equals('Osaka'));
      });

      testWidgets('offers nothing extra once the text names an option', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              onCreate: (String query) => query,
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'Lisbon');
        await tester.pumpAndSettle();

        expect(find.textContaining('Add'), findsNothing);
      });

      testWidgets('says it in the caller’s own words', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              onCreate: (String query) => query,
              customLabel: (String query) => Text('Create $query'),
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'Osaka');
        await tester.pumpAndSettle();

        expect(find.text('Create Osaka'), findsOneWidget);
      });

      testWidgets('offers nothing at all without `onCreate`', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
        );

        await tester.enterText(find.byType(EditableText), 'Osaka');
        await tester.pumpAndSettle();

        expect(find.textContaining('Add'), findsNothing);
      });
    });

    group('multiple', () {
      testWidgets('holds more than one value, as chips', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul', 'lisbon'],
              onChanged: (List<String> _) {},
            ),
          ),
        );

        expect(find.byType(PlChip), findsNWidgets(2));
        expect(find.text('Seoul'), findsOneWidget);
        expect(find.text('Lisbon'), findsOneWidget);
      });

      testWidgets('still takes the set as `values`, the name it had before `value`', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              // The old name, kept working until it is removed.
              // ignore: deprecated_member_use_from_same_package
              values: const <String>['seoul', 'lisbon'],
              onChanged: (List<String> _) {},
            ),
          ),
        );

        expect(find.byType(PlChip), findsNWidgets(2));
      });

      test('asks for the set once, by one of its two names', () {
        expect(
          () => PlCombobox<String>.multiple(options: _cities, onChanged: (List<String> _) {}),
          throwsAssertionError,
        );
        expect(
          () => PlCombobox<String>.multiple(
            options: _cities,
            value: const <String>['seoul'],
            // ignore: deprecated_member_use_from_same_package
            values: const <String>['lisbon'],
          ),
          throwsAssertionError,
        );
      });

      testWidgets('draws the chips of a disabled field at the one fade the field is drawn at', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul', 'lisbon'],
              onChanged: (List<String> _) {},
              disabled: true,
            ),
          ),
        );

        // The field's own fade, and not a second one of the chip's, which
        // would draw it at a quarter.
        for (final String city in <String>['Seoul', 'Lisbon']) {
          expect(_opacityOf(tester, find.text(city)), disabledOpacity);
          expect(_drainsOf(tester, find.text(city)), 1);
        }
      });

      testWidgets('still draws the chips of a disabled field as a disabled chip is drawn', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const PlChip(disabled: true, child: Text('Draft')),
                PlCombobox<String>.multiple(
                  options: _cities,
                  value: const <String>['seoul'],
                  onChanged: (List<String> _) {},
                  disabled: true,
                ),
                PlCombobox<String>.multiple(
                  options: _cities,
                  value: const <String>['lisbon'],
                  onChanged: (List<String> _) {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // The neutral ink of a disabled chip, not the accent a live one takes.
        expect(_inkOf(tester, 'Seoul'), _inkOf(tester, 'Draft'));
        expect(_inkOf(tester, 'Seoul'), isNot(_inkOf(tester, 'Lisbon')));
      });

      testWidgets('draws the chips of a live field unfaded', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul', 'lisbon'],
              onChanged: (List<String> _) {},
            ),
          ),
        );

        for (final String city in <String>['Seoul', 'Lisbon']) {
          expect(_opacityOf(tester, find.text(city)), 1);
          expect(_drainsOf(tester, find.text(city)), 0);
        }
      });

      testWidgets('still fades a chip disabled on its own, outside a field', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(_host(const PlChip(disabled: true, child: Text('Draft'))));

        expect(_opacityOf(tester, find.text('Draft')), disabledOpacity);
        expect(_drainsOf(tester, find.text('Draft')), 1);
      });

      testWidgets('reports the whole set', (WidgetTester tester) async {
        List<String>? reported;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul'],
              onChanged: (List<String> next) => reported = next,
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lisbon'));
        await tester.pumpAndSettle();

        expect(reported, equals(<String>['seoul', 'lisbon']));
      });

      testWidgets('names each chip’s × after its chip', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul'],
              onChanged: (List<String> _) {},
            ),
          ),
        );

        expect(_adornment('Remove Seoul'), findsOneWidget);
      });

      testWidgets('takes a value off when its × is pressed', (WidgetTester tester) async {
        List<String>? reported;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul', 'lisbon'],
              onChanged: (List<String> next) => reported = next,
            ),
          ),
        );

        await tester.tap(_adornment('Remove Seoul'));
        await tester.pumpAndSettle();

        expect(reported, equals(<String>['lisbon']));
      });

      testWidgets('takes a press from 24px square round a chip’s ×', (WidgetTester tester) async {
        var removed = 0;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              // Its chips are the smallest there are.
              size: PlassSize.sm,
              options: _cities,
              value: const <String>['seoul'],
              onChanged: (List<String> _) => removed += 1,
            ),
          ),
        );

        final Rect mark = tester.getRect(_adornment('Remove Seoul'));

        // Just outside the drawn ×, before it and under it.
        await tester.tapAt(mark.center - Offset(mark.width / 2 + 3, 0));
        await tester.pumpAndSettle();
        await tester.tapAt(mark.center + Offset(0, mark.height / 2 + 3));
        await tester.pumpAndSettle();

        expect(removed, 2);
      });

      testWidgets('puts out the light on the row of a chip taken off with its ×', (
        WidgetTester tester,
      ) async {
        final ValueNotifier<List<String>> held = ValueNotifier<List<String>>(<String>[
          'seoul',
          'lisbon',
        ]);
        addTearDown(held.dispose);

        await tester.pumpWidget(
          _host(
            ValueListenableBuilder<List<String>>(
              valueListenable: held,
              builder: (BuildContext context, List<String> chosen, Widget? child) =>
                  PlCombobox<String>.multiple(
                    options: _more,
                    value: chosen,
                    onChanged: (List<String> next) => held.value = next,
                  ),
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();

        // The list opens on the first chosen row down the list.
        expect(_lit(tester), 'Seoul');

        await tester.tap(_adornment('Remove Seoul'));
        await tester.pumpAndSettle();

        expect(held.value, <String>['lisbon']);
        expect(_lit(tester), isNull);

        // Left lit, Enter put the chip straight back.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(held.value, <String>['lisbon']);
      });

      group('the chips from the keyboard', () {
        /// Puts a field holding [values] after a focus stop of its own, which
        /// holds the focus, with its chips coming off as they would for a
        /// caller.
        Future<ValueNotifier<List<String>>> pumpAfterStop(
          WidgetTester tester,
          List<String> values,
        ) async {
          final FocusNode before = FocusNode(debugLabel: 'before');
          final ValueNotifier<List<String>> held = ValueNotifier<List<String>>(values);
          addTearDown(before.dispose);
          addTearDown(held.dispose);

          await tester.pumpWidget(
            _host(
              afterFocusStop(
                before,
                ValueListenableBuilder<List<String>>(
                  valueListenable: held,
                  builder: (BuildContext context, List<String> chosen, Widget? child) =>
                      PlCombobox<String>.multiple(
                        options: _more,
                        value: chosen,
                        onChanged: (List<String> next) => held.value = next,
                      ),
                ),
              ),
            ),
          );
          before.requestFocus();
          await tester.pump();

          return held;
        }

        /// Whether the chip for [city] holds the focus.
        bool onChip(WidgetTester tester, String city) {
          return tester
              .widgetList<Focus>(
                find.ancestor(of: find.text(city).first, matching: find.byType(Focus)),
              )
              .any(
                (Focus focus) =>
                    (focus.focusNode?.debugLabel ?? '') == 'PlCombobox chip' &&
                    focus.focusNode!.hasPrimaryFocus,
              );
        }

        /// Whether the text holds the focus.
        bool onText(WidgetTester tester) {
          return tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;
        }

        Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
        }

        testWidgets('leaves the chips and their ×s out of the Tab order', (
          WidgetTester tester,
        ) async {
          await pumpAfterStop(tester, <String>['seoul', 'lisbon']);

          // Straight to the text, as Base UI's chips and ×s are `tabIndex: -1`.
          await press(tester, LogicalKeyboardKey.tab);

          expect(onText(tester), isTrue);
        });

        testWidgets('walks the chips with the arrows from the start of the text', (
          WidgetTester tester,
        ) async {
          await pumpAfterStop(tester, <String>['seoul', 'lisbon']);
          await press(tester, LogicalKeyboardKey.tab);

          await press(tester, LogicalKeyboardKey.arrowLeft);
          expect(onChip(tester, 'Lisbon'), isTrue);

          await press(tester, LogicalKeyboardKey.arrowLeft);
          expect(onChip(tester, 'Seoul'), isTrue);

          // Past the first chip, and past the last, the focus goes back to the
          // text, as Base UI's chip sends it.
          await press(tester, LogicalKeyboardKey.arrowLeft);
          expect(onText(tester), isTrue);

          await press(tester, LogicalKeyboardKey.arrowLeft);
          await press(tester, LogicalKeyboardKey.arrowRight);
          expect(onText(tester), isTrue);
        });

        testWidgets(
          'takes a chip off with Backspace or Delete, and moves to the one in its place',
          (WidgetTester tester) async {
            final ValueNotifier<List<String>> held = await pumpAfterStop(tester, <String>[
              'seoul',
              'lisbon',
              'osaka',
            ]);
            await press(tester, LogicalKeyboardKey.tab);
            await press(tester, LogicalKeyboardKey.arrowLeft);
            await press(tester, LogicalKeyboardKey.arrowLeft);
            expect(onChip(tester, 'Lisbon'), isTrue);

            await press(tester, LogicalKeyboardKey.backspace);

            expect(held.value, <String>['seoul', 'osaka']);
            expect(onChip(tester, 'Osaka'), isTrue);

            // The last one taken off hands the focus to the one before it.
            await press(tester, LogicalKeyboardKey.delete);

            expect(held.value, <String>['seoul']);
            expect(onChip(tester, 'Seoul'), isTrue);
          },
        );

        testWidgets('takes the last chip off with Backspace in an empty field', (
          WidgetTester tester,
        ) async {
          final ValueNotifier<List<String>> held = await pumpAfterStop(tester, <String>[
            'seoul',
            'lisbon',
          ]);
          await press(tester, LogicalKeyboardKey.tab);

          await press(tester, LogicalKeyboardKey.backspace);

          expect(held.value, <String>['seoul']);
          expect(onText(tester), isTrue);
        });

        testWidgets('stays on a chip as a chip before it goes some other way', (
          WidgetTester tester,
        ) async {
          final ValueNotifier<List<String>> held = await pumpAfterStop(tester, <String>[
            'seoul',
            'lisbon',
            'osaka',
          ]);
          await press(tester, LogicalKeyboardKey.tab);
          await press(tester, LogicalKeyboardKey.arrowLeft);
          await press(tester, LogicalKeyboardKey.arrowLeft);
          expect(onChip(tester, 'Lisbon'), isTrue);

          // Each chip is kept by its value, and not by its place in the row, so
          // the focus stays with Lisbon rather than with the chip that has
          // come into the place it held.
          held.value = <String>['lisbon', 'osaka'];
          await tester.pumpAndSettle();

          expect(onChip(tester, 'Lisbon'), isTrue);
          expect(onChip(tester, 'Osaka'), isFalse);
        });

        testWidgets('says on each chip that the field is disabled or read-only', (
          WidgetTester tester,
        ) async {
          final SemanticsHandle handle = tester.ensureSemantics();

          for (final bool disabled in <bool>[true, false]) {
            await tester.pumpWidget(
              _host(
                PlCombobox<String>.multiple(
                  key: ValueKey<bool>(disabled),
                  options: _more,
                  value: const <String>['seoul'],
                  disabled: disabled,
                  readOnly: !disabled,
                  onChanged: (List<String> _) {},
                ),
              ),
            );

            // As Base UI's chips carry `aria-disabled` or `aria-readonly`.
            expect(
              semanticsNodeLabelled(tester, 'Seoul'),
              disabled
                  ? isSemantics(hasEnabledState: true, isEnabled: false)
                  : isSemantics(isReadOnly: true),
              reason: disabled ? 'disabled' : 'read-only',
            );
          }

          handle.dispose();
        });

        testWidgets('goes to the text from a press, and leaves the list shut', (
          WidgetTester tester,
        ) async {
          final ValueNotifier<List<String>> held = await pumpAfterStop(tester, <String>[
            'seoul',
            'lisbon',
          ]);

          await tester.tap(_adornment('Remove Seoul'));
          await tester.pumpAndSettle();

          expect(held.value, <String>['lisbon']);
          expect(onText(tester), isTrue);
          expect(find.text('Quito'), findsNothing);
        });

        testWidgets('draws a set that holds one value twice, or holds the word `query`', (
          WidgetTester tester,
        ) async {
          await tester.pumpWidget(
            _host(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  PlCombobox<String>.multiple(
                    options: _cities,
                    value: const <String>['seoul', 'seoul'],
                    onChanged: (List<String> _) {},
                  ),
                  // The text beside the chips is kept by that word.
                  PlCombobox<String>.multiple(
                    options: _cities,
                    value: const <String>['query'],
                    onChanged: (List<String> _) {},
                  ),
                ],
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(PlChip), findsNWidgets(3));
        });
      });

      testWidgets('takes a chosen value back out when its row is taken again', (
        WidgetTester tester,
      ) async {
        List<String> values = <String>['seoul', 'lisbon'];

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>.multiple(
                options: _cities,
                value: values,
                onChanged: (List<String> next) => setState(() => values = next),
              ),
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await tester.tap(_inList('Seoul'));
        await tester.pumpAndSettle();

        expect(values, <String>['lisbon']);
        expect(_adornment('Remove Seoul'), findsNothing);
        expect(_inList('Seoul'), findsOneWidget);

        // The row stays lit, so Enter puts the value back, and takes it out
        // again the next time.
        expect(_lit(tester), 'Seoul');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(values, <String>['lisbon', 'seoul']);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(values, <String>['lisbon']);
      });

      testWidgets('empties the query after each pick, so the list stays open', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>[],
              onChanged: (List<String> _) {},
            ),
          ),
        );

        await tester.enterText(find.byType(EditableText), 'lis');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lisbon'));
        await tester.pumpAndSettle();

        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
      });

      testWidgets('takes one row after another with a mouse on a desktop, and stays open', (
        WidgetTester tester,
      ) async {
        // Where a press outside the text takes the focus out of it, and the list
        // goes with the focus. Put back however the test ends.
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

        try {
          List<String> values = <String>[];

          await tester.pumpWidget(
            TapRegionSurface(
              child: _host(
                StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) =>
                      PlCombobox<String>.multiple(
                        options: _cities,
                        value: values,
                        onChanged: (List<String> next) => setState(() => values = next),
                      ),
                ),
              ),
            ),
          );

          final EditableText editor = tester.widget<EditableText>(find.byType(EditableText));

          await tester.tap(find.byType(EditableText), kind: PointerDeviceKind.mouse);
          await tester.pumpAndSettle();

          await tester.tap(_inList('Seoul'), kind: PointerDeviceKind.mouse);
          await tester.pumpAndSettle();

          expect(values, <String>['seoul']);
          expect(editor.focusNode.hasFocus, isTrue);
          expect(_inList('Lisbon'), findsOneWidget);

          // And after a query, the row pressed rather than the one that takes
          // its place in the whole list.
          tester.testTextInput.enterText('lis');
          await tester.pumpAndSettle();
          await tester.tap(_inList('Lisbon'), kind: PointerDeviceKind.mouse);
          await tester.pumpAndSettle();

          expect(values, <String>['seoul', 'lisbon']);
          expect(editor.focusNode.hasFocus, isTrue);
          expect(_inList('Quito'), findsOneWidget);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    });

    group('a closed list', () {
      /// A combobox between a stop above it and a stop below it, under [mode],
      /// with the arrow keys a `WidgetsApp` gives, and the field focused
      /// without its list opening, as a reader arrives on a remote.
      Future<(FocusNode, FocusNode)> reach(WidgetTester tester, NavigationMode mode) async {
        final FocusNode before = FocusNode(debugLabel: 'before');
        final FocusNode after = FocusNode(debugLabel: 'after');
        addTearDown(before.dispose);
        addTearDown(after.dispose);

        await tester.pumpWidget(
          _host(
            inNavigationMode(
              mode,
              afterFocusStop(
                before,
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    PlCombobox<String>(options: _cities, value: null, onChanged: (String? next) {}),
                    Focus(focusNode: after, child: const SizedBox.square(dimension: 1)),
                  ],
                ),
              ),
            ),
          ),
        );
        tester.widget<EditableText>(find.byType(EditableText)).focusNode.requestFocus();
        await tester.pumpAndSettle();

        expect(holdsFocus(tester, find.byType(EditableText)), isTrue);
        expect(_inList('Seoul'), findsNothing);

        return (before, after);
      }

      for (final NavigationMode mode in NavigationMode.values) {
        testWidgets('opens on an arrow only in traditional navigation, ${mode.name}', (
          WidgetTester tester,
        ) async {
          final (FocusNode before, FocusNode after) = await reach(tester, mode);

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();

          if (mode == NavigationMode.traditional) {
            expect(_inList('Seoul'), findsOneWidget);
            expect(holdsFocus(tester, find.byType(EditableText)), isTrue);
          } else {
            // The arrows are how a remote moves from one control to the next,
            // so the list stays shut and the focus goes on that way.
            expect(_inList('Seoul'), findsNothing);
            expect(after.hasPrimaryFocus, isTrue);

            await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
            await tester.pumpAndSettle();
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
            await tester.pumpAndSettle();

            expect(_inList('Seoul'), findsNothing);
            expect(before.hasPrimaryFocus, isTrue);
          }
        });

        testWidgets('opens on Enter and on Select only in directional navigation, '
            '${mode.name}', (WidgetTester tester) async {
          await reach(tester, mode);

          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle();

          expect(
            _inList('Seoul'),
            mode == NavigationMode.directional ? findsOneWidget : findsNothing,
          );

          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(_inList('Seoul'), findsNothing);

          await tester.sendKeyEvent(LogicalKeyboardKey.select);
          await tester.pumpAndSettle();

          expect(
            _inList('Seoul'),
            mode == NavigationMode.directional ? findsOneWidget : findsNothing,
          );
        });
      }

      testWidgets('keeps the arrows while it is open, under directional navigation', (
        WidgetTester tester,
      ) async {
        final (FocusNode _, FocusNode after) = await reach(tester, NavigationMode.directional);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(_inList('Seoul'), findsOneWidget);

        expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown), isTrue);
        await tester.pump();

        expect(_lit(tester), 'Seoul');
        expect(after.hasFocus, isFalse);
      });
    });

    group('Enter', () {
      /// Gives the field the focus the way a reader does, by pressing it.
      Future<void> focus(WidgetTester tester) async {
        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
      }

      /// Types [query] and presses Enter on the keyboard.
      ///
      /// Both go through the connection the focus opened, never asking for the
      /// keyboard again, so a field that loses its connection fails here.
      Future<void> submit(WidgetTester tester, String query) async {
        expect(tester.testTextInput.hasAnyClients, isTrue);
        tester.testTextInput.enterText(query);
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      testWidgets('takes the lit row and leaves the field focused, so more can be taken', (
        WidgetTester tester,
      ) async {
        List<String> taken = <String>[];

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>.multiple(
                options: _cities,
                value: taken,
                onChanged: (List<String> next) => setState(() => taken = next),
              ),
            ),
          ),
        );

        await focus(tester);
        await submit(tester, 'lis');

        expect(taken, <String>['lisbon']);
        expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);

        await submit(tester, 'seo');

        expect(taken, <String>['lisbon', 'seoul']);
      });

      testWidgets('takes nothing once the list has been closed', (WidgetTester tester) async {
        final List<String?> taken = <String?>[];

        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: null, onChanged: taken.add)),
        );

        await focus(tester);
        tester.testTextInput.enterText('se');
        await tester.pumpAndSettle();
        expect(find.text('Seoul'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Seoul'), findsNothing);

        // The row that was lit is no longer on screen, and a press of Enter must
        // not commit something the reader can no longer see.
        expect(tester.testTextInput.hasAnyClients, isTrue);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(taken, isEmpty);
      });

      testWidgets('closes a list with rows and none lit, and puts the text back', (
        WidgetTester tester,
      ) async {
        final List<String?> taken = <String?>[];

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: 'seoul',
              onChanged: taken.add,
              autoHighlight: PlComboboxHighlight.none,
            ),
          ),
        );

        await focus(tester);
        tester.testTextInput.enterText('lis');
        await tester.pumpAndSettle();
        expect(_inList('Lisbon'), findsOneWidget);
        expect(_lit(tester), isNull);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(_inList('Lisbon'), findsNothing);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'Seoul');
        expect(taken, isEmpty);
      });

      testWidgets('keeps a list with no rows open, and the query in it', (
        WidgetTester tester,
      ) async {
        final List<String?> taken = <String?>[];

        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'seoul', onChanged: taken.add)),
        );

        await focus(tester);
        await submit(tester, 'zzz');

        expect(find.text('Nothing here'), findsOneWidget);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'zzz');
        expect(taken, isEmpty);
      });

      testWidgets('keeps a `multiple` list with no rows open, and the query in it', (
        WidgetTester tester,
      ) async {
        final List<List<String>> taken = <List<String>>[];

        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul'],
              onChanged: taken.add,
            ),
          ),
        );

        await focus(tester);
        await submit(tester, 'zzz');

        expect(find.text('Nothing here'), findsOneWidget);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'zzz');
        expect(taken, isEmpty);
      });

      testWidgets('puts the held label back when the caller refuses the row', (
        WidgetTester tester,
      ) async {
        final List<String?> asked = <String?>[];

        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'seoul', onChanged: asked.add)),
        );

        await focus(tester);
        await tester.tap(_inList('Lisbon'));
        await tester.pumpAndSettle();

        final EditableText editor = tester.widget<EditableText>(find.byType(EditableText));

        expect(asked, <String?>['lisbon']);
        expect(editor.controller.text, 'Seoul');
        expect(editor.focusNode.hasFocus, isTrue);
      });
    });

    group('Escape', () {
      /// Gives the field the focus without opening its list.
      Future<void> focus(WidgetTester tester) async {
        tester.widget<EditableText>(find.byType(EditableText)).focusNode.requestFocus();
        await tester.pumpAndSettle();
      }

      /// Presses Escape and reports whether it went past the field, to a
      /// handler round it.
      Future<bool> escape(WidgetTester tester, List<int> heard) async {
        final int before = heard.length;

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        return heard.length > before;
      }

      /// [child] with a handler round it that counts the Escapes reaching it,
      /// bound the way a route or a modal binds its own.
      Widget around(Widget child, List<int> heard) {
        return Actions(
          actions: <Type, Action<Intent>>{
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (DismissIntent intent) {
                heard.add(1);

                return null;
              },
            ),
          },
          child: child,
        );
      }

      testWidgets('closes the list, then goes on to what is round it, and keeps the value', (
        WidgetTester tester,
      ) async {
        final List<int> heard = <int>[];
        String? value = 'seoul';

        await tester.pumpWidget(
          _host(
            around(
              StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) => PlCombobox<String>(
                  options: _cities,
                  value: value,
                  onChanged: (String? next) => setState(() => value = next),
                ),
              ),
              heard,
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(_inList('Lisbon'), findsOneWidget);

        expect(await escape(tester, heard), isFalse);
        expect(_inList('Lisbon'), findsNothing);

        expect(await escape(tester, heard), isTrue);
        expect(value, 'seoul');
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'Seoul');
      });

      testWidgets('keeps the chips of a `multiple` field with its list closed', (
        WidgetTester tester,
      ) async {
        final List<int> heard = <int>[];
        final List<List<String>> reported = <List<String>>[];

        await tester.pumpWidget(
          _host(
            around(
              PlCombobox<String>.multiple(
                options: _cities,
                value: const <String>['seoul', 'lisbon'],
                onChanged: reported.add,
              ),
              heard,
            ),
          ),
        );

        await focus(tester);

        expect(await escape(tester, heard), isTrue);
        expect(reported, isEmpty);
      });

      testWidgets('lets go of the query and keeps the chips as Escape closes the list', (
        WidgetTester tester,
      ) async {
        final List<List<String>> reported = <List<String>>[];

        await tester.pumpWidget(
          _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul'],
              onChanged: reported.add,
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.enterText(find.byType(EditableText), 'lis');
        await tester.pumpAndSettle();
        expect(_inList('Lisbon'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(_inList('Lisbon'), findsNothing);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
        expect(reported, isEmpty);
      });

      testWidgets('closes a modal round a field that keeps its value', (WidgetTester tester) async {
        final List<bool> modal = <bool>[];
        final List<String?> reported = <String?>[];

        await tester.pumpWidget(
          host(
            PlModal(
              open: true,
              onOpenChanged: modal.add,
              title: const Text('Settings'),
              child: PlCombobox<String>(options: _cities, value: 'seoul', onChanged: reported.add),
            ),
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();
        await focus(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(modal, <bool>[false]);
        expect(reported, isEmpty);
      });

      testWidgets('closes the list, then empties the field with `clearOnEscape`, then goes on', (
        WidgetTester tester,
      ) async {
        final List<int> heard = <int>[];
        String? value = 'seoul';

        await tester.pumpWidget(
          _host(
            around(
              StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) => PlCombobox<String>(
                  options: _cities,
                  value: value,
                  clearOnEscape: true,
                  onChanged: (String? next) => setState(() => value = next),
                ),
              ),
              heard,
            ),
          ),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        expect(_inList('Lisbon'), findsOneWidget);

        expect(await escape(tester, heard), isFalse);
        expect(_inList('Lisbon'), findsNothing);
        expect(value, 'seoul');

        expect(await escape(tester, heard), isFalse);
        expect(value, isNull);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);

        expect(await escape(tester, heard), isTrue);
      });

      testWidgets('empties a `multiple` field with its list closed, with `clearOnEscape`', (
        WidgetTester tester,
      ) async {
        final List<int> heard = <int>[];
        List<String> values = <String>['seoul', 'lisbon'];

        await tester.pumpWidget(
          _host(
            around(
              StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) =>
                    PlCombobox<String>.multiple(
                      options: _cities,
                      value: values,
                      clearOnEscape: true,
                      onChanged: (List<String> next) => setState(() => values = next),
                    ),
              ),
              heard,
            ),
          ),
        );

        await focus(tester);

        expect(await escape(tester, heard), isFalse);
        expect(values, isEmpty);

        expect(await escape(tester, heard), isTrue);
      });

      testWidgets('empties the field in a modal with `clearOnEscape`, and then closes the modal', (
        WidgetTester tester,
      ) async {
        final List<bool> modal = <bool>[];
        String? value = 'seoul';

        await tester.pumpWidget(
          host(
            PlModal(
              open: true,
              onOpenChanged: modal.add,
              title: const Text('Settings'),
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) => PlCombobox<String>(
                  options: _cities,
                  value: value,
                  clearOnEscape: true,
                  onChanged: (String? next) => setState(() => value = next),
                ),
              ),
            ),
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();
        await focus(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(value, isNull);
        expect(modal, isEmpty);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(modal, <bool>[false]);
      });

      testWidgets('leaves the key to what is round a read-only field', (WidgetTester tester) async {
        final List<int> heard = <int>[];
        final List<String?> reported = <String?>[];

        await tester.pumpWidget(
          _host(
            around(
              PlCombobox<String>(
                options: _cities,
                value: 'seoul',
                readOnly: true,
                onChanged: reported.add,
              ),
              heard,
            ),
          ),
        );

        await focus(tester);

        expect(await escape(tester, heard), isTrue);
        expect(reported, isEmpty);
      });
    });

    group('clearing', () {
      testWidgets('empties a single value as its text is emptied', (WidgetTester tester) async {
        final List<String?> reported = <String?>[];

        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'seoul', onChanged: reported.add)),
        );

        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        tester.testTextInput.enterText('Seo');
        await tester.pumpAndSettle();

        expect(reported, isEmpty);

        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();

        expect(reported, <String?>[null]);
      });

      testWidgets('leaves a shut list shut as its text is emptied or left blank', (
        WidgetTester tester,
      ) async {
        String? value = 'seoul';

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>(
                options: _cities,
                value: value,
                onChanged: (String? next) => setState(() => value = next),
              ),
            ),
          ),
        );

        tester.widget<EditableText>(find.byType(EditableText)).focusNode.requestFocus();
        await tester.pumpAndSettle();
        expect(_listed(tester), isEmpty);

        // The whole label at once, as selecting it and deleting it does.
        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        expect(value, isNull);
        expect(_listed(tester), isEmpty);

        tester.testTextInput.enterText('  ');
        await tester.pumpAndSettle();
        expect(_listed(tester), isEmpty);

        // Something to look for opens it, and emptying it again leaves it open.
        tester.testTextInput.enterText(' li');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Lisbon']);

        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        expect(_listed(tester), <String>['Seoul', 'Lisbon', 'Quito']);
      });

      testWidgets('offers a × only when asked', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: 'seoul', onChanged: (String? _) {})),
        );

        expect(_adornment('Clear'), findsNothing);

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: 'seoul',
              onChanged: (String? _) {},
              clearable: true,
            ),
          ),
        );

        expect(_adornment('Clear'), findsOneWidget);
      });

      testWidgets('empties the field', (WidgetTester tester) async {
        String? chosen = 'seoul';
        var called = false;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: chosen,
              onChanged: (String? next) {
                called = true;
                chosen = next;
              },
              clearable: true,
            ),
          ),
        );

        await tester.tap(_adornment('Clear'));
        await tester.pumpAndSettle();

        expect(called, isTrue);
        expect(chosen, isNull);
      });

      testWidgets('takes a press from 24px square round the ×, and leaves the chevron its middle', (
        WidgetTester tester,
      ) async {
        var cleared = 0;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              // The smallest field, where the × is drawn furthest below 24px.
              size: PlassSize.xs,
              options: _cities,
              value: 'seoul',
              onChanged: (String? _) => cleared += 1,
              clearable: true,
            ),
          ),
        );

        final Rect mark = tester.getRect(_adornment('Clear'));
        final double across = mark.width / 2 + 3;
        final double down = mark.height / 2 + 3;

        // Just outside the drawn × on every side, and inside the square.
        for (final Offset offset in <Offset>[
          Offset(-across, 0),
          Offset(across, 0),
          Offset(0, -down),
          Offset(0, down),
        ]) {
          await tester.tapAt(mark.center + offset);
          await tester.pumpAndSettle();
        }

        expect(cleared, 4);
        expect(tester.widget<PlassAnchoredPortal>(find.byType(PlassAnchoredPortal)).open, isFalse);

        // The chevron keeps the size it is drawn at, and its middle is its own.
        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(cleared, 4);
        expect(tester.widget<PlassAnchoredPortal>(find.byType(PlassAnchoredPortal)).open, isTrue);
      });
    });

    group('accessibility', () {
      testWidgets('says a semanticLabel in place of its label rather than before it', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              semanticLabel: 'City',
              label: const Text('Where to'),
            ),
          ),
        );

        expect(
          semanticsOf(tester, find.byType(PlCombobox<String>)),
          isSemantics(label: 'City', isTextField: true, isExpanded: false),
        );

        handle.dispose();
      });

      testWidgets('is a text field that says whether the list is open', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              semanticLabel: 'City',
            ),
          ),
        );

        expect(
          semanticsOf(tester, find.byType(PlCombobox<String>)),
          isSemantics(label: 'City', isTextField: true, isExpanded: false),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(
          semanticsOf(tester, find.byType(PlCombobox<String>)),
          isSemantics(label: 'City', isTextField: true, isExpanded: true),
        );

        handle.dispose();
      });

      testWidgets('keeps its name and its tap, with the chevron and the × on nodes of their own', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        String? value;

        Widget build({bool disabled = false}) {
          return _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>(
                options: _cities,
                value: value,
                clearable: true,
                disabled: disabled,
                onChanged: (String? next) => setState(() => value = next),
                semanticLabel: 'City',
              ),
            ),
          );
        }

        SemanticsNode field() => semanticsOf(tester, find.byType(PlCombobox<String>));
        SemanticsNode text() => tester.getSemantics(find.byType(EditableText));
        bool open() => tester.widget<PlassAnchoredPortal>(find.byType(PlassAnchoredPortal)).open;

        void tap(SemanticsNode node) => node.owner!.performAction(node.id, SemanticsAction.tap);

        // With nothing chosen there is no ×, and the chevron alone was folded
        // into the text's node, which a screen reader met as a button named
        // "Open" whose tap was the chevron's.
        await tester.pumpWidget(build());

        final SemanticsNode chevron = semanticsNodeLabelled(tester, 'Open')!;

        expect(chevron.id, isNot(text().id));
        expect(
          chevron,
          isSemantics(
            label: 'Open',
            isButton: true,
            isTextField: false,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        // The text is the field's own node, so the name, the text and the tap
        // are one stop.
        expect(text().id, field().id);
        expect(
          field(),
          isSemantics(label: 'City', isTextField: true, isButton: false, hasTapAction: true),
        );

        // The field's tap is a press on the field: it opens the list, and
        // leaves an open one open.
        tap(field());
        await tester.pumpAndSettle();
        expect(open(), isTrue);

        tap(field());
        await tester.pumpAndSettle();
        expect(open(), isTrue);

        // The chevron's closes it.
        tap(semanticsNodeLabelled(tester, 'Open')!);
        await tester.pumpAndSettle();
        expect(open(), isFalse);

        // With a value, the × is a node of its own as well, and takes the value.
        value = 'seoul';
        await tester.pumpWidget(build());

        final SemanticsNode clear = semanticsNodeLabelled(tester, 'Clear')!;

        expect(clear.id, isNot(text().id));
        expect(
          clear,
          isSemantics(
            label: 'Clear',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(field(), isSemantics(label: 'City', isButton: false));

        tap(clear);
        await tester.pumpAndSettle();
        expect(value, isNull);

        // A disabled field's chevron is still a button of its own, one that
        // says it cannot be pressed, and the field is not a button and takes
        // no tap.
        await tester.pumpWidget(build(disabled: true));

        expect(
          semanticsNodeLabelled(tester, 'Open'),
          isSemantics(
            label: 'Open',
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
            hasTapAction: false,
          ),
        );
        expect(text().id, field().id);
        expect(
          field(),
          isSemantics(label: 'City', isTextField: true, isButton: false, hasTapAction: false),
        );

        handle.dispose();
      });

      testWidgets('is one node, with its name, the text it holds, its list and its tap', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        String? value = 'seoul';

        Widget build({bool readOnly = false}) {
          return _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => PlCombobox<String>(
                options: _cities,
                value: value,
                readOnly: readOnly,
                onChanged: (String? next) => setState(() => value = next),
                semanticLabel: 'City',
              ),
            ),
          );
        }

        SemanticsNode field() => semanticsOf(tester, find.byType(PlCombobox<String>));
        SemanticsNode text() => tester.getSemantics(find.byType(EditableText));

        // The editor's own node, which says it is a text field and holds the
        // text, was a second node under the named one, which took no focus: a
        // screen reader met the name and the chosen label as two stops.
        await tester.pumpWidget(build());

        expect(text().id, field().id);
        expect(semanticsTextFields(tester), hasLength(1));
        expect(
          field(),
          isSemantics(
            isTextField: true,
            label: 'City',
            value: 'Seoul',
            hasExpandedState: true,
            isExpanded: false,
            hasTapAction: true,
          ),
        );

        // Typed into, with its list open, it is still the one node.
        await tester.enterText(find.byType(EditableText), 'li');
        await tester.pumpAndSettle();

        expect(text().id, field().id);
        expect(semanticsTextFields(tester), hasLength(1));
        expect(
          field(),
          isSemantics(
            isTextField: true,
            isFocused: true,
            label: 'City',
            value: 'li',
            hasExpandedState: true,
            isExpanded: true,
            hasTapAction: true,
            hasSetTextAction: true,
          ),
        );

        // A read-only field too. Both nodes said read-only, which kept them
        // apart on its own.
        await tester.pumpWidget(build(readOnly: true));
        await tester.pumpAndSettle();

        expect(text().id, field().id);
        expect(semanticsTextFields(tester), hasLength(1));
        expect(field(), isSemantics(isTextField: true, isReadOnly: true, label: 'City'));

        handle.dispose();
      });

      testWidgets('keeps the chips’ words out of the text, with each chip on a node of its own', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();

        Widget build({String? semanticLabel, bool readOnly = false}) {
          return _host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: const <String>['seoul', 'lisbon'],
              onChanged: (List<String> _) {},
              semanticLabel: semanticLabel,
              readOnly: readOnly,
            ),
          );
        }

        SemanticsNode text() => tester.getSemantics(find.byType(EditableText));

        List<SemanticsNode> childrenOf(SemanticsNode node) {
          final List<SemanticsNode> children = <SemanticsNode>[];

          node.visitChildren((SemanticsNode child) {
            children.add(child);

            return true;
          });

          return children;
        }

        for (final String? semanticLabel in <String?>[null, 'Cities']) {
          // A chip that cannot be pressed forms no node, so its words were
          // folded into the text's, which a screen reader met as a text field
          // named after the chosen values, "Seoul Lisbon".
          await tester.pumpWidget(build(semanticLabel: semanticLabel));

          // The text is the field's own node, so the only name it carries is
          // the field's.
          expect(text().id, semanticsOf(tester, find.byType(PlCombobox<String>)).id);
          expect(
            text(),
            isSemantics(
              label: semanticLabel ?? '',
              isTextField: true,
              isButton: false,
              hasTapAction: true,
            ),
          );

          for (final String city in <String>['Seoul', 'Lisbon']) {
            final SemanticsNode chip = semanticsNodeLabelled(tester, city)!;

            expect(chip.id, isNot(text().id));
            expect(
              chip,
              isSemantics(label: city, isButton: false, isTextField: false, hasTapAction: false),
            );

            // The × stays a button of its own, inside its chip.
            expect(childrenOf(chip), hasLength(1));
            expect(
              childrenOf(chip).single,
              isSemantics(
                label: 'Remove $city',
                isButton: true,
                hasEnabledState: true,
                isEnabled: true,
                hasTapAction: true,
              ),
            );
          }
        }

        // A read-only field's chips have no ×, and are still nodes of their own.
        await tester.pumpWidget(build(semanticLabel: 'Cities', readOnly: true));

        expect(text().label, 'Cities');

        for (final String city in <String>['Seoul', 'Lisbon']) {
          final SemanticsNode chip = semanticsNodeLabelled(tester, city)!;

          expect(chip.id, isNot(text().id));
          expect(childrenOf(chip), isEmpty);
        }

        handle.dispose();
      });

      testWidgets('is named by its placeholder only while nothing else names it', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();

        SemanticsNode field() => semanticsOf(tester, find.byType(PlCombobox<String>));
        Iterable<String> saying(String words) =>
            semanticsLabels(tester).where((String label) => label.contains(words));

        // Named by nothing else, the field takes the placeholder's words as its
        // name, and keeps them once something is typed and the placeholder is
        // gone, as the React input does.
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              placeholder: 'Pick a city',
            ),
          ),
        );

        expect(field().label, 'Pick a city');
        expect(saying('Pick a city'), hasLength(1));

        await tester.enterText(find.byType(EditableText), 'zz');
        await tester.pumpAndSettle();

        expect(find.text('Pick a city'), findsNothing);
        expect(field().label, 'Pick a city');

        // A `semanticLabel` takes its place, and the placeholder is not read
        // beside it.
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              placeholder: 'Pick a city',
              semanticLabel: 'City',
            ),
          ),
        );
        await tester.enterText(find.byType(EditableText), '');
        await tester.pumpAndSettle();

        expect(find.text('Pick a city'), findsOneWidget);
        expect(field().label, 'City');
        expect(saying('Pick a city'), isEmpty);

        handle.dispose();
      });

      testWidgets('reads what its adornment says on a node of its own, not in its name', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              semanticLabel: 'City',
              startIcon: const Text('To'),
            ),
          ),
        );

        final SemanticsNode field = semanticsOf(tester, find.byType(PlCombobox<String>));
        final SemanticsNode text = tester.getSemantics(find.byType(EditableText));
        final SemanticsNode? adornment = semanticsNodeLabelled(tester, 'To');

        expect(field.label, 'City');
        expect(text.label, isNot(contains('To')));
        expect(adornment, isNotNull);
        expect(adornment!.id, isNot(field.id));
        expect(adornment.id, isNot(text.id));
        expect(adornment, isSemantics(label: 'To', isTextField: false));

        handle.dispose();
      });

      testWidgets('meets each row once, with its name, its state and a tap it can take', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: 'seoul',
              onChanged: (String? _) {},
              semanticLabel: 'City',
            ),
          ),
        );

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        // An unnamed node round each row carried a tap of its own, round a
        // disabled row as well, so a screen reader met every row twice.
        final List<String> tapped = semanticsLabelsWithAction(tester, SemanticsAction.tap);
        final List<String> rows = <String>[
          for (final PlComboboxOption<String> option in _cities) option.label,
        ];

        expect(tapped, isNot(contains('')));
        expect(tapped.where(rows.contains), <String>['Seoul', 'Lisbon']);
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
          semanticsNodeLabelled(tester, 'Quito'),
          isSemantics(
            label: 'Quito',
            hasSelectedState: true,
            isInMutuallyExclusiveGroup: true,
            hasEnabledState: true,
            hasTapAction: false,
          ),
        );

        handle.dispose();
      });

      testWidgets('leaves the rows unlisted when nothing has opened them', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _cities, value: null, onChanged: (String? _) {})),
        );

        expect(_rows(tester), isNot(contains('Lisbon')));
      });

      testWidgets('is passed by Tab while disabled, and reached by it otherwise', (
        WidgetTester tester,
      ) async {
        final before = FocusNode();
        addTearDown(before.dispose);

        Future<bool> tabbedIn({required bool disabled}) async {
          await tester.pumpWidget(
            _host(
              afterFocusStop(
                before,
                PlCombobox<String>(
                  options: _cities,
                  value: 'seoul',
                  disabled: disabled,
                  onChanged: (String? _) {},
                ),
              ),
            ),
          );
          before.requestFocus();
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();

          return tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;
        }

        expect(await tabbedIn(disabled: false), isTrue);
        expect(await tabbedIn(disabled: true), isFalse);
      });

      testWidgets('takes a screen reader s focus, and leaves the list shut', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        final focus = FocusNode();
        addTearDown(focus.dispose);

        Widget build({bool readOnly = false, bool disabled = false}) => _host(
          PlCombobox<String>(
            options: _cities,
            value: 'seoul',
            semanticLabel: 'City',
            focusNode: focus,
            readOnly: readOnly,
            disabled: disabled,
            onChanged: (String? _) {},
          ),
        );

        SemanticsNode field() => semanticsOf(tester, find.byType(PlCombobox<String>));

        Future<void> perform(SemanticsAction action) async {
          field().owner!.performAction(field().id, action);
          await tester.pumpAndSettle();
        }

        // A screen reader on the web only moves the focus onto the field's
        // `<input>`, which nothing on the node answered, so it never put the
        // caret in the field. Focusing the React input leaves its list shut.
        await tester.pumpWidget(build());

        expect(field(), isSemantics(label: 'City', hasTapAction: true, hasFocusAction: true));

        await perform(SemanticsAction.focus);

        expect(focus.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);
        expect(_inList('Lisbon'), findsNothing);

        // Focused with the keyboard put away, the field gets it back.
        await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
        await perform(SemanticsAction.focus);

        expect(tester.testTextInput.isVisible, isTrue);

        // A read-only field takes it too, and a disabled one does not.
        focus.unfocus();
        await tester.pumpWidget(build(readOnly: true));
        await tester.pumpAndSettle();

        expect(field(), isSemantics(label: 'City', hasFocusAction: true));

        await perform(SemanticsAction.focus);

        expect(focus.hasFocus, isTrue);

        await tester.pumpWidget(build(disabled: true));
        await tester.pumpAndSettle();

        expect(field(), isSemantics(label: 'City', hasTapAction: false, hasFocusAction: false));

        handle.dispose();
      });

      testWidgets('is a text field while disabled, unavailable rather than read-only', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();

        // Read-only, the field was no text input to iOS or Android, which read
        // it as dimmed words rather than as a dimmed text field, as a browser
        // reads the React `<input disabled>`.
        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: 'seoul',
              disabled: true,
              semanticLabel: 'City',
              onChanged: (String? _) {},
            ),
          ),
        );

        expect(semanticsTextFields(tester), hasLength(1));
        expect(
          semanticsOf(tester, find.byType(PlCombobox<String>)),
          isSemantics(
            isTextField: true,
            isReadOnly: false,
            hasEnabledState: true,
            isEnabled: false,
            label: 'City',
            value: 'Seoul',
          ),
        );

        handle.dispose();
      });

      testWidgets('takes no text while disabled, by any way in', (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        final handle = tester.ensureSemantics();
        final name = TextEditingController();
        final cityFocus = FocusNode();
        addTearDown(name.dispose);
        addTearDown(cityFocus.dispose);
        final List<String> queries = <String>[];

        Widget build({required bool disabled}) => _host(
          AutofillGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PlTextField(fullWidth: true, controller: name),
                PlCombobox<String>(
                  options: _cities,
                  value: 'seoul',
                  disabled: disabled,
                  focusNode: cityFocus,
                  onChanged: (String? _) {},
                  onQueryChanged: queries.add,
                ),
              ],
            ),
          ),
        );

        final Finder nameEditor = find.byType(EditableText).first;
        final Finder editor = find.descendant(
          of: find.byType(PlCombobox<String>),
          matching: find.byType(EditableText),
        );
        String text() => tester.widget<EditableText>(editor).controller.text;

        // A pen put down on the field while it can be written in is offered it.
        await tester.pumpWidget(build(disabled: false));

        expect(await scribble(tester, editor), 1);
        expect(tester.testTextInput.hasAnyClients, isTrue);

        // Disabled while it has the keyboard, the field lets the focus go, and
        // the keyboard with it, and a pen, a press and a focus the caller asks
        // for bring neither back.
        await tester.pumpWidget(build(disabled: true));
        await tester.pump();

        expect(cityFocus.hasFocus, isFalse);
        expect(tester.testTextInput.hasAnyClients, isFalse);
        expect(await scribble(tester, editor), 0);

        await tester.tap(find.byType(PlCombobox<String>));
        cityFocus.requestFocus();
        await tester.pump();

        expect(cityFocus.hasFocus, isFalse);
        expect(tester.testTextInput.hasAnyClients, isFalse);

        // Autofill writes into every field of its group while one of them has
        // the keyboard, and reaches the field beside this one only.
        queries.clear();
        await tester.showKeyboard(nameEditor);
        await autofill(tester, <Finder, String>{nameEditor: 'Ada', editor: 'Lis'});

        expect(name.text, 'Ada');
        expect(text(), 'Seoul');
        expect(queries, isEmpty);

        // A screen reader finds nothing on it that writes text.
        final SemanticsData node = semanticsOf(
          tester,
          find.byType(PlCombobox<String>),
        ).getSemanticsData();

        for (final SemanticsAction action in <SemanticsAction>[
          SemanticsAction.setText,
          SemanticsAction.paste,
          SemanticsAction.cut,
        ]) {
          expect(node.hasAction(action), isFalse, reason: action.name);
        }

        handle.dispose();
        debugDefaultTargetPlatformOverride = null;
      });
    });
    group('hotKeys', () {
      testWidgets('answers a chord pressed in the field, ahead of the list’s own keys', (
        WidgetTester tester,
      ) async {
        var cleared = 0;

        await tester.pumpWidget(
          _host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              onChanged: (String? _) {},
              autofocus: true,
              hotKeys: <String, VoidCallback>{'Escape': () => cleared += 1},
            ),
          ),
        );
        await tester.pump();

        // Focused the way a reader focuses it. `autofocus` alone leaves the field
        // without a text connection, and the chord never reaches the editor.
        await tester.tap(find.byType(EditableText));
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();

        expect(cleared, 1);
      });
    });

    group('labelPlacement', () {
      testWidgets('puts the label in the field\'s own top edge', (WidgetTester tester) async {
        await tester.pumpWidget(
          host(
            PlCombobox<String>(
              options: _cities,
              value: null,
              label: const Text('City'),
              labelPlacement: PlassFieldLabelPlacement.notch,
              onChanged: (String? _) {},
            ),
            width: 320,
          ),
        );

        expect(find.byType(PlassFieldNotch), findsOneWidget);
        expect(find.text('City'), findsOneWidget);
      });

      testWidgets('rests a floating label only while a multiple field holds no chip', (
        WidgetTester tester,
      ) async {
        Widget combobox(List<String> values) {
          return host(
            PlCombobox<String>.multiple(
              options: _cities,
              value: values,
              label: const Text('Cities'),
              labelPlacement: PlassFieldLabelPlacement.float,
              onChanged: (List<String> _) {},
            ),
            width: 320,
          );
        }

        await tester.pumpWidget(combobox(const <String>[]));

        final field = tester.getRect(find.byType(PlCombobox<String>));
        final double edge = field.top + notchRise(PlassSize.md);

        expect(
          tester.getRect(find.text('Cities')).center.dy,
          closeTo(edge + controlHeight[PlassSize.md]! / 2, 0.5),
        );

        await tester.pumpWidget(combobox(const <String>['seoul']));
        await tester.pumpAndSettle();

        expect(tester.getRect(find.text('Cities')).center.dy, closeTo(edge, 0.5));
      });
    });

    group('the highlight\'s fill', () {
      testWidgets('washes the highlighted row in the family\'s hover tint', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _host(PlCombobox<String>(options: _more, value: null, onChanged: (String? _) {})),
        );

        tester.widget<EditableText>(find.byType(EditableText)).focusNode.requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        final Finder row = find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.text('Seoul'),
        );
        final DecoratedBox fill = tester.widget<DecoratedBox>(
          find.ancestor(of: row, matching: find.byType(DecoratedBox)).first,
        );

        // The React row's `--p-soft-hover`, whether the pointer or the arrow
        // keys lit it.
        expect(_lit(tester), 'Seoul');
        expect(
          (fill.decoration as BoxDecoration).color,
          PlassTheme.of(tester.element(row)).family(PlassColor.primary).softHover,
        );
      });
    });

    group('the interaction light', () {
      /// Whether the field's bloom is lit: the first of the two layers of the
      /// light, and the shell is the one surface here that has one.
      bool bloomIsLit(WidgetTester tester) {
        return tester.widgetList<PlassGlowLayer>(find.byType(PlassGlowLayer)).first.visible;
      }

      /// A mouse left resting on the text of a field that holds the focus, as a
      /// hand that has gone over to the keyboard leaves it.
      Future<TestGesture> rest(WidgetTester tester) async {
        await tester.showKeyboard(find.byType(EditableText));
        await tester.pumpAndSettle();

        final TestGesture pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);

        await pointer.addPointer(location: Offset.zero);
        addTearDown(pointer.removePointer);
        await pointer.moveTo(tester.getCenter(find.byType(EditableText)));
        await tester.pump();

        expect(bloomIsLit(tester), isTrue);

        return pointer;
      }

      /// A single-value field over [_cities] that takes whatever it is given,
      /// and the way to hand it a value from outside.
      Future<StateSetter> pumpHeld(
        WidgetTester tester, {
        required ValueNotifier<String?> value,
      }) async {
        late StateSetter update;

        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                update = setState;

                return PlCombobox<String>(
                  options: _cities,
                  value: value.value,
                  clearable: true,
                  onChanged: (String? next) => setState(() => value.value = next),
                );
              },
            ),
          ),
        );

        return update;
      }

      testWidgets('goes out as the arrow keys move the highlight through the list', (
        WidgetTester tester,
      ) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>(null);
        await pumpHeld(tester, value: value);

        await rest(tester);

        // The arrows open the list and walk it: typing as much as a letter
        // is, as the React field's keydown puts the light out for every key.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(_lit(tester), 'Lisbon');
        expect(bloomIsLit(tester), isFalse);
      });

      testWidgets('stays lit through Tab and a modifier held down', (WidgetTester tester) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>(null);
        await pumpHeld(tester, value: value);

        await rest(tester);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();

        expect(bloomIsLit(tester), isTrue);

        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      });

      testWidgets('stays lit as a value handed in is written into the focused field', (
        WidgetTester tester,
      ) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>('seoul');
        final StateSetter update = await pumpHeld(tester, value: value);

        await rest(tester);

        update(() => value.value = 'lisbon');
        await tester.pumpAndSettle();

        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'Lisbon');
        expect(bloomIsLit(tester), isTrue);
      });

      testWidgets('stays lit as a row taken with a press writes its label', (
        WidgetTester tester,
      ) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>(null);

        await pumpHeld(tester, value: value);
        await rest(tester);

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await tester.tap(_inList('Lisbon'));
        await tester.pumpAndSettle();

        expect(value.value, 'lisbon');
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'Lisbon');
        expect(bloomIsLit(tester), isTrue);
      });

      testWidgets('stays lit as the × empties the field', (WidgetTester tester) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>('seoul');

        await pumpHeld(tester, value: value);
        await rest(tester);

        await tester.tap(_adornment('Clear'));
        await tester.pumpAndSettle();

        expect(value.value, isNull);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
        expect(bloomIsLit(tester), isTrue);
      });

      testWidgets('stays lit as the label is put back over a query when the list closes', (
        WidgetTester tester,
      ) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>('seoul');

        await pumpHeld(tester, value: value);

        final TestGesture pointer = await rest(tester);

        // Typed, and then back on the pointer to close the list.
        tester.testTextInput.enterText('Li');
        await tester.pumpAndSettle();
        await pointer.moveTo(tester.getCenter(find.byType(EditableText)) + const Offset(6, 0));
        await tester.pump();
        expect(bloomIsLit(tester), isTrue);

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();

        expect(find.byType(SingleChildScrollView), findsNothing);
        expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'Seoul');
        expect(bloomIsLit(tester), isTrue);
      });

      testWidgets('goes out as a character is typed, and comes back as the pointer moves', (
        WidgetTester tester,
      ) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>(null);

        await pumpHeld(tester, value: value);

        final TestGesture pointer = await rest(tester);

        tester.testTextInput.enterText('L');
        await tester.pumpAndSettle();

        expect(bloomIsLit(tester), isFalse);

        await pointer.moveTo(tester.getCenter(find.byType(EditableText)) + const Offset(6, 0));
        await tester.pump();

        expect(bloomIsLit(tester), isTrue);
      });

      testWidgets('stays lit as Tab brings the focus in under a resting pointer', (
        WidgetTester tester,
      ) async {
        final FocusNode before = FocusNode();
        addTearDown(before.dispose);

        await tester.pumpWidget(
          _host(
            afterFocusStop(
              before,
              PlCombobox<String>(options: _cities, value: 'seoul', onChanged: (String? _) {}),
            ),
          ),
        );
        before.requestFocus();
        await tester.pump();

        final TestGesture pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);

        await pointer.addPointer(location: Offset.zero);
        addTearDown(pointer.removePointer);
        await pointer.moveTo(tester.getCenter(find.byType(EditableText)));
        await tester.pump();
        expect(bloomIsLit(tester), isTrue);

        // The editor puts its caret in as the focus arrives, which is not the
        // reader typing.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
        expect(bloomIsLit(tester), isTrue);
      });

      testWidgets('goes out as the caret is moved from the keyboard', (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            DefaultTextEditingShortcuts(
              child: PlCombobox<String>(
                options: _cities,
                value: 'seoul',
                onChanged: (String? _) {},
              ),
            ),
          ),
        );
        await rest(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();

        expect(
          tester.widget<EditableText>(find.byType(EditableText)).controller.selection,
          const TextSelection.collapsed(offset: 4),
        );
        expect(bloomIsLit(tester), isFalse);
      });

      testWidgets('goes out as Enter takes a row', (WidgetTester tester) async {
        final ValueNotifier<String?> value = ValueNotifier<String?>(null);

        await pumpHeld(tester, value: value);
        await rest(tester);

        await tester.tap(_adornment('Open'));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // A key press, even one whose row is written in by the field.
        expect(value.value, 'seoul');
        expect(bloomIsLit(tester), isFalse);
      });
    });
  });

  group('on a touch screen', () {
    const List<PlComboboxOption<String>> cities = <PlComboboxOption<String>>[
      PlComboboxOption<String>(value: 'seoul', label: 'Seoul'),
    ];

    for (final TargetPlatform platform in <TargetPlatform>[
      TargetPlatform.iOS,
      TargetPlatform.android,
    ]) {
      testWidgets('lets the keyboard go on its done key on $platform', (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = platform;

        final FocusNode node = FocusNode();

        addTearDown(node.dispose);

        await tester.pumpWidget(
          host(
            PlCombobox<String>(fullWidth: true, options: cities, value: null, focusNode: node),
            width: 300,
            overlay: true,
          ),
        );
        node.requestFocus();
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byType(EditableText));

        expect(node.hasFocus, isTrue);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(node.hasFocus, isFalse);
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });
}
