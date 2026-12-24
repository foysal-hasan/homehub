import 'package:homehub/app.dart';
import 'package:homehub/data/mock_seed.dart';
import 'package:homehub/domain/home.dart';
import 'package:homehub/domain/scene.dart';

import 'support/test_app.dart';

void main() {
  smokeTest(
    name: 'homehub',
    seed: mockSeed,
    app: (s) => HomehubApp(services: s),
  );

  const lamp = Device(
    id: 'a',
    name: 'Lamp',
    roomId: 'office',
    kind: DeviceKind.light,
    isOn: true,
    level: 50,
  );

  test('dimmed lights draw proportional power', () {
    expect(lamp.currentWatts, 6);
    expect(totalWatts([lamp, lamp.copyWith(isOn: false)]), 6);
  });

  test('scene returns only changed devices', () {
    const scene = HomeScene(
      id: 's',
      name: 'Off',
      look: SceneLook.night,
      steps: [SceneStep(deviceId: 'a', isOn: false)],
    );
    expect(scene.changes([lamp]).single.isOn, isFalse);
    expect(scene.changes([lamp.copyWith(isOn: false)]), isEmpty);
    expect(scene.isActive([lamp]), isFalse);
    expect(scene.isActive([lamp.copyWith(isOn: false)]), isTrue);
  });

  Future<void> launch(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpTestApp(
      tester,
      name: 'homehub',
      seed: mockSeed,
      app: (s) => HomehubApp(services: s),
    );
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('running a scene turns the lights off', (tester) async {
    await launch(tester);
    expect(find.text('On, 40%'), findsOneWidget);
    await tester.tab(2);
    await tester.open(find.text('Good night'));
    await tester.tab(0);
    expect(find.text('On, 40%'), findsNothing);
    await close(tester);
  });

  testWidgets('arming the home turns a sensor signal into an alarm', (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.byKey(const ValueKey('mode_away')));
    await settle(tester);
    expect(find.text('Watching the house'), findsOneWidget);
    await tester.tab(4);
    await tester.open(find.text('Garage motion'));
    await tester.open(find.text('Send test signal'));
    expect(find.text('Motion detected'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tab(0);
    expect(find.textContaining('Alarm: Garage motion'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a deleted routine can be restored', (tester) async {
    await launch(tester);
    await tester.tab(2);
    await tester.tap(find.text('Routines'));
    await settle(tester);
    await tester.open(find.text('Weekday wake-up'));
    await tester.tap(find.byTooltip('Delete routine'));
    await settle(tester);
    expect(find.text('Weekday wake-up'), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('Weekday wake-up'), findsOneWidget);
    await close(tester);
  });
}
