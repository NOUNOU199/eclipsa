import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

bool _initialized = false;

void _ensureTimeZones() {
  if (_initialized) return;
  tzdata.initializeTimeZones();
  _initialized = true;
}

tz.Location? locationFor(String? timeZone) {
  final name = timeZone?.trim();
  if (name == null || name.isEmpty) return null;
  _ensureTimeZones();
  try {
    return tz.getLocation(name);
  } on Exception {
    return null;
  }
}

/// Presents an absolute instant using the observing site's wall clock.
///
/// Falls back to the device time zone when [timeZone] is missing or unknown.
DateTime instantInZone(DateTime value, String? timeZone) {
  final location = locationFor(timeZone);
  return location == null
      ? value.toLocal()
      : tz.TZDateTime.from(value, location);
}

/// Converts a date/time selected as observing-site wall-clock fields to UTC.
///
/// Falls back to the device time zone when [timeZone] is missing or unknown.
DateTime wallClockToUtc(DateTime wallClock, String? timeZone) {
  final location = locationFor(timeZone);
  if (location == null) return wallClock.toUtc();
  return tz.TZDateTime(
    location,
    wallClock.year,
    wallClock.month,
    wallClock.day,
    wallClock.hour,
    wallClock.minute,
  ).toUtc();
}
