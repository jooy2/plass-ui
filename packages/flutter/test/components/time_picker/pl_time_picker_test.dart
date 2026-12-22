import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plass_ui/plass_ui.dart';
import 'package:plass_ui/src/internal/calendar.dart';

import '../../support/host.dart';

/// Half past nine on a fixed day, so nothing here depends on when it is run.
final DateTime nineThirty = DateTime(2026, 7, 27, 9, 30);

/// Puts a picker on screen with room for its columns. See the date picker's test
/// for why the surface has to be grown first.
Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(900, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(host(child, overlay: true));
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byType(PlTimePicker));
  await tester.pumpAndSettle();
}

/// One row of one column, by the whole name it carries.
Finder _row(String label) =>
    find.byWidgetPredicate((Widget widget) => widget is PlassCalendarCell && widget.label == label);

PlassCalendarCell _cell(WidgetTester tester, String label) =>
    tester.widget<PlassCalendarCell>(_row(label));

/// Presses a row, scrolling its own column until it is on screen first.
///
/// A column of twenty-four hours is nine hundred pixels of rows inside a
/// two-hundred-and-eighty-pixel window, so most of what a test wants to press is
/// below the fold.
Future<void> _tapRow(WidgetTester tester, String label) async {
  await tester.ensureVisible(_row(label));
  await tester.pumpAndSettle();
  await tester.tap(_row(label));
  await tester.pumpAndSettle();
}

