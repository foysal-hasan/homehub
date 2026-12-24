import 'package:homehub/core/core.dart';

import '../domain/automation.dart';
import '../domain/climate.dart';
import '../domain/energy.dart';
import '../domain/home.dart';
import '../domain/safety.dart';
import '../domain/scene.dart';

DateTime? _date(Object? json) =>
    json == null ? null : DateTime.parse(json as String).toLocal();

Set<int> _days(Object? json) => (json! as List<dynamic>).cast<int>().toSet();

RestRepository<Room> roomRepository(ApiClient api) => RestRepository(
  api: api,
  path: '/rooms',
  fromJson: (j) => Room(
    id: j['id'] as String,
    name: j['name'] as String,
    kind: RoomKind.values.byName(j['kind'] as String),
    floor: j['floor'] as String,
  ),
  toJson: (r) => {
    'id': r.id,
    'name': r.name,
    'kind': r.kind.name,
    'floor': r.floor,
  },
);

RestRepository<Device> deviceRepository(ApiClient api) => RestRepository(
  api: api,
  path: '/devices',
  fromJson: (j) => Device(
    id: j['id'] as String,
    name: j['name'] as String,
    roomId: j['roomId'] as String,
    kind: DeviceKind.values.byName(j['kind'] as String),
    isOn: j['isOn'] as bool,
    level: (j['level'] as num).toInt(),
    isOnline: j['isOnline'] as bool? ?? true,
    isFavourite: j['isFavourite'] as bool? ?? false,
    battery: (j['battery'] as num?)?.toInt(),
    measured: (j['measured'] as num?)?.toDouble(),
    changedAt: _date(j['changedAt']),
  ),
  toJson: (d) => {
    'id': d.id,
    'name': d.name,
    'roomId': d.roomId,
    'kind': d.kind.name,
    'isOn': d.isOn,
    'level': d.level,
    'isOnline': d.isOnline,
    'isFavourite': d.isFavourite,
    'battery': d.battery,
    'measured': d.measured,
    'changedAt': d.changedAt?.toIso8601String(),
  },
);

RestRepository<HomeScene> sceneRepository(ApiClient api) => RestRepository(
  api: api,
  path: '/scenes',
  fromJson: (j) => HomeScene(
    id: j['id'] as String,
    name: j['name'] as String,
    look: SceneLook.values.byName(j['look'] as String),
    steps: [
      for (final s in (j['steps'] as List<dynamic>).cast<Json>())
        SceneStep(
          deviceId: s['deviceId'] as String,
          isOn: s['isOn'] as bool,
          level: (s['level'] as num).toInt(),
        ),
    ],
  ),
  toJson: (s) => {
    'id': s.id,
    'name': s.name,
    'look': s.look.name,
    'steps': [
      for (final step in s.steps)
        {'deviceId': step.deviceId, 'isOn': step.isOn, 'level': step.level},
    ],
  },
);

RestRepository<Automation> automationRepository(ApiClient api) =>
    RestRepository(
      api: api,
      path: '/automations',
      fromJson: (j) => Automation(
        id: j['id'] as String,
        name: j['name'] as String,
        trigger: TriggerKind.values.byName(j['trigger'] as String),
        enabled: j['enabled'] as bool,
        minute: (j['minute'] as num).toInt(),
        triggerDeviceId: j['triggerDeviceId'] as String?,
        triggerState: j['triggerState'] as bool,
        days: _days(j['days']),
        onlyIn: HomeMode.values.asNameMap()[j['onlyIn']],
        sceneId: j['sceneId'] as String?,
        actionDeviceId: j['actionDeviceId'] as String?,
        actionOn: j['actionOn'] as bool,
        lastRun: _date(j['lastRun']),
      ),
      toJson: (a) => {
        'id': a.id,
        'name': a.name,
        'trigger': a.trigger.name,
        'enabled': a.enabled,
        'minute': a.minute,
        'triggerDeviceId': a.triggerDeviceId,
        'triggerState': a.triggerState,
        'days': a.days.toList(),
        'onlyIn': a.onlyIn?.name,
        'sceneId': a.sceneId,
        'actionDeviceId': a.actionDeviceId,
        'actionOn': a.actionOn,
        'lastRun': a.lastRun?.toIso8601String(),
      },
    );

RestRepository<HeatingBlock> heatingRepository(ApiClient api) => RestRepository(
  api: api,
  path: '/heating',
  fromJson: (j) => HeatingBlock(
    id: j['id'] as String,
    deviceId: j['deviceId'] as String,
    days: _days(j['days']),
    start: (j['start'] as num).toInt(),
    end: (j['end'] as num).toInt(),
    target: (j['target'] as num).toInt(),
  ),
  toJson: (b) => {
    'id': b.id,
    'deviceId': b.deviceId,
    'days': b.days.toList(),
    'start': b.start,
    'end': b.end,
    'target': b.target,
  },
);

RestRepository<EnergyDay> energyRepository(ApiClient api) => RestRepository(
  api: api,
  path: '/energy',
  fromJson: (j) => EnergyDay(
    id: j['id'] as String,
    date: _date(j['date'])!,
    byRoom: (j['byRoom'] as Json).map(
      (room, kwh) => MapEntry(room, (kwh as num).toDouble()),
    ),
    peakShare: (j['peakShare'] as num).toDouble(),
  ),
  toJson: (e) => {
    'id': e.id,
    'date': e.date.toIso8601String(),
    'byRoom': e.byRoom,
    'peakShare': e.peakShare,
  },
);

RestRepository<Member> memberRepository(ApiClient api) => RestRepository(
  api: api,
  path: '/members',
  fromJson: (j) => Member(
    id: j['id'] as String,
    name: j['name'] as String,
    role: MemberRole.values.byName(j['role'] as String),
    code: j['code'] as String,
    accessUntil: _date(j['accessUntil']),
  ),
  toJson: (m) => {
    'id': m.id,
    'name': m.name,
    'role': m.role.name,
    'code': m.code,
    'accessUntil': m.accessUntil?.toIso8601String(),
  },
);

RestRepository<ActivityEvent> eventRepository(ApiClient api) => RestRepository(
  api: api,
  path: '/events',
  fromJson: (j) => ActivityEvent(
    id: j['id'] as String,
    at: _date(j['at'])!,
    title: j['title'] as String,
    detail: j['detail'] as String,
    source: EventSource.values.byName(j['source'] as String),
    deviceId: j['deviceId'] as String?,
    isAlarm: j['isAlarm'] as bool? ?? false,
  ),
  toJson: (e) => {
    'id': e.id,
    'at': e.at.toIso8601String(),
    'title': e.title,
    'detail': e.detail,
    'source': e.source.name,
    'deviceId': e.deviceId,
    'isAlarm': e.isAlarm,
  },
);
