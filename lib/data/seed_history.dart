import 'dart:math' as math;

import 'package:homehub/core/core.dart';

final seedNow = DateTime.now();

String ago({int days = 0, int hours = 0, int minutes = 0}) => seedNow
    .subtract(Duration(days: days, hours: hours, minutes: minutes))
    .toIso8601String();

/// A fixed clock time some days ago, always in the past.
String at(int daysAgo, int hour, int minute) => DateTime(
  seedNow.year,
  seedNow.month,
  seedNow.day - daysAgo,
  hour,
  minute,
).toIso8601String();

Json _event(
  String id,
  String at,
  String title,
  String detail,
  String source, [
  String? deviceId,
]) => {
  'id': id,
  'at': at,
  'title': title,
  'detail': detail,
  'source': source,
  'deviceId': deviceId,
  'isAlarm': false,
};

final seedEvents = [
  _event(
    'v1',
    ago(minutes: 48),
    'Front door locked',
    'By Priya Nair',
    'person',
    'd21',
  ),
  _event(
    'v2',
    ago(minutes: 52),
    'Front door unlocked',
    'Door code, Priya Nair',
    'person',
    'd21',
  ),
  _event('v3', at(1, 14, 30), 'Deep work', '2 devices changed', 'scene'),
  _event(
    'v4',
    at(1, 16, 0),
    'Main thermostat set to 21°C',
    'Heating schedule',
    'schedule',
    'd5',
  ),
  _event('v5', at(1, 12, 14), 'Back door closed', 'Kitchen', 'security', 'd16'),
  _event('v6', at(1, 12, 9), 'Back door opened', 'Kitchen', 'security', 'd16'),
  _event('v7', at(1, 6, 45), 'Weekday wake-up', 'Ran Good morning', 'routine'),
  _event('v8', at(2, 23, 0), 'Lock up at night', 'Ran Good night', 'routine'),
  _event('v9', at(2, 20, 12), 'Movie night', '6 devices changed', 'scene'),
  _event(
    'v10',
    at(2, 18, 40),
    'Extractor fan went offline',
    'Bathroom',
    'security',
    'd20',
  ),
  _event(
    'v11',
    at(3, 17, 25),
    'Garage door locked',
    'By Alex Morgan',
    'person',
    'd13',
  ),
  _event(
    'v12',
    at(3, 16, 50),
    'Garage door unlocked',
    'Door code, Marta Kowal',
    'person',
    'd13',
  ),
  _event(
    'v13',
    at(4, 9, 5),
    'Home armed',
    'Mode set to Away by Alex Morgan',
    'security',
  ),
  _event(
    'v14',
    at(5, 19, 30),
    'Work light turned off',
    'By Theo Morgan',
    'person',
    'd14',
  ),
  _event('v15', at(6, 18, 15), 'Dinner time', '3 devices changed', 'scene'),
];

final seedEnergy = [for (var i = 0; i < 65; i++) _energyDay(i)];

Json _energyDay(int age) {
  final random = math.Random(age * 31 + 7);
  final date = DateTime(seedNow.year, seedNow.month, seedNow.day - age, 12);
  final weekend = date.weekday > 5 ? 1.25 : 1.0;
  double use(double base) => double.parse(
    (base * weekend * (0.8 + random.nextDouble() * 0.45)).toStringAsFixed(2),
  );
  return {
    'id': 'e$age',
    'date': date.toIso8601String(),
    'byRoom': {
      'living': use(3.4),
      'kitchen': use(2.6),
      'bedroom': use(1.3),
      'office': use(1.5),
      'bathroom': use(0.7),
      'garage': use(0.3),
    },
    'peakShare': 0.32 + random.nextInt(20) / 100,
  };
}
