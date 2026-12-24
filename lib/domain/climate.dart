import 'package:homehub/core/core.dart';

/// A heating period on chosen weekdays. Outside all blocks the thermostat keeps
/// its last target.
class HeatingBlock extends Entity {
  const HeatingBlock({
    required this.id,
    required this.deviceId,
    required this.days,
    required this.start,
    required this.end,
    required this.target,
  });

  @override
  final String id;
  final String deviceId;
  final Set<int> days;

  /// Minutes after midnight; [end] is exclusive.
  final int start;
  final int end;
  final int target;

  bool overlaps(HeatingBlock other) =>
      other.id != id &&
      other.deviceId == deviceId &&
      days.intersection(other.days).isNotEmpty &&
      start < other.end &&
      other.start < end;

  bool isActiveAt(DateTime time) {
    final minute = time.hour * 60 + time.minute;
    return days.contains(time.weekday) && minute >= start && minute < end;
  }

  /// Whether the block begins in `(from, to]`.
  bool startsBetween(DateTime from, DateTime to) {
    for (
      var day = from.dateOnly;
      !day.isAfter(to);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final at = DateTime(
        day.year,
        day.month,
        day.day,
        start ~/ 60,
        start % 60,
      );
      if (days.contains(day.weekday) && at.isAfter(from) && !at.isAfter(to)) {
        return true;
      }
    }
    return false;
  }

  @override
  List<Object?> get props => [id, deviceId, days, start, end, target];
}

String? blockError(HeatingBlock block, Iterable<HeatingBlock> all) {
  if (block.days.isEmpty) return 'Choose at least one day';
  if (block.end <= block.start) return 'The end must be after the start';
  if (block.end - block.start < 15) return 'Use at least 15 minutes';
  if (all.any(block.overlaps)) return 'Overlaps another heating period';
  return null;
}

enum TemperatureUnit {
  celsius('°C'),
  fahrenheit('°F');

  const TemperatureUnit(this.symbol);

  final String symbol;

  double fromCelsius(num value) =>
      this == celsius ? value.toDouble() : value * 9 / 5 + 32;

  String format(num celsius, {int decimals = 0}) =>
      '${fromCelsius(celsius).toStringAsFixed(decimals)}°';
}
