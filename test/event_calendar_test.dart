import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assistant/core/services/event_calendar.dart';
import 'package:mobile_assistant/features/settings/presentation/calendar_picker.dart';

Calendar _cal(
  String id,
  String name,
  String account, {
  bool readOnly = false,
  String type = 'com.google',
}) => Calendar(
  id: id,
  name: name,
  accountName: account,
  accountType: type,
  isReadOnly: readOnly,
);

void main() {
  final calendars = [
    _cal('1', 'Local', 'Phone', type: 'LOCAL'),
    _cal('2', 'Holidays', 'b@example.com', readOnly: true),
    _cal('3', 'b@example.com', 'b@example.com'),
    _cal('4', 'Work', 'a@example.com'),
  ];

  group('eventCalendar', () {
    test('uses the chosen calendar', () {
      expect(eventCalendar(calendars, chosenId: '4')?.id, '4');
    });

    test('uses the first writable Google calendar until one is chosen', () {
      expect(eventCalendar(calendars)?.id, '3');
      expect(eventCalendar(calendars.take(2))?.id, '1');
    });

    test('never swaps a missing or read-only choice for another', () {
      expect(eventCalendar(calendars, chosenId: '99'), isNull);
      expect(eventCalendar(calendars, chosenId: '2'), isNull);
    });
  });

  test('labels a calendar with its account, without repeating it', () {
    expect(calendarLabel(calendars[3]), 'Work · a@example.com');
    expect(calendarLabel(calendars[2]), 'b@example.com');
  });

  testWidgets('offers writable calendars and returns the one tapped', (
    tester,
  ) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await showCalendarPicker(
              context,
              calendars: calendars,
              selectedId: '3',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Holidays'), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('b@example.com'), findsOneWidget);
    expect(find.text('a@example.com'), findsOneWidget);

    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    expect(picked, '4');
  });
}
