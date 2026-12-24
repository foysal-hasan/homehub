import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/home.dart';
import '../../domain/scene.dart';
import '../widgets/looks.dart';

/// Creates or edits a scene, device by device.
class SceneFormPage extends StatefulWidget {
  const SceneFormPage({super.key, this.scene});

  final HomeScene? scene;

  @override
  State<SceneFormPage> createState() => _SceneFormPageState();
}

class _SceneFormPageState extends State<SceneFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.scene?.name);
  late SceneLook _look = widget.scene?.look ?? SceneLook.sunrise;
  late final Map<String, SceneStep> _steps = {
    for (final step in widget.scene?.steps ?? const <SceneStep>[])
      step.deviceId: step,
  };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _captureCurrent() {
    setState(() {
      final devices = context.read<CollectionCubit<Device>>().items;
      final captured = _steps.isEmpty
          ? devices.where((d) => d.isControllable)
          : devices.where((d) => _steps.containsKey(d.id));
      for (final device in captured.toList()) {
        _steps[device.id] = SceneStep.from(device);
      }
    });
    context.toast('Captured how your home is set now');
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_steps.isEmpty) {
      context.toast('Choose at least one device');
      return;
    }
    final cubit = context.read<CollectionCubit<HomeScene>>();
    final scene = HomeScene(
      id: widget.scene?.id ?? newId(),
      name: _name.text.trim(),
      look: _look,
      steps: _steps.values.toList(),
    );
    widget.scene == null ? cubit.add(scene) : cubit.update(scene);
    context
      ..pop<void>()
      ..toast('${scene.name} saved');
  }

  Future<void> _delete(HomeScene scene) async {
    final routines = context.read<CollectionCubit<Automation>>().items.where(
      (a) => a.sceneId == scene.id,
    );
    if (routines.isNotEmpty) {
      context.toast('Used by ${routines.first.name}. Change that first.');
      return;
    }
    final cubit = context.read<CollectionCubit<HomeScene>>()..remove(scene.id);
    context
      ..showUndo('${scene.name} deleted', () => cubit.add(scene))
      ..pop<void>();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final rooms = context.watch<CollectionCubit<Room>>().items;
    final devices = context
        .watch<CollectionCubit<Device>>()
        .items
        .where((d) => !d.kind.isSensor)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(scene == null ? 'New scene' : 'Edit scene'),
        actions: [
          if (scene != null)
            IconButton(
              tooltip: 'Delete scene',
              onPressed: () => _delete(scene),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          onPressed: _save,
          child: Text('Save scene (${_steps.length} devices)'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: Validators.required,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final look in SceneLook.values)
                  _LookDot(
                    look: look,
                    isSelected: look == _look,
                    onTap: () => setState(() => _look = look),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _captureCurrent,
              icon: const Icon(Icons.camera_rounded),
              label: const Text('Use how my home is set now'),
            ),
            for (final room in rooms) ...[
              if (devices.any((d) => d.roomId == room.id)) ...[
                SectionHeader(room.name),
                Card(
                  child: Column(
                    children: [
                      for (final device in devices.where(
                        (d) => d.roomId == room.id,
                      ))
                        _StepEditor(
                          device: device,
                          step: _steps[device.id],
                          onChanged: (step) => setState(
                            () => step == null
                                ? _steps.remove(device.id)
                                : _steps[device.id] = step,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _LookDot extends StatelessWidget {
  const _LookDot({
    required this.look,
    required this.isSelected,
    required this.onTap,
  });

  final SceneLook look;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = sceneLook(look);
    return IconButton(
      tooltip: '${look.name} style',
      isSelected: isSelected,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(48),
        backgroundColor: isSelected
            ? style.color
            : style.color.withValues(alpha: 0.14),
        foregroundColor: isSelected
            ? Colors.white
            : toneOf(context, style.color),
      ),
      onPressed: onTap,
      icon: Icon(style.icon, size: 22),
    );
  }
}

class _StepEditor extends StatelessWidget {
  const _StepEditor({
    required this.device,
    required this.step,
    required this.onChanged,
  });

  final Device device;
  final SceneStep? step;
  final ValueChanged<SceneStep?> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = step;
    final isThermostat = device.kind == DeviceKind.thermostat;
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.only(left: 4, right: 12),
          leading: Checkbox(
            value: current != null,
            onChanged: (v) => onChanged(v! ? SceneStep.from(device) : null),
          ),
          title: Text(device.name),
          subtitle: Text(current?.describe(device.kind) ?? 'Leave as it is'),
          trailing: current == null
              ? null
              : Switch(
                  value: current.isOn,
                  onChanged: (v) => onChanged(
                    SceneStep(
                      deviceId: device.id,
                      isOn: v,
                      level: current.level,
                    ),
                  ),
                ),
          onTap: () =>
              onChanged(current == null ? SceneStep.from(device) : null),
        ),
        if (current != null &&
            current.isOn &&
            (device.kind.hasLevel || isThermostat))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Slider(
              value: current.level.toDouble().clamp(
                isThermostat ? minTarget.toDouble() : 1,
                isThermostat ? maxTarget.toDouble() : 100,
              ),
              min: isThermostat ? minTarget.toDouble() : 1,
              max: isThermostat ? maxTarget.toDouble() : 100,
              onChanged: (v) => onChanged(
                SceneStep(deviceId: device.id, isOn: true, level: v.round()),
              ),
            ),
          ),
      ],
    );
  }
}
