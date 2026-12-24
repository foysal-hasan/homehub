import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/home.dart';
import '../../domain/scene.dart';
import '../widgets/day_picker.dart';
import '../widgets/looks.dart';
import '../widgets/routine_fields.dart';

/// Creates or edits a routine as "when, only if, then".
class AutomationFormPage extends StatefulWidget {
  const AutomationFormPage({super.key, this.routine});

  final Automation? routine;

  @override
  State<AutomationFormPage> createState() => _AutomationFormPageState();
}

class _AutomationFormPageState extends State<AutomationFormPage> {
  late final _name = TextEditingController(text: widget.routine?.name);
  late TriggerKind _trigger = widget.routine?.trigger ?? TriggerKind.time;
  late int _minute = widget.routine?.minute ?? 420;
  late String? _triggerDeviceId = widget.routine?.triggerDeviceId;
  late bool _triggerState = widget.routine?.triggerState ?? true;
  late Set<int> _days = widget.routine?.days ?? everyDay;
  late HomeMode? _onlyIn = widget.routine?.onlyIn;
  late bool _runsScene = widget.routine?.actionDeviceId == null;
  late String? _sceneId = widget.routine?.sceneId;
  late String? _actionDeviceId = widget.routine?.actionDeviceId;
  late bool _actionOn = widget.routine?.actionOn ?? true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Automation _build() => Automation(
    id: widget.routine?.id ?? newId(),
    name: _name.text.trim(),
    trigger: _trigger,
    enabled: widget.routine?.enabled ?? true,
    minute: _minute,
    triggerDeviceId: _trigger == TriggerKind.device ? _triggerDeviceId : null,
    triggerState: _triggerState,
    days: _days,
    onlyIn: _onlyIn,
    sceneId: _runsScene ? _sceneId : null,
    actionDeviceId: _runsScene ? null : _actionDeviceId,
    actionOn: _actionOn,
    lastRun: widget.routine?.lastRun,
  );

  void _save() {
    final routine = _build();
    final error = automationError(routine);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final cubit = context.read<CollectionCubit<Automation>>();
    widget.routine == null ? cubit.add(routine) : cubit.update(routine);
    context
      ..pop<void>()
      ..toast('${routine.name} saved');
  }

  void _delete(Automation routine) {
    final cubit = context.read<CollectionCubit<Automation>>()
      ..remove(routine.id);
    context
      ..showUndo('${routine.name} deleted', () => cubit.add(routine))
      ..pop<void>();
  }

  Future<void> _pickTime() async {
    final minute = await pickMinute(context, _minute);
    if (minute != null && mounted) setState(() => _minute = minute);
  }

  @override
  Widget build(BuildContext context) {
    final devices = context.watch<CollectionCubit<Device>>().items;
    final scenes = context.watch<CollectionCubit<HomeScene>>().items;
    final routine = widget.routine;
    final sun = SunTimes.forDate(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: Text(routine == null ? 'New routine' : 'Edit routine'),
        actions: [
          if (routine != null)
            IconButton(
              tooltip: 'Delete routine',
              onPressed: () => _delete(routine),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.error,
                  ),
                ),
              ),
            FilledButton(onPressed: _save, child: const Text('Save routine')),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          RoutineStep(
            icon: triggerIcon(_trigger),
            title: 'When',
            children: [
              DropdownButtonFormField<TriggerKind>(
                initialValue: _trigger,
                isExpanded: true,
                items: [
                  for (final kind in TriggerKind.values)
                    DropdownMenuItem(value: kind, child: Text(kind.label)),
                ],
                onChanged: (v) => setState(() => _trigger = v!),
              ),
              if (_trigger == TriggerKind.time)
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule_rounded),
                  label: Text(formatMinute(_minute)),
                ),
              if (_trigger == TriggerKind.sunrise ||
                  _trigger == TriggerKind.sunset)
                Text(
                  'Today that is about '
                  '${formatMinute(_trigger == TriggerKind.sunrise ? sun.sunrise : sun.sunset)}'
                  '. It moves with the seasons.',
                  style: context.text.bodyMedium,
                ),
              if (_trigger == TriggerKind.device) ...[
                DevicePicker(
                  label: 'Device',
                  devices: devices,
                  value: _triggerDeviceId,
                  onChanged: (id) => setState(() => _triggerDeviceId = id),
                ),
                OnOff(
                  value: _triggerState,
                  on: 'On or open',
                  off: 'Off or closed',
                  onChanged: (v) => setState(() => _triggerState = v),
                ),
              ],
            ],
          ),
          RoutineStep(
            icon: Icons.filter_alt_outlined,
            title: 'Only if',
            children: [
              DayPicker(
                selected: _days,
                onChanged: (days) => setState(() => _days = days),
              ),
              ChoiceChips<HomeMode?>(
                values: const [null, ...HomeMode.values],
                selected: _onlyIn,
                labelOf: (mode) => mode?.label ?? 'Any mode',
                onSelected: (mode) => setState(() => _onlyIn = mode),
              ),
            ],
          ),
          RoutineStep(
            icon: Icons.play_arrow_rounded,
            title: 'Then',
            children: [
              OnOff(
                value: _runsScene,
                on: 'Run a scene',
                off: 'Set a device',
                onChanged: (v) => setState(() => _runsScene = v),
              ),
              if (_runsScene)
                DropdownButtonFormField<String>(
                  key: const ValueKey('scene_picker'),
                  initialValue: scenes.any((s) => s.id == _sceneId)
                      ? _sceneId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Scene'),
                  items: [
                    for (final scene in scenes)
                      DropdownMenuItem(
                        value: scene.id,
                        child: Text(scene.name),
                      ),
                  ],
                  onChanged: (v) => setState(() => _sceneId = v),
                )
              else ...[
                DevicePicker(
                  label: 'Device to set',
                  devices: devices.where((d) => !d.kind.isSensor),
                  value: _actionDeviceId,
                  onChanged: (id) => setState(() => _actionDeviceId = id),
                ),
                OnOff(
                  value: _actionOn,
                  on: 'On, open or lock',
                  off: 'Off, close or unlock',
                  onChanged: (v) => setState(() => _actionOn = v),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
