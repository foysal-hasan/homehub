import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/climate.dart';
import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../../domain/scene.dart';
import 'home_settings_cubit.dart';

/// Applies every device change: writes it, records it in the activity log and
/// starts the routines it triggers.
class HomeController {
  HomeController.of(BuildContext context)
    : _devices = context.read(),
      _scenes = context.read(),
      _automations = context.read(),
      _heating = context.read(),
      _events = context.read(),
      _settings = context.read(),
      _actor = context.read<AccountCubit>().state.user?.name ?? 'You';

  final CollectionCubit<Device> _devices;
  final CollectionCubit<HomeScene> _scenes;
  final CollectionCubit<Automation> _automations;
  final CollectionCubit<HeatingBlock> _heating;
  final CollectionCubit<ActivityEvent> _events;
  final HomeSettingsCubit _settings;
  final String _actor;

  void setDevice(Device next) {
    _apply(next, startsRoutines: true);
    _log(_describe(next), 'By $_actor', EventSource.person, next.id);
  }

  /// Number of devices changed.
  int runScene(HomeScene scene) {
    final changed = _applyScene(scene, startsRoutines: true);
    _log(scene.name, _count(changed), EventSource.scene);
    return changed;
  }

  int turnOffRoom(Room room) {
    final active = _devices.items.where(
      (d) =>
          d.roomId == room.id &&
          d.isOn &&
          d.isControllable &&
          d.kind != DeviceKind.lock &&
          d.kind != DeviceKind.blind,
    );
    for (final device in active) {
      _apply(device.copyWith(isOn: false), startsRoutines: true);
    }
    if (active.isEmpty) return 0;
    _log('${room.name} turned off', 'By $_actor', EventSource.person);
    return active.length;
  }

  /// Reports a sensor change, as the hub does when hardware sends one.
  void reportSensor(Device sensor, {required bool isOn}) {
    final next = sensor.copyWith(isOn: isOn);
    _apply(next, startsRoutines: true);
    final isAlarm = isOn && _settings.state.mode.isArmed;
    _log(
      isAlarm ? 'Alarm: ${_describe(next)}' : _describe(next),
      isAlarm
          ? 'While the home was set to ${_settings.state.mode.label}'
          : 'Reported by the sensor',
      EventSource.security,
      sensor.id,
      isAlarm,
    );
  }

  /// Handles a code typed on the door keypad. Returns the message to show.
  String enterCode(Device lock, String code, Iterable<Member> members) {
    final member = members.where((m) => m.code == code).firstOrNull;
    if (member == null || !member.canUnlock(DateTime.now())) {
      final reason = switch (member) {
        null => 'Unknown door code',
        Member(role: MemberRole.guest) => '${member.name}, pass expired',
        _ => '${member.name} may not unlock doors',
      };
      _log('${lock.name}: code refused', reason, EventSource.security, lock.id);
      return reason;
    }
    final next = lock.copyWith(isOn: false);
    _apply(next, startsRoutines: true);
    _log(
      _describe(next),
      'Door code, ${member.name}',
      EventSource.person,
      lock.id,
    );
    return 'Welcome, ${member.name}';
  }

  void setMode(HomeMode mode) {
    final settings = _settings.state;
    if (settings.mode == mode) return;
    _settings.save(settings.copyWith(mode: mode));
    if (mode.isArmed && settings.lockWhenArming) {
      for (final lock in _devices.items.where(
        (d) => d.kind == DeviceKind.lock && d.isControllable && !d.isOn,
      )) {
        _apply(lock.copyWith(isOn: true), startsRoutines: false);
        _log(
          _describe(lock.copyWith(isOn: true)),
          'Locked while arming',
          EventSource.security,
          lock.id,
        );
      }
    }
    _log(
      mode.isArmed ? 'Home armed' : 'Home disarmed',
      'Mode set to ${mode.label} by $_actor',
      EventSource.security,
    );
  }

  void runRoutine(Automation routine) {
    final result = _perform(routine);
    _automations.update(routine.copyWith(lastRun: DateTime.now()));
    _log(routine.name, result, EventSource.routine);
  }

  /// Runs everything scheduled in `(from, to]`.
  void runSchedules(DateTime from, DateTime to) {
    for (final routine in _automations.items) {
      if (routine.isDue(from, to, _settings.state.mode)) runRoutine(routine);
    }
    for (final block in _heating.items) {
      final device = _devices.byId(block.deviceId);
      if (device == null || !device.isControllable) continue;
      if (!block.startsBetween(from, to) || !block.isActiveAt(to)) continue;
      _apply(
        device.copyWith(isOn: true, level: block.target),
        startsRoutines: false,
      );
      _log(
        '${device.name} set to ${_temperature(block.target)}',
        'Heating schedule',
        EventSource.schedule,
        device.id,
      );
    }
  }

  String _perform(Automation routine) {
    final scene = routine.sceneId == null
        ? null
        : _scenes.byId(routine.sceneId!);
    if (scene != null) {
      return 'Ran ${scene.name}, ${_count(_applyScene(scene))}';
    }
    final device = routine.actionDeviceId == null
        ? null
        : _devices.byId(routine.actionDeviceId!);
    if (device == null) return 'Skipped, its scene or device was removed';
    if (!device.isControllable) return 'Skipped, ${device.name} is offline';
    final next = device.copyWith(isOn: routine.actionOn);
    _apply(next);
    return _describe(next);
  }

  int _applyScene(HomeScene scene, {bool startsRoutines = false}) {
    final changes = scene.changes(_devices.items);
    for (final device in changes) {
      _apply(device, startsRoutines: startsRoutines);
    }
    return changes.length;
  }

  /// Changes made by routines never start further routines, which rules out
  /// loops.
  void _apply(Device next, {bool startsRoutines = false}) {
    final before = _devices.byId(next.id);
    if (before == null) return;
    final now = DateTime.now();
    _devices.update(next.copyWith(changedAt: now));
    if (!startsRoutines) return;
    for (final routine in _automations.items) {
      if (routine.isTriggeredBy(before, next, _settings.state.mode, now)) {
        runRoutine(routine);
      }
    }
  }

  String _temperature(int celsius) =>
      '${_settings.state.unit.format(celsius)}'
      '${_settings.state.unit.symbol.substring(1)}';

  String _describe(Device d) => switch (d.kind) {
    DeviceKind.lock => '${d.name} ${d.isOn ? 'locked' : 'unlocked'}',
    DeviceKind.contact => '${d.name} ${d.isOn ? 'opened' : 'closed'}',
    DeviceKind.motion =>
      d.isOn ? '${d.name} detected movement' : '${d.name} is clear',
    DeviceKind.blind =>
      d.isOn ? '${d.name} opened to ${d.level}%' : '${d.name} closed',
    DeviceKind.thermostat when d.isOn =>
      '${d.name} set to ${_temperature(d.level)}',
    _ when d.isOn && d.kind.hasLevel => '${d.name} set to ${d.level}%',
    _ => '${d.name} turned ${d.isOn ? 'on' : 'off'}',
  };

  String _count(int devices) => switch (devices) {
    0 => 'nothing to change',
    1 => '1 device changed',
    _ => '$devices devices changed',
  };

  void _log(
    String title,
    String detail,
    EventSource source, [
    String? deviceId,
    bool isAlarm = false,
  ]) => _events.add(
    ActivityEvent(
      id: newId(),
      at: DateTime.now(),
      title: title,
      detail: detail,
      source: source,
      deviceId: deviceId,
      isAlarm: isAlarm,
    ),
  );
}
