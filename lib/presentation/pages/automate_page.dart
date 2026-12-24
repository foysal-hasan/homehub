import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/home.dart';
import '../../domain/scene.dart';
import '../cubits/home_controller.dart';
import '../widgets/looks.dart';
import '../widgets/scene_button.dart';
import 'automation_form.dart';
import 'scene_form.dart';

class AutomatePage extends StatefulWidget {
  const AutomatePage({super.key});

  @override
  State<AutomatePage> createState() => _AutomatePageState();
}

class _AutomatePageState extends State<AutomatePage> {
  bool _showsRoutines = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Automate'),
      actions: [
        IconButton(
          tooltip: _showsRoutines ? 'New routine' : 'New scene',
          onPressed: () => context.push<void>(
            _showsRoutines ? const AutomationFormPage() : const SceneFormPage(),
          ),
          icon: const Icon(Icons.add_rounded),
        ),
        const SizedBox(width: 4),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Scenes')),
                ButtonSegment(value: true, label: Text('Routines')),
              ],
              selected: {_showsRoutines},
              onSelectionChanged: (v) =>
                  setState(() => _showsRoutines = v.first),
            ),
          ),
        ),
        Expanded(
          child: _showsRoutines ? const _RoutineList() : const _SceneList(),
        ),
      ],
    ),
  );
}

class _SceneList extends StatelessWidget {
  const _SceneList();

  @override
  Widget build(BuildContext context) => CollectionView<HomeScene>(
    empty: EmptyState(
      icon: Icons.auto_awesome_outlined,
      title: 'No scenes yet',
      message: 'A scene sets many devices with one tap.',
      actionLabel: 'New scene',
      onAction: () => context.push<void>(const SceneFormPage()),
    ),
    builder: (context, scenes) => ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      itemCount: scenes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _SceneCard(scenes[i]),
    ),
  );
}

class _SceneCard extends StatelessWidget {
  const _SceneCard(this.scene);

  final HomeScene scene;

  @override
  Widget build(BuildContext context) {
    final look = sceneLook(scene.look);
    final isActive = scene.isActive(
      context.watch<CollectionCubit<Device>>().items,
    );
    return ArtTile(
      color: look.color,
      seed: scene.look.index + 4,
      radius: 24,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => runScene(context, scene),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
            child: Row(
              children: [
                Icon(look.icon, color: Colors.white, size: 34),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        scene.name,
                        style: context.text.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        isActive
                            ? 'Active now'
                            : '${scene.steps.length} devices, tap to run',
                        style: context.text.bodySmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isActive)
                  const Icon(Icons.check_circle_rounded, color: Colors.white),
                IconButton(
                  tooltip: 'Edit ${scene.name}',
                  onPressed: () =>
                      context.push<void>(SceneFormPage(scene: scene)),
                  icon: const Icon(Icons.tune_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoutineList extends StatelessWidget {
  const _RoutineList();

  @override
  Widget build(BuildContext context) => CollectionView<Automation>(
    empty: EmptyState(
      icon: Icons.bolt_outlined,
      title: 'No routines yet',
      message: 'Routines run by themselves at a time or when a device changes.',
      actionLabel: 'New routine',
      onAction: () => context.push<void>(const AutomationFormPage()),
    ),
    builder: (context, routines) => ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      itemCount: routines.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _RoutineCard(routines[i]),
    ),
  );
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard(this.routine);

  final Automation routine;

  @override
  Widget build(BuildContext context) {
    final devices = context.watch<CollectionCubit<Device>>();
    final scenes = context.watch<CollectionCubit<HomeScene>>();
    final muted = context.text.bodySmall?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
      onTap: () => context.push<void>(AutomationFormPage(routine: routine)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(triggerIcon(routine.trigger)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(routine.name, style: context.text.titleSmall),
                    Text(describeTrigger(routine, devices.items), style: muted),
                    Text(
                      describeAction(routine, devices.items, scenes.items),
                      style: muted,
                    ),
                  ],
                ),
              ),
              Switch(
                value: routine.enabled,
                onChanged: (v) => context
                    .read<CollectionCubit<Automation>>()
                    .update(routine.copyWith(enabled: v)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  _nextLabel(routine),
                  style: context.text.labelMedium?.copyWith(
                    color: routine.enabled
                        ? context.colors.primary
                        : context.colors.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  HomeController.of(context).runRoutine(routine);
                  context.toast('${routine.name} ran');
                },
                child: const Text('Run now'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _nextLabel(Automation routine) {
    if (!routine.enabled) return 'Paused';
    final now = DateTime.now();
    final next = routine.nextRun(now);
    if (next == null) return 'Waiting for the device';
    final day = next.isSameDay(now)
        ? 'today'
        : next.isSameDay(DateTime(now.year, now.month, now.day + 1))
        ? 'tomorrow'
        : Fmt.pattern('EEEE', next);
    return 'Next $day at ${Fmt.time(next)}';
  }
}

String describeTrigger(Automation routine, Iterable<Device> devices) {
  final mode = routine.onlyIn == null
      ? ''
      : ', only in ${routine.onlyIn!.label}';
  if (routine.trigger == TriggerKind.device) {
    final device = devices
        .where((d) => d.id == routine.triggerDeviceId)
        .firstOrNull;
    if (device == null) return 'Its trigger device was removed';
    final state = device.copyWith(isOn: routine.triggerState);
    return '${device.name}: ${_stateLabel(state)}$mode';
  }
  final at = routine.trigger == TriggerKind.time
      ? formatMinute(routine.minute)
      : routine.trigger.label;
  return '$at, ${describeDays(routine.days).toLowerCase()}$mode';
}

String _stateLabel(Device d) => switch (d.kind) {
  DeviceKind.lock => d.isOn ? 'locked' : 'unlocked',
  DeviceKind.contact || DeviceKind.blind => d.isOn ? 'opened' : 'closed',
  DeviceKind.motion => d.isOn ? 'movement' : 'no movement',
  _ => d.isOn ? 'turned on' : 'turned off',
};

String describeAction(
  Automation routine,
  Iterable<Device> devices,
  Iterable<HomeScene> scenes,
) {
  if (routine.sceneId != null) {
    final scene = scenes.where((s) => s.id == routine.sceneId).firstOrNull;
    return scene == null ? 'Its scene was removed' : 'Runs ${scene.name}';
  }
  final device = devices
      .where((d) => d.id == routine.actionDeviceId)
      .firstOrNull;
  if (device == null) return 'Its device was removed';
  final verb = switch (device.kind) {
    DeviceKind.lock => routine.actionOn ? 'Locks' : 'Unlocks',
    DeviceKind.blind => routine.actionOn ? 'Opens' : 'Closes',
    _ => routine.actionOn ? 'Turns on' : 'Turns off',
  };
  return '$verb ${device.name}';
}
