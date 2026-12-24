import 'package:homehub/core/core.dart';

import 'home.dart';

enum SceneLook { sunrise, cinema, night, away, dinner, focus }

/// Desired state of one device.
class SceneStep extends Equatable {
  const SceneStep({
    required this.deviceId,
    required this.isOn,
    this.level = 100,
  });

  factory SceneStep.from(Device device) =>
      SceneStep(deviceId: device.id, isOn: device.isOn, level: device.level);

  final String deviceId;
  final bool isOn;
  final int level;

  bool isMetBy(Device device) {
    if (device.isOn != isOn) return false;
    final comparesLevel =
        isOn && (device.kind.hasLevel || device.kind == DeviceKind.thermostat);
    return !comparesLevel || device.level == level;
  }

  String describe(DeviceKind kind) => switch (kind) {
    DeviceKind.lock => isOn ? 'Lock' : 'Unlock',
    DeviceKind.blind => isOn ? 'Open $level%' : 'Close',
    DeviceKind.thermostat => isOn ? 'Heat to $level°C' : 'Turn off',
    _ when !isOn => 'Turn off',
    _ => kind.hasLevel ? 'Turn on at $level%' : 'Turn on',
  };

  @override
  List<Object?> get props => [deviceId, isOn, level];
}

class HomeScene extends Entity {
  const HomeScene({
    required this.id,
    required this.name,
    required this.look,
    required this.steps,
  });

  @override
  final String id;
  final String name;
  final SceneLook look;
  final List<SceneStep> steps;

  /// Devices this scene would alter, in their new state. Offline devices,
  /// sensors and devices already in the wanted state are left out.
  List<Device> changes(Iterable<Device> devices) {
    final byId = {for (final d in devices) d.id: d};
    return [
      for (final step in steps)
        if (byId[step.deviceId] case final device?
            when device.isControllable && !step.isMetBy(device))
          device.copyWith(
            isOn: step.isOn,
            level: device.kind == DeviceKind.thermostat
                ? clampTarget(step.level)
                : step.isOn
                ? step.level
                : device.level,
          ),
    ];
  }

  List<Device> unreachable(Iterable<Device> devices) {
    final ids = {for (final s in steps) s.deviceId};
    return devices.where((d) => ids.contains(d.id) && !d.isOnline).toList();
  }

  /// True when every reachable device already matches the scene.
  bool isActive(Iterable<Device> devices) {
    final ids = {for (final s in steps) s.deviceId};
    final reachable = devices.where(
      (d) => ids.contains(d.id) && d.isControllable,
    );
    return reachable.isNotEmpty && changes(devices).isEmpty;
  }

  @override
  List<Object?> get props => [id, name, look, steps];
}
