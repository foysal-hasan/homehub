import 'package:homehub/app.dart';
import 'package:homehub/data/mock_seed.dart';

import 'support/test_app.dart';

void main() => screenTour(
  name: 'homehub',
  seed: mockSeed,
  app: (services) => HomehubApp(services: services),
  shots: [
    Shot('onboarding', (t) async {}, signedIn: false),
    Shot('sign_in', (t) => t.open(find.text('Skip')), signedIn: false),
    Shot('sign_up', (t) async {
      await t.open(find.text('Skip'));
      await t.open(find.textContaining('Create an account'));
    }, signedIn: false),
    Shot('home', (t) async {}),
    Shot('room', (t) => t.open(find.text('Living room'))),
    Shot('rooms', (t) => t.open(find.text('Manage'))),
    Shot('devices', (t) => t.open(find.textContaining('All 22'))),
    Shot('light', (t) => t.open(find.text('Floor lamp'))),
    Shot('lock_code', (t) async {
      await t.open(find.text('Front door'));
      await t.open(find.text('Try a door code'));
      await t.tap(find.text('4'));
      await t.tap(find.text('8'));
    }),
    Shot('add_device', (t) async {
      await t.open(find.textContaining('All 22'));
      await t.open(find.byTooltip('Add device'));
    }),
    Shot('climate', (t) => t.tab(1)),
    Shot('heating_schedule', (t) async {
      await t.tab(1);
      await t.open(find.text("Today's heating"));
    }),
    Shot('scenes', (t) => t.tab(2)),
    Shot('scene_editor', (t) async {
      await t.tab(2);
      await t.open(find.byTooltip('Edit Movie night'));
    }),
    Shot('routines', (t) async {
      await t.tab(2);
      await t.open(find.text('Routines'));
    }),
    Shot('routine_editor', (t) async {
      await t.tab(2);
      await t.open(find.text('Routines'));
      await t.open(find.text('Evening lamp'));
    }),
    Shot('energy', (t) => t.tab(3)),
    Shot('safety', (t) => t.tab(4)),
    Shot('guest_pass', (t) async {
      await t.tab(4);
      await t.open(find.text('Marta Kowal'));
    }),
    Shot('alerts', (t) => t.open(find.byTooltip('Alerts and activity'))),
    Shot('activity', (t) async {
      await t.open(find.byTooltip('Alerts and activity'));
      await t.open(find.text('Activity'));
    }),
    Shot('settings', (t) => t.open(find.byTooltip('Settings'))),
    Shot('home_dark', (t) async {}, mode: ThemeMode.dark),
  ],
);
