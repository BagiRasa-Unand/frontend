/// Parses a timestamp from the backend. PostgreSQL sends UTC ("...Z"), and
/// DateTime.parse keeps it in UTC, so its hour would show 7 hours early in
/// WIB. Always convert to the device's local time.
DateTime? parseServerTime(Object? raw) {
  if (raw == null) return null;
  return DateTime.tryParse(raw.toString())?.toLocal();
}
