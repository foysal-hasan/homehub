import 'package:homehub/core/core.dart';

import 'automation.dart';
import 'energy.dart';
import 'home.dart';

enum MemberRole {
  owner('Owner', 'Full control, including people and settings'),
  adult('Adult', 'Controls every device and door'),
  child('Child', 'Controls rooms, cannot unlock doors'),
  guest('Guest', 'Can unlock doors until the pass expires');

  const MemberRole(this.label, this.summary);

  final String label;
  final String summary;
}

class Member extends Entity {
  const Member({
    required this.id,
    required this.name,
    required this.role,
    required this.code,
    this.accessUntil,
  });

  @override
  final String id;
  final String name;
  final MemberRole role;

  /// Four-digit door code.
  final String code;

  /// Last moment a guest pass works.
  final DateTime? accessUntil;

  bool isExpired(DateTime now) =>
      role == MemberRole.guest &&
      (accessUntil == null || !accessUntil!.isAfter(now));

  bool canUnlock(DateTime now) => role != MemberRole.child && !isExpired(now);

  @override
  List<Object?> get props => [id, name, role, code, accessUntil];
}

String? codeError(String code, Iterable<Member> members, {String? ignoreId}) {
  if (!RegExp(r'^\d{4}$').hasMatch(code)) return 'Use 4 digits';
  if (code.split('').toSet().length == 1) return 'Too easy to guess';
  if (members.any((m) => m.id != ignoreId && m.code == code)) {
    return 'Someone else uses this code';
  }
  return null;
}

/// A home must always keep one owner.
bool canRemoveMember(Member member, Iterable<Member> members) =>
    member.role != MemberRole.owner ||
    members.where((m) => m.role == MemberRole.owner).length > 1;

enum EventSource {
  person('People'),
  scene('Scenes'),
  routine('Routines'),
  schedule('Heating'),
  security('Security');

  const EventSource(this.label);

  final String label;
}

class ActivityEvent extends Entity {
  const ActivityEvent({
    required this.id,
    required this.at,
    required this.title,
    required this.detail,
    required this.source,
    this.deviceId,
    this.isAlarm = false,
  });

  @override
  final String id;
  final DateTime at;
  final String title;
  final String detail;
  final EventSource source;
  final String? deviceId;
  final bool isAlarm;

  @override
  List<Object?> get props => [id, at, title, detail, source, deviceId, isAlarm];
}

/// Reasons the home is not secure enough to arm.
List<Device> armingIssues(Iterable<Device> devices) => devices
    .where(
      (d) =>
          d.isOnline &&
          ((d.kind == DeviceKind.lock && !d.isOn) ||
              (d.kind == DeviceKind.contact && d.isOn)),
    )
    .toList();

enum AlertKind { alarm, unlocked, offline, battery, load, budget }

class HomeAlert extends Equatable {
  const HomeAlert({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    this.deviceId,
  });

  /// Stable while the condition lasts, so a dismissal sticks.
  final String id;
  final AlertKind kind;
  final String title;
  final String detail;
  final String? deviceId;

  bool get isUrgent => kind == AlertKind.alarm || kind == AlertKind.unlocked;

  @override
  List<Object?> get props => [id, kind, title, detail, deviceId];
}

/// Everything that needs attention, most urgent first.
List<HomeAlert> buildAlerts({
  required Iterable<Device> devices,
  required Iterable<ActivityEvent> events,
  required HomeMode mode,
  required BudgetForecast budget,
  required int loadLimit,
  required DateTime now,
  Set<String> dismissed = const {},
}) {
  final load = totalWatts(devices).round();
  final alerts = [
    for (final e in events)
      if (e.isAlarm && now.difference(e.at).inHours < 24)
        HomeAlert(
          id: 'alarm-${e.id}',
          kind: AlertKind.alarm,
          title: e.title,
          detail: e.detail,
          deviceId: e.deviceId,
        ),
    for (final d in devices)
      if (d.isOnline && d.kind == DeviceKind.lock && !d.isOn)
        HomeAlert(
          id: 'unlocked-${d.id}-${d.changedAt?.millisecondsSinceEpoch}',
          kind: AlertKind.unlocked,
          title: '${d.name} is unlocked',
          detail: mode.isArmed
              ? 'The home is armed. Lock it now.'
              : 'Lock it from here if nobody is using it.',
          deviceId: d.id,
        ),
    for (final d in devices)
      if (!d.isOnline)
        HomeAlert(
          id: 'offline-${d.id}',
          kind: AlertKind.offline,
          title: '${d.name} is offline',
          detail: 'Scenes and routines skip it until it reconnects.',
          deviceId: d.id,
        ),
    for (final d in devices)
      if (d.hasLowBattery)
        HomeAlert(
          id: 'battery-${d.id}',
          kind: AlertKind.battery,
          title: '${d.name} battery at ${d.battery}%',
          detail: 'Replace the battery soon.',
          deviceId: d.id,
        ),
    if (load > loadLimit)
      HomeAlert(
        id: 'load-$loadLimit',
        kind: AlertKind.load,
        title: 'High power use',
        detail: '$load W is above your $loadLimit W limit.',
      ),
    if (budget.willExceed)
      HomeAlert(
        id: 'budget-${now.year}-${now.month}',
        kind: AlertKind.budget,
        title: 'Energy budget at risk',
        detail: 'This month is heading over your budget.',
      ),
  ];
  return alerts.where((a) => !dismissed.contains(a.id)).toList();
}
