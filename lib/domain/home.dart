import 'package:homehub/core/core.dart';

enum DeviceKind {
  light('Light', 12),
  plug('Smart plug', 60),
  tv('TV', 110),
  speaker('Speaker', 15),
  fan('Fan', 45),
  blind('Blind', 0),
  lock('Lock', 0),
  thermostat('Thermostat', 900),
  contact('Door sensor', 0),
  motion('Motion sensor', 0);

  const DeviceKind(this.label, this.watts);

  final String label;

  /// Power draw at full level.
  final int watts;

  bool get hasLevel =>
      this == light || this == speaker || this == fan || this == blind;

  /// Sensors report a state; people and scenes cannot set it.
  bool get isSensor => this == contact || this == motion;
}

enum RoomKind { living, kitchen, bedroom, office, garage, bathroom, garden }

const minTarget = 16;
const maxTarget = 30;
const lowBattery = 20;

int clampTarget(int value) => value.clamp(minTarget, maxTarget);

class Room extends Entity {
  const Room({
    required this.id,
    required this.name,
    required this.kind,
    this.floor = 'Ground floor',
  });

  @override
  final String id;
  final String name;
  final RoomKind kind;
  final String floor;

  @override
  List<Object?> get props => [id, name, kind, floor];
}

/// Returns an error when another room already uses [name].
String? roomNameError(String name, Iterable<Room> rooms, {String? ignoreId}) {
  final wanted = name.trim().toLowerCase();
  if (wanted.isEmpty) return 'Enter a name';
  final taken = rooms.any(
    (r) => r.id != ignoreId && r.name.trim().toLowerCase() == wanted,
  );
  return taken ? 'You already have a room with this name' : null;
}

class Device extends Entity {
  const Device({
    required this.id,
    required this.name,
    required this.roomId,
    required this.kind,
    this.isOn = false,
    this.level = 100,
    this.isOnline = true,
    this.isFavourite = false,
    this.battery,
    this.measured,
    this.changedAt,
  });

  @override
  final String id;
  final String name;
  final String roomId;
  final DeviceKind kind;

  /// Locked for locks, open for blinds and door sensors, motion for motion
  /// sensors.
  final bool isOn;

  /// Percentage, or the target in Celsius for thermostats.
  final int level;
  final bool isOnline;
  final bool isFavourite;

  /// Percent remaining; null for mains-powered devices.
  final int? battery;

  /// Room temperature in Celsius reported by thermostats.
  final double? measured;
  final DateTime? changedAt;

  bool get isControllable => isOnline && !kind.isSensor;
  bool get hasLowBattery => battery != null && battery! <= lowBattery;

  /// A thermostat only draws power until the room reaches the target.
  bool get isHeating =>
      kind == DeviceKind.thermostat &&
      isOn &&
      (measured == null || measured! < level);

  double get currentWatts {
    if (!isOn || !isOnline) return 0;
    if (kind == DeviceKind.thermostat) {
      return isHeating ? kind.watts.toDouble() : 0;
    }
    return kind.hasLevel ? kind.watts * level / 100 : kind.watts.toDouble();
  }

  String get status {
    if (!isOnline) return 'Offline';
    return switch (kind) {
      DeviceKind.lock => isOn ? 'Locked' : 'Unlocked',
      DeviceKind.contact => isOn ? 'Open' : 'Closed',
      DeviceKind.motion => isOn ? 'Motion detected' : 'No motion',
      DeviceKind.blind => isOn ? 'Open $level%' : 'Closed',
      _ when !isOn => 'Off',
      DeviceKind.thermostat => isHeating ? 'Heating' : 'At target',
      _ => kind.hasLevel ? 'On, $level%' : 'On',
    };
  }

  Device copyWith({
    String? name,
    String? roomId,
    bool? isOn,
    int? level,
    bool? isFavourite,
    DateTime? changedAt,
  }) => Device(
    id: id,
    name: name ?? this.name,
    roomId: roomId ?? this.roomId,
    kind: kind,
    isOn: isOn ?? this.isOn,
    level: level ?? this.level,
    isOnline: isOnline,
    isFavourite: isFavourite ?? this.isFavourite,
    battery: battery,
    measured: measured,
    changedAt: changedAt ?? this.changedAt,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    roomId,
    kind,
    isOn,
    level,
    isOnline,
    isFavourite,
    battery,
    measured,
    changedAt,
  ];
}

double totalWatts(Iterable<Device> devices) =>
    devices.fold(0, (sum, d) => sum + d.currentWatts);

/// Mean of the reported temperatures, or null without a working thermostat.
double? averageTemperature(Iterable<Device> devices) {
  final readings = [
    for (final d in devices)
      if (d.isOnline && d.measured != null) d.measured!,
  ];
  if (readings.isEmpty) return null;
  return readings.reduce((a, b) => a + b) / readings.length;
}

enum DeviceFilter { all, on, offline, lowBattery, sensors }

enum DeviceSort { name, room, power }

List<Device> findDevices(
  Iterable<Device> devices, {
  required Map<String, String> roomNames,
  String query = '',
  DeviceFilter filter = DeviceFilter.all,
  DeviceSort sort = DeviceSort.name,
}) {
  final q = query.trim().toLowerCase();
  String room(Device d) => roomNames[d.roomId] ?? '';
  final result = devices.where((d) {
    final matches =
        q.isEmpty ||
        d.name.toLowerCase().contains(q) ||
        d.kind.label.toLowerCase().contains(q) ||
        room(d).toLowerCase().contains(q);
    return matches &&
        switch (filter) {
          DeviceFilter.all => true,
          DeviceFilter.on => d.isOn && d.isOnline && !d.kind.isSensor,
          DeviceFilter.offline => !d.isOnline,
          DeviceFilter.lowBattery => d.hasLowBattery,
          DeviceFilter.sensors => d.kind.isSensor,
        };
  }).toList();
  int byName(Device a, Device b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());
  return result..sort((a, b) {
    final primary = switch (sort) {
      DeviceSort.name => 0,
      DeviceSort.room => room(a).compareTo(room(b)),
      DeviceSort.power => b.currentWatts.compareTo(a.currentWatts),
    };
    return primary != 0 ? primary : byName(a, b);
  });
}
