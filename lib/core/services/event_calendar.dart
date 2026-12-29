import 'package:device_calendar/device_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _chosenKey = 'event_calendar_id';

/// The calendar new events go to, as chosen in Settings. Null until then.
Future<String?> chosenCalendarId() async =>
    (await SharedPreferences.getInstance()).getString(_chosenKey);

Future<void> chooseCalendar(String id) async =>
    (await SharedPreferences.getInstance()).setString(_chosenKey, id);

/// The calendars that accept new events, sorted by account and then name.
List<Calendar> writableCalendars(Iterable<Calendar> all) =>
    all.where((c) => c.id != null && c.isReadOnly == false).toList()
      ..sort((a, b) {
        final byAccount = (a.accountName ?? '').compareTo(b.accountName ?? '');
        return byAccount != 0
            ? byAccount
            : (a.name ?? '').compareTo(b.name ?? '');
      });

/// Where a new event goes: the chosen calendar or, before one is chosen, the
/// first Google calendar the phone lists.
///
/// Null if the chosen calendar is gone or no longer writable. Events never move
/// to another calendar on their own, as it could belong to someone else.
Calendar? eventCalendar(Iterable<Calendar> all, {String? chosenId}) {
  final writable = all.where((c) => c.id != null && c.isReadOnly == false);
  if (chosenId != null) {
    return writable.where((c) => c.id == chosenId).firstOrNull;
  }
  return writable.where(_isGoogle).firstOrNull ?? writable.firstOrNull;
}

bool _isGoogle(Calendar c) =>
    (c.accountType?.toLowerCase() ?? '').contains('com.google') ||
    (c.accountName?.toLowerCase() ?? '').contains('@gmail.com');

/// "Work · me@example.com", or just the name when it is the account itself.
String calendarLabel(Calendar c) {
  final name = c.name?.trim() ?? '';
  final account = c.accountName?.trim() ?? '';
  if (name.isEmpty) return account.isEmpty ? 'Unnamed calendar' : account;
  return account.isEmpty || account == name ? name : '$name · $account';
}
