import 'dart:math' as math;

import 'package:homehub/core/core.dart';

import 'home.dart';

enum HomeMode {
  home('Home'),
  away('Away'),
  night('Night');

  const HomeMode(this.label);

  final String label;

  /// Sensors raise an alarm in this mode.
  bool get isArmed => this != home;
}

const everyDay = {1, 2, 3, 4, 5, 6, 7};
const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String describeDays(Set<int> days) {
  if (days.length == 7) return 'Every day';
  final sorted = days.toList()..sort();
  if (sorted.join() == '12345') return 'Weekdays';
  if (sorted.join() == '67') return 'Weekends';
  return sorted.map((d) => _dayNames[d - 1]).join(', ');
}

/// 455 becomes `07:35`.
String formatMinute(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:'
    '${(minute % 60).toString().padLeft(2, '0')}';

/// Sunrise and sunset in minutes after midnight, from day length at a latitude.
class SunTimes {
  const SunTimes(this.sunrise, this.sunset);

  factory SunTimes.forDate(DateTime date, {double latitude = 51.5}) {
    final day = date.difference(DateTime(date.year)).inDays + 1;
    final declination = 0.4095 * math.sin(0.016906 * (day - 80.086));
    final phi = latitude * math.pi / 180;
    final cosine =
        (math.sin(-0.0145) - math.sin(phi) * math.sin(declination)) /
        (math.cos(phi) * math.cos(declination));
    final half = math.acos(cosine.clamp(-1.0, 1.0)) * 720 / math.pi;
    return SunTimes((720 - half).round(), math.min(1439, (720 + half).round()));
  }

  final int sunrise;
  final int sunset;
}

enum TriggerKind {
  time('At a time'),
  sunrise('At sunrise'),
  sunset('At sunset'),
  device('When a device changes');

  const TriggerKind(this.label);

  final String label;
}

class Automation extends Entity {
  const Automation({
    required this.id,
    required this.name,
    required this.trigger,
    this.enabled = true,
    this.minute = 420,
    this.triggerDeviceId,
    this.triggerState = true,
    this.days = everyDay,
    this.onlyIn,
    this.sceneId,
    this.actionDeviceId,
    this.actionOn = true,
    this.lastRun,
  });

  @override
  final String id;
  final String name;
  final TriggerKind trigger;
  final bool enabled;

  /// Minute of the day for [TriggerKind.time].
  final int minute;
  final String? triggerDeviceId;
  final bool triggerState;
  final Set<int> days;

  /// Restricts the routine to one home mode.
  final HomeMode? onlyIn;

  /// Exactly one of [sceneId] and [actionDeviceId] is set.
  final String? sceneId;
  final String? actionDeviceId;
  final bool actionOn;
  final DateTime? lastRun;

  Automation copyWith({bool? enabled, DateTime? lastRun}) => Automation(
    id: id,
    name: name,
    trigger: trigger,
    enabled: enabled ?? this.enabled,
    minute: minute,
    triggerDeviceId: triggerDeviceId,
    triggerState: triggerState,
    days: days,
    onlyIn: onlyIn,
    sceneId: sceneId,
    actionDeviceId: actionDeviceId,
    actionOn: actionOn,
    lastRun: lastRun ?? this.lastRun,
  );

  DateTime? _occurrenceOn(DateTime day) {
    if (!days.contains(day.weekday)) return null;
    final at = switch (trigger) {
      TriggerKind.time => minute,
      TriggerKind.sunrise => SunTimes.forDate(day).sunrise,
      TriggerKind.sunset => SunTimes.forDate(day).sunset,
      TriggerKind.device => null,
    };
    return at == null
        ? null
        : DateTime(day.year, day.month, day.day, at ~/ 60, at % 60);
  }

  /// Next scheduled run strictly after [now]; null when paused or event based.
  DateTime? nextRun(DateTime now) {
    if (!enabled) return null;
    for (var i = 0; i <= 7; i++) {
      final at = _occurrenceOn(DateTime(now.year, now.month, now.day + i));
      if (at != null && at.isAfter(now)) return at;
    }
    return null;
  }

  /// Whether a scheduled run falls in `(from, to]` while in [mode].
  bool isDue(DateTime from, DateTime to, HomeMode mode) {
    if (onlyIn != null && onlyIn != mode) return false;
    final next = nextRun(from);
    return next != null && !next.isAfter(to);
  }

  /// Whether the change from [before] to [after] starts this routine.
  bool isTriggeredBy(
    Device before,
    Device after,
    HomeMode mode,
    DateTime now,
  ) =>
      enabled &&
      trigger == TriggerKind.device &&
      triggerDeviceId == after.id &&
      before.isOn != after.isOn &&
      after.isOn == triggerState &&
      days.contains(now.weekday) &&
      (onlyIn == null || onlyIn == mode);

  @override
  List<Object?> get props => [
    id,
    name,
    trigger,
    enabled,
    minute,
    triggerDeviceId,
    triggerState,
    days,
    onlyIn,
    sceneId,
    actionDeviceId,
    actionOn,
    lastRun,
  ];
}

/// Names the first problem that stops [routine] from being saved.
String? automationError(Automation routine) {
  if (routine.name.trim().isEmpty) return 'Give the routine a name';
  if (routine.days.isEmpty) return 'Choose at least one day';
  if (routine.trigger == TriggerKind.device &&
      routine.triggerDeviceId == null) {
    return 'Choose the device that starts it';
  }
  if (routine.sceneId == null && routine.actionDeviceId == null) {
    return 'Choose what should happen';
  }
  if (routine.trigger == TriggerKind.device &&
      routine.triggerDeviceId == routine.actionDeviceId) {
    return 'A device cannot trigger itself';
  }
  return null;
}