void main() {
  group('PlTimePicker', () {
    group('rendering', () {
      testWidgets('writes the chosen time on a 24-hour clock', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));

        expect(find.text('09:30'), findsOneWidget);
      });

      testWidgets('and on a 12-hour one', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, hour12: true, onChanged: (DateTime? _) {}),
        );

        expect(find.text('9:30 AM'), findsOneWidget);
      });

      testWidgets('adds the seconds when they are shown', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(
            value: DateTime(2026, 7, 27, 9, 30, 5),
            showSeconds: true,
            onChanged: (DateTime? _) {},
          ),
        );

        expect(find.text('09:30:05'), findsOneWidget);
      });

      testWidgets('writes it the caller’s own way when told how', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(
            value: nineThirty,
            onChanged: (DateTime? _) {},
            formatValue: (DateTime value) => '${value.hour}h${value.minute}',
          ),
        );

        expect(find.text('9h30'), findsOneWidget);
      });
    });

    group('accessibility', () {
      testWidgets('names the trigger by its label and says the time as its value', (
        WidgetTester tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(
          tester,
          PlTimePicker(label: const Text('Start'), value: nineThirty, onChanged: (DateTime? _) {}),
        );

        expect(find.semantics.byLabel('Start').evaluate().single.value, '09:30');

        handle.dispose();
      });

      testWidgets('says the whole time in a live region', (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);

        // The columns are three lists of numbers to a screen reader, and this
        // is the one sentence that says what they add up to. A node with no
        // size is taken off the tree, which would leave nothing to say it.
        expect(find.semantics.byFlag(SemanticsFlag.isLiveRegion).evaluate().single.label, '9:30');

        handle.dispose();
      });
    });

    group('the columns', () {
      testWidgets('draws hours and minutes, and no seconds', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);

        expect(find.bySemanticsLabel('Hour'), findsOneWidget);
        expect(find.bySemanticsLabel('Minute'), findsOneWidget);
        expect(find.bySemanticsLabel('Second'), findsNothing);
      });

      testWidgets('adds seconds when asked', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, showSeconds: true, onChanged: (DateTime? _) {}),
        );
        await _open(tester);

        expect(find.bySemanticsLabel('Second'), findsOneWidget);
      });

      testWidgets('draws no AM/PM column on a 24-hour dial', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);

        expect(find.bySemanticsLabel('AM/PM'), findsNothing);
      });

      testWidgets('adds one on a 12-hour dial', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, hour12: true, onChanged: (DateTime? _) {}),
        );
        await _open(tester);

        expect(find.bySemanticsLabel('AM/PM'), findsOneWidget);
      });

      testWidgets('runs a 24-hour dial from 00 to 23', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);

        expect(_row('00 Hour'), findsOneWidget);
        expect(_row('23 Hour'), findsOneWidget);
        expect(_row('24 Hour'), findsNothing);
      });

      testWidgets('reads a 12-hour dial as 12, 1, 2 rather than 0, 1, 2', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, hour12: true, onChanged: (DateTime? _) {}),
        );
        await _open(tester);

        expect(_row('12 Hour'), findsOneWidget);
        expect(_row('0 Hour'), findsNothing);
        expect(_row('13 Hour'), findsNothing);
      });

      testWidgets('steps the columns as far apart as it was told', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, minuteStep: 15, onChanged: (DateTime? _) {}),
        );
        await _open(tester);

        expect(_row('00 Minute'), findsOneWidget);
        expect(_row('15 Minute'), findsOneWidget);
        expect(_row('16 Minute'), findsNothing);
      });

      testWidgets('marks the chosen row in each column', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);

        expect(_cell(tester, '09 Hour').selected, isTrue);
        expect(_cell(tester, '30 Minute').selected, isTrue);
        expect(_cell(tester, '08 Hour').selected, isFalse);
      });

      testWidgets('marks nothing while there is no value', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: null, onChanged: (DateTime? _) {}));
        await _open(tester);

        expect(_cell(tester, '09 Hour').selected, isFalse);
      });
    });

    group('the keyboard', () {
      testWidgets('gives each column one tab stop, on the chosen row', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);

        expect(_cell(tester, '09 Hour').focused, isTrue);
        expect(_cell(tester, '08 Hour').focused, isFalse);
        expect(_cell(tester, '30 Minute').focused, isTrue);
      });

      testWidgets('moves the choice down and up a column, and the focus with it', (
        WidgetTester tester,
      ) async {
        DateTime value = nineThirty;

        await _pump(
          tester,
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => PlTimePicker(
              value: value,
              onChanged: (DateTime? next) => setState(() => value = next!),
            ),
          ),
        );
        await _open(tester);

        _cell(tester, '09 Hour').focusNode!.requestFocus();
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(value.hour, 10);
        expect(_cell(tester, '10 Hour').focusNode!.hasFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(value, DateTime(2026, 7, 27, 8, 30));
        expect(_cell(tester, '08 Hour').focusNode!.hasFocus, isTrue);
      });

      testWidgets('jumps to the ends and steps over a blocked row', (WidgetTester tester) async {
        DateTime value = nineThirty;

        await _pump(
          tester,
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => PlTimePicker(
              value: value,
              onChanged: (DateTime? next) => setState(() => value = next!),
              shouldDisableTime: (DateTime at, PlassTimeUnit unit) =>
                  unit == PlassTimeUnit.hour && <int>[0, 10, 23].contains(at.hour),
            ),
          ),
        );
        await _open(tester);

        _cell(tester, '09 Hour').focusNode!.requestFocus();
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(value.hour, 11);

        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pumpAndSettle();
        expect(value.hour, 22);

        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        expect(value.hour, 1);
        expect(_cell(tester, '01 Hour').focusNode!.hasFocus, isTrue);
      });

      for (final NavigationMode mode in NavigationMode.values) {
        testWidgets('keeps an arrow past the end of a column only in traditional navigation, '
            '${mode.name}', (WidgetTester tester) async {
          DateTime? changed;

          await _pump(
            tester,
            inNavigationMode(
              mode,
              PlTimePicker(
                value: DateTime(2026, 7, 27, 1, 30),
                onChanged: (DateTime? next) => changed = next,
                shouldDisableTime: (DateTime at, PlassTimeUnit unit) =>
                    unit == PlassTimeUnit.hour && at.hour == 0,
              ),
            ),
          );
          await _open(tester);

          _cell(tester, '01 Hour').focusNode!.requestFocus();
          await tester.pump();

          expect(_cell(tester, '01 Hour').focusNode!.hasFocus, isTrue);

          // The first hour that can be chosen, with only a blocked one above
          // it. Under directional navigation the arrows are the only way out of
          // the column, so one that moves nothing goes on to the focus system.
          expect(
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp),
            mode == NavigationMode.traditional,
          );
          await tester.pumpAndSettle();

          expect(changed, isNull);

          // Home is the column's alone, and kept in both.
          expect(await tester.sendKeyEvent(LogicalKeyboardKey.home), isTrue);
        });
      }
    });

    group('choosing', () {
      testWidgets('sets the hour and leaves the minutes alone', (WidgetTester tester) async {
        DateTime? chosen;

        await _pump(
          tester,
          PlTimePicker(value: nineThirty, onChanged: (DateTime? next) => chosen = next),
        );
        await _open(tester);
        await _tapRow(tester, '14 Hour');

        expect(chosen, equals(DateTime(2026, 7, 27, 14, 30)));
      });

      testWidgets('stays open, because a time is two answers', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);
        await _tapRow(tester, '45 Minute');

        expect(find.bySemanticsLabel('Hour'), findsOneWidget);
      });

      testWidgets('closes on the first touch when told to', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, closeOnSelect: true, onChanged: (DateTime? _) {}),
        );
        await _open(tester);
        await _tapRow(tester, '45 Minute');

        expect(find.bySemanticsLabel('Hour'), findsNothing);
      });

      testWidgets('moves the whole clock when the meridiem is switched', (
        WidgetTester tester,
      ) async {
        DateTime? chosen;

        await _pump(
          tester,
          PlTimePicker(
            value: nineThirty,
            hour12: true,
            onChanged: (DateTime? next) => chosen = next,
          ),
        );
        await _open(tester);
        await _tapRow(tester, 'PM AM/PM');

        expect(chosen?.hour, equals(21));
      });

      testWidgets('writes a chosen time onto the reference day', (WidgetTester tester) async {
        DateTime? chosen;

        await _pump(
          tester,
          PlTimePicker(
            value: null,
            referenceDate: DateTime(2026, 1, 15),
            onChanged: (DateTime? next) => chosen = next,
          ),
        );
        await _open(tester);
        await _tapRow(tester, '07 Hour');

        expect(chosen, equals(DateTime(2026, 1, 15, 7)));
      });
    });

    group('bounds', () {
      testWidgets('leaves the hour available when only some of its minutes are', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          PlTimePicker(
            value: nineThirty,
            minTime: DateTime(2026, 7, 27, 9, 30),
            onChanged: (DateTime? _) {},
          ),
        );
        await _open(tester);

        // 9 covers 09:00:00–09:59:59, which overlaps what is allowed — hiding it
        // would make half past nine unreachable.
        expect(_cell(tester, '09 Hour').disabled, isFalse);
        expect(_cell(tester, '08 Hour').disabled, isTrue);
      });

      testWidgets('greys out the minutes before the bound in that hour', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          PlTimePicker(
            value: nineThirty,
            minTime: DateTime(2026, 7, 27, 9, 30),
            onChanged: (DateTime? _) {},
          ),
        );
        await _open(tester);

        expect(_cell(tester, '25 Minute').disabled, isTrue);
        expect(_cell(tester, '30 Minute').disabled, isFalse);
      });

      testWidgets('blocks the rows a rule says are unavailable', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(
            value: nineThirty,
            onChanged: (DateTime? _) {},
            shouldDisableTime: (DateTime value, PlassTimeUnit unit) =>
                unit == PlassTimeUnit.hour && value.hour >= 12,
          ),
        );
        await _open(tester);

        expect(_cell(tester, '13 Hour').disabled, isTrue);
        expect(_cell(tester, '09 Hour').disabled, isFalse);
      });

      testWidgets('does not commit a blocked row', (WidgetTester tester) async {
        DateTime? chosen;

        await _pump(
          tester,
          PlTimePicker(
            value: nineThirty,
            minTime: DateTime(2026, 7, 27, 9, 0),
            onChanged: (DateTime? next) => chosen = next,
          ),
        );
        await _open(tester);
        await _tapRow(tester, '03 Hour');

        expect(chosen, isNull);
      });
    });

    group('the footer', () {
      testWidgets('offers Done while the popup stays open', (WidgetTester tester) async {
        await _pump(tester, PlTimePicker(value: nineThirty, onChanged: (DateTime? _) {}));
        await _open(tester);

        expect(find.text('Done'), findsOneWidget);
      });

      testWidgets('offers no Done when the popup closes on the first touch', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, closeOnSelect: true, onChanged: (DateTime? _) {}),
        );
        await _open(tester);

        expect(find.text('Done'), findsNothing);
      });

      testWidgets('jumps to now', (WidgetTester tester) async {
        DateTime? chosen;

        await _pump(
          tester,
          PlTimePicker(value: nineThirty, onChanged: (DateTime? next) => chosen = next),
        );
        await _open(tester);
        await tester.tap(find.text('Now'));
        await tester.pumpAndSettle();

        expect(chosen?.hour, equals(DateTime.now().hour));
      });
    });

    group('states', () {
      testWidgets('does not open while read-only', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(value: nineThirty, readOnly: true, onChanged: (DateTime? _) {}),
        );
        await _open(tester);

        expect(find.bySemanticsLabel('Hour'), findsNothing);
      });

      testWidgets('empties the picker', (WidgetTester tester) async {
        DateTime? chosen = nineThirty;
        var called = false;

        await _pump(
          tester,
          PlTimePicker(
            value: chosen,
            clearable: true,
            onChanged: (DateTime? next) {
              called = true;
              chosen = next;
            },
          ),
        );
        await tester.tap(find.bySemanticsLabel('Clear'));
        await tester.pumpAndSettle();

        expect(called, isTrue);
        expect(chosen, isNull);
      });
    });

    group('a time the columns settle on', () {
      Future<String> pick(
        WidgetTester tester,
        String row, {
        DateTime? value,
        DateTime? minTime,
        DateTime? maxTime,
        bool hour12 = false,
        int minuteStep = 1,
        bool Function(DateTime, PlassTimeUnit)? shouldDisableTime,
      }) async {
        DateTime? chosen;

        await _pump(
          tester,
          PlTimePicker(
            value: value,
            minTime: minTime,
            maxTime: maxTime,
            hour12: hour12,
            minuteStep: minuteStep,
            shouldDisableTime: shouldDisableTime,
            onChanged: (DateTime? next) => chosen = next,
          ),
        );
        await _open(tester);
        await _tapRow(tester, row);

        return '${chosen!.hour}:${chosen!.minute}:${chosen!.second}';
      }

      testWidgets('is on the hour when the hour is the first thing chosen', (
        WidgetTester tester,
      ) async {
        expect(await pick(tester, '09 Hour'), '9:0:0');
      });

      testWidgets('moves the minutes inside a bound that falls in the chosen hour', (
        WidgetTester tester,
      ) async {
        expect(
          await pick(
            tester,
            '09 Hour',
            value: DateTime(2026, 7, 27, 11),
            minTime: nineThirty,
            minuteStep: 5,
          ),
          '9:30:0',
        );
      });

      testWidgets('moves the hour and the minutes when the other half is out of bounds', (
        WidgetTester tester,
      ) async {
        expect(
          await pick(
            tester,
            'PM AM/PM',
            value: DateTime(2026, 7, 27, 9, 45),
            maxTime: DateTime(2026, 7, 27, 18, 30),
            hour12: true,
          ),
          '18:30:0',
        );
      });

      testWidgets('steps over a minute a rule blocks', (WidgetTester tester) async {
        expect(
          await pick(
            tester,
            '09 Hour',
            value: DateTime(2026, 7, 27, 11),
            minuteStep: 5,
            shouldDisableTime: (DateTime at, PlassTimeUnit unit) =>
                unit == PlassTimeUnit.minute && at.minute < 10,
          ),
          '9:10:0',
        );
      });
    });

    group('now', () {
      testWidgets('is the last row the steps have, in every column', (WidgetTester tester) async {
        DateTime? chosen;

        // One row in each column, so the answer does not depend on the clock.
        await _pump(
          tester,
          PlTimePicker(
            value: null,
            referenceDate: DateTime(2026, 7, 27),
            hourStep: 24,
            minuteStep: 60,
            onChanged: (DateTime? next) => chosen = next,
          ),
        );
        await _open(tester);
        await tester.tap(find.text('Now'));
        await tester.pumpAndSettle();

        expect(chosen, DateTime(2026, 7, 27));
      });

      testWidgets('cannot be chosen when a rule blocks its hour', (WidgetTester tester) async {
        await _pump(
          tester,
          PlTimePicker(
            value: null,
            onChanged: (DateTime? _) {},
            shouldDisableTime: (DateTime _, PlassTimeUnit unit) => unit == PlassTimeUnit.hour,
          ),
        );
        await _open(tester);

        expect(tester.widget<PlButton>(find.widgetWithText(PlButton, 'Now')).disabled, isTrue);
      });
    });
  });
}
