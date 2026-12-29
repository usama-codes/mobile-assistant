import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/material.dart';
import 'package:mobile_assistant/core/services/event_calendar.dart';

/// Lets the user pick the calendar for new events. Returns its id, or null if
/// they close the sheet.
Future<String?> showCalendarPicker(
  BuildContext context, {
  required List<Calendar> calendars,
  String? selectedId,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => CalendarPicker(calendars: calendars, selectedId: selectedId),
);

class CalendarPicker extends StatelessWidget {
  const CalendarPicker({required this.calendars, this.selectedId, super.key});

  final List<Calendar> calendars;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('New events go to', style: t.titleLarge),
          ),
          const SizedBox(height: 8),
          for (final c in writableCalendars(calendars))
            ListTile(
              selected: c.id == selectedId,
              leading: Icon(
                Icons.circle,
                size: 16,
                color: c.color == null ? cs.outline : Color(c.color!),
              ),
              title: Text(c.name ?? 'Unnamed calendar'),
              // Google names a main calendar after its account.
              subtitle: c.accountName == null || c.accountName == c.name
                  ? null
                  : Text(c.accountName!),
              trailing: c.id == selectedId
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(context, c.id),
            ),
        ],
      ),
    );
  }
}
