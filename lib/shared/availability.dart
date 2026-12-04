import 'models.dart';

extension ObservingAvailability on ObservationRequirements {
  DateTime get readyAt => start.add(Duration(minutes: setupMinutes));
  DateTime get hardEnd {
    final deadline = returnDeadline;
    return deadline != null && deadline.isBefore(end) ? deadline : end;
  }

  int get availableMinutes => hardEnd.difference(readyAt).inMinutes;

  DateTime get scheduledEnd {
    final endOfSession = readyAt.add(Duration(minutes: minutes));
    return endOfSession.isBefore(hardEnd) ? endOfSession : hardEnd;
  }
}

ObservationRequirements selectAvailability(
  ObservationRequirements value,
  AvailabilityMode mode,
  DateTime now,
) {
  if (mode == AvailabilityMode.now) {
    final start = now;
    return value.copyWith(
      availability: mode,
      start: start,
      end: start.add(Duration(minutes: value.minutes + value.setupMinutes)),
    );
  }
  if (mode == AvailabilityMode.allNight) {
    final date = value.start;
    return value.copyWith(
      availability: mode,
      start: DateTime(date.year, date.month, date.day, 19),
      end: DateTime(date.year, date.month, date.day + 1, 7),
    );
  }
  return value.copyWith(availability: mode);
}
