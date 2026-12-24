# HomeHub

Smart home controller that knows which doors are open, what the month will cost and what should happen next.

## Features

**Home and devices**
- Home, Away and Night modes with an at-a-glance card for temperature, lights and power
- 22 seeded devices in 6 rooms: lights, blinds, locks, thermostats, plugs, media and sensors
- Device search by name, type or room, filters (on, offline, low battery, sensors) and three sort orders
- Device pages with live control, running cost, battery, history and the scenes and routines that use it
- Room management with duplicate-name checks; rooms with devices cannot be removed

**Automation**
- Scene editor that stores a state per device, or captures how the home is set now
- Routines triggered by time, sunrise, sunset or a device change, limited by weekday and home mode
- Offline devices are skipped and reported; routines never trigger other routines, so loops cannot form

**Climate**
- Draggable thermostat dial and a weekly heating plan with overlap checks

**Energy**
- Two-rate tariff, month forecast against a budget, week and 30-day usage with comparison, split by room

**Safety**
- Arming warns about open doors, and sensors raise alarms while armed
- People with roles, unique door codes and guest passes that expire
- Alert inbox and a filterable activity log

**Settings**: budget, peak and off-peak price, power warning, currency, temperature unit, auto-lock, theme.

<!-- screenshots:start -->
## Screenshots

<table>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/01_onboarding.png" alt="Onboarding" width="200"><br><sub>Onboarding</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/02_sign_in.png" alt="Sign in" width="200"><br><sub>Sign in</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/03_sign_up.png" alt="Sign up" width="200"><br><sub>Sign up</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/04_home.png" alt="Home" width="200"><br><sub>Home</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/05_room.png" alt="Room" width="200"><br><sub>Room</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/06_rooms.png" alt="Rooms" width="200"><br><sub>Rooms</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/07_devices.png" alt="Devices" width="200"><br><sub>Devices</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/08_light.png" alt="Light" width="200"><br><sub>Light</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/09_lock_code.png" alt="Lock code" width="200"><br><sub>Lock code</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/10_add_device.png" alt="Add device" width="200"><br><sub>Add device</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/11_climate.png" alt="Climate" width="200"><br><sub>Climate</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/12_heating_schedule.png" alt="Heating schedule" width="200"><br><sub>Heating schedule</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/13_scenes.png" alt="Scenes" width="200"><br><sub>Scenes</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/14_scene_editor.png" alt="Scene editor" width="200"><br><sub>Scene editor</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/15_routines.png" alt="Routines" width="200"><br><sub>Routines</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/16_routine_editor.png" alt="Routine editor" width="200"><br><sub>Routine editor</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/17_energy.png" alt="Energy" width="200"><br><sub>Energy</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/18_safety.png" alt="Safety" width="200"><br><sub>Safety</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/19_guest_pass.png" alt="Guest pass" width="200"><br><sub>Guest pass</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/20_alerts.png" alt="Alerts" width="200"><br><sub>Alerts</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/21_activity.png" alt="Activity" width="200"><br><sub>Activity</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/22_settings.png" alt="Settings" width="200"><br><sub>Settings</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/23_home_dark.png" alt="Home dark" width="200"><br><sub>Home dark</sub></td></tr>
</table>

<!-- screenshots:end -->

## Getting started

```
flutter pub get
flutter run
```

Demo account: `alex@example.com` / `demo1234`.
Try door code `4821` (owner), `2468` (child, refused) or `9042` (expired guest).

## Architecture

```
lib/
  app.dart          composition root: brand, providers, tabs
  domain/           home, scene, automation, climate, energy, safety rules
  data/             JSON mappers and the mock seed
  presentation/
    cubits/         HomeController (applies changes, logs, starts routines), settings
    pages/          one file per screen
    widgets/        shared controls, dial, timeline, artwork
  core/             REST client, mock server, account, design system
```

Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Connect your backend

```
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://api.yours.com/v1
```

| Collection | Fields |
|---|---|
| `/rooms` | id, name, kind, floor |
| `/devices` | id, name, roomId, kind, isOn, level, isOnline, isFavourite, battery, measured, changedAt |
| `/scenes` | id, name, look, steps[deviceId, isOn, level] |
| `/automations` | id, name, trigger, enabled, minute, triggerDeviceId, triggerState, days, onlyIn, sceneId, actionDeviceId, actionOn, lastRun |
| `/heating` | id, deviceId, days, start, end, target |
| `/energy` | id, date, byRoom, peakShare |
| `/members` | id, name, role, code, accessUntil |
| `/events` | id, at, title, detail, source, deviceId, isAlarm |

## Testing

```
flutter test
UPDATE_SCREENSHOTS=true flutter test test/screenshots_test.dart
```

## Limitations

- No real hardware is contacted. Sensors change through the test signal on their page.
- Routines and heating periods run only while the app is open. A hub or server must run them in production.
- Sunrise and sunset are estimated from the date at latitude 51.5.
- Room temperatures are fixed readings; heating does not change them.
- Door codes are stored unencrypted in the demo backend.
