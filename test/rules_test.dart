import 'package:homehub/domain/automation.dart';
import 'package:homehub/domain/climate.dart';
import 'package:homehub/domain/energy.dart';
import 'package:homehub/domain/home.dart';
import 'package:homehub/domain/safety.dart';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // A Monday.
  final monday = DateTime(2026, 6, 1, 8);

  group('automation', () {
    const weekday = Automation(
      id: 'a',
      name: 'Wake',
      trigger: TriggerKind.time,
      minute: 7 * 60,
      days: {1, 2, 3, 4, 5},
      sceneId: 's',
    );

    test('next run skips to the next allowed day', () {
      expect(weekday.nextRun(monday), DateTime(2026, 6, 2, 7));
      expect(
        weekday.nextRun(DateTime(2026, 6, 5, 7)),
        DateTime(2026, 6, 8, 7),
        reason: 'Friday at the exact minute rolls over to Monday',
      );
      expect(weekday.copyWith(enabled: false).nextRun(monday), isNull);
    });

    test('is due once inside the checked window', () {
      final at = DateTime(2026, 6, 2, 7);
      final before = at.subtract(const Duration(seconds: 10));
      expect(weekday.isDue(before, at, HomeMode.home), isTrue);
      expect(
        weekday.isDue(at, at.add(const Duration(minutes: 1)), HomeMode.home),
        isFalse,
      );
    });

    test('device triggers need a real change in the right mode', () {
      const sensor = Device(
        id: 'm',
        name: 'Motion',
        roomId: 'g',
        kind: DeviceKind.motion,
      );
      const routine = Automation(
        id: 'b',
        name: 'Light',
        trigger: TriggerKind.device,
        triggerDeviceId: 'm',
        onlyIn: HomeMode.night,
        actionDeviceId: 'l',
      );
      final moved = sensor.copyWith(isOn: true);
      bool runs(Device from, Device to, HomeMode mode) =>
          routine.isTriggeredBy(from, to, mode, monday);
      expect(runs(sensor, moved, HomeMode.night), isTrue);
      expect(runs(sensor, moved, HomeMode.home), isFalse);
      expect(runs(moved, moved, HomeMode.night), isFalse);
      expect(runs(moved, sensor, HomeMode.night), isFalse);
    });

    test('validation refuses self-triggering devices', () {
      const loop = Automation(
        id: 'c',
        name: 'Loop',
        trigger: TriggerKind.device,
        triggerDeviceId: 'x',
        actionDeviceId: 'x',
      );
      expect(automationError(loop), 'A device cannot trigger itself');
      expect(automationError(weekday), isNull);
    });

    test('days are longer in summer', () {
      final summer = SunTimes.forDate(DateTime(2026, 6, 21));
      final winter = SunTimes.forDate(DateTime(2026, 12, 21));
      expect(summer.sunset - summer.sunrise, greaterThan(16 * 60));
      expect(winter.sunset - winter.sunrise, lessThan(8 * 60 + 15));
    });
  });

  group('heating', () {
    HeatingBlock block(String id, Set<int> days, int start, int end) =>
        HeatingBlock(
          id: id,
          deviceId: 'd',
          days: days,
          start: start * 60,
          end: end * 60,
          target: 20,
        );

    test('touching periods are fine, overlapping ones are not', () {
      final morning = block('1', {1}, 6, 9);
      expect(blockError(block('2', {1}, 9, 12), [morning]), isNull);
      expect(blockError(block('2', {2}, 7, 8), [morning]), isNull);
      expect(blockError(block('2', {1, 2}, 8, 10), [morning]), isNotNull);
      expect(blockError(block('1', {1}, 7, 10), [morning]), isNull);
      expect(blockError(block('2', {1}, 12, 12), const []), isNotNull);
    });

    test('start is found across midnight', () {
      final early = block('1', {2}, 0, 3);
      expect(
        early.startsBetween(
          DateTime(2026, 6, 1, 23, 59),
          DateTime(2026, 6, 2, 0, 1),
        ),
        isTrue,
      );
    });

    test('Fahrenheit conversion', () {
      expect(TemperatureUnit.fahrenheit.format(20), '68°');
    });
  });

  group('energy', () {
    const tariff = Tariff(peak: 40, offPeak: 20);
    EnergyDay day(DateTime date, double kwh) =>
        EnergyDay(id: '$date', date: date, byRoom: {'a': kwh}, peakShare: 0.5);

    test('cost blends both rates into whole cents', () {
      expect(tariff.costCents(day(monday, 10)), 300);
    });

    test('report compares with the period before', () {
      final days = [
        for (var i = 0; i < 14; i++)
          day(DateTime(2026, 6, 14 - i), i < 7 ? 5 : 10),
      ];
      final report = EnergyReport.build(
        days,
        EnergyRange.week,
        tariff,
        DateTime(2026, 6, 14),
      );
      expect(report.days, hasLength(7));
      expect(report.change, -0.5);
      expect(averageKwh([]), 0);
    });

    test('forecast extends the month so far', () {
      final forecast = BudgetForecast.build(
        [
          day(DateTime(2026, 6), 10),
          day(DateTime(2026, 6, 2), 10),
          day(DateTime(2026, 5, 31), 99),
        ],
        tariff,
        8000,
        DateTime(2026, 6, 2),
      );
      expect(forecast.spentCents, 600);
      expect(forecast.projectedCents, 9000);
      expect(forecast.willExceed, isTrue);
    });
  });

  group('safety', () {
    Member member(MemberRole role, {DateTime? until}) => Member(
      id: role.name,
      name: role.label,
      role: role,
      code: '1234',
      accessUntil: until,
    );

    test('children and expired guests cannot unlock', () {
      expect(member(MemberRole.child).canUnlock(monday), isFalse);
      expect(
        member(MemberRole.guest, until: monday).canUnlock(monday),
        isFalse,
      );
      expect(
        member(
          MemberRole.guest,
          until: monday.add(const Duration(minutes: 1)),
        ).canUnlock(monday),
        isTrue,
      );
    });

    test('door codes are unique and not trivial', () {
      final members = [member(MemberRole.owner)];
      expect(codeError('1234', members), isNotNull);
      expect(codeError('1234', members, ignoreId: 'owner'), isNull);
      expect(codeError('7777', members), isNotNull);
      expect(codeError('12', members), isNotNull);
    });

    test('the last owner stays', () {
      final owner = member(MemberRole.owner);
      expect(canRemoveMember(owner, [owner]), isFalse);
    });

    test('alerts disappear once dismissed', () {
      const door = Device(
        id: 'f',
        name: 'Front door',
        roomId: 'h',
        kind: DeviceKind.lock,
        battery: 10,
      );
      const budget = BudgetForecast(
        spentCents: 0,
        projectedCents: 0,
        budgetCents: 100,
      );
      List<HomeAlert> alerts([Set<String> dismissed = const {}]) => buildAlerts(
        devices: const [door],
        events: const [],
        mode: HomeMode.home,
        budget: budget,
        loadLimit: 100,
        now: monday,
        dismissed: dismissed,
      );
      expect(alerts().map((a) => a.kind), [
        AlertKind.unlocked,
        AlertKind.battery,
      ]);
      expect(alerts({'battery-f'}), hasLength(1));
      expect(armingIssues(const [door]), [door]);
    });
  });

  test('device search filters by room and sorts by power', () {
    const lamp = Device(
      id: '1',
      name: 'Lamp',
      roomId: 'k',
      kind: DeviceKind.light,
      isOn: true,
    );
    const tv = Device(
      id: '2',
      name: 'Screen',
      roomId: 'k',
      kind: DeviceKind.tv,
      isOn: true,
    );
    final found = findDevices(
      const [lamp, tv],
      roomNames: const {'k': 'Kitchen'},
      query: 'kitch',
      sort: DeviceSort.power,
    );
    expect(found, [tv, lamp]);
    expect(
      roomNameError(' kitchen ', const [
        Room(id: 'k', name: 'Kitchen', kind: RoomKind.kitchen),
      ]),
      isNotNull,
    );
  });
}
