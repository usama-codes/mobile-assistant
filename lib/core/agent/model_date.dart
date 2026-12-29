/// Reads a date and time written by a model.
///
/// Models are told the local time, but often mark their answer as UTC ("Z") or
/// give it an offset. The clock time is what was asked for, so the zone is
/// dropped. Returns null when [value] isn't a date.
DateTime? parseModelDate(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(
    value.toString().replaceFirstMapped(_zone, (m) => m[1]!),
  );
}

/// A zone after a time. Requiring the time keeps "-01" in a bare date.
final _zone = RegExp(
  r'([T ]\d{2}(?::?\d{2}(?::?\d{2}(?:\.\d+)?)?)?)\s*(?:[Zz]|[+-]\d{2}(?::?\d{2})?)$',
);
