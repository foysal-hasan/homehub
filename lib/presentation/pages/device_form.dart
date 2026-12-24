import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../widgets/looks.dart';

/// Pairs a new device or edits an existing one.
class DeviceFormPage extends StatefulWidget {
  const DeviceFormPage({super.key, this.initialRoomId, this.device});

  final String? initialRoomId;
  final Device? device;

  @override
  State<DeviceFormPage> createState() => _DeviceFormPageState();
}

class _DeviceFormPageState extends State<DeviceFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.device?.name);
  late String? _roomId = widget.device?.roomId ?? widget.initialRoomId;
  late DeviceKind _kind = widget.device?.kind ?? DeviceKind.light;
  late bool _isFavourite = widget.device?.isFavourite ?? false;

  bool get _isNew => widget.device == null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<CollectionCubit<Device>>();
    final existing = widget.device;
    if (existing == null) {
      final isBatteryPowered = _kind.isSensor || _kind == DeviceKind.lock;
      cubit.add(
        Device(
          id: newId(),
          name: _name.text.trim(),
          roomId: _roomId!,
          kind: _kind,
          isOn: _kind == DeviceKind.lock,
          level: _kind == DeviceKind.thermostat ? 20 : 100,
          battery: isBatteryPowered ? 100 : null,
          measured: _kind == DeviceKind.thermostat ? 19.5 : null,
          isFavourite: _isFavourite,
          changedAt: DateTime.now(),
        ),
      );
    } else {
      cubit.update(
        existing.copyWith(
          name: _name.text.trim(),
          roomId: _roomId,
          isFavourite: _isFavourite,
        ),
      );
    }
    context
      ..pop<void>()
      ..toast(_isNew ? '${_name.text.trim()} is connected' : 'Device saved');
  }

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<CollectionCubit<Room>>().items;
    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? 'Add device' : 'Edit device')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          onPressed: rooms.isEmpty ? null : _save,
          child: Text(_isNew ? 'Connect device' : 'Save changes'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (_isNew) ...[
              Text('What are you adding?', style: context.text.titleMedium),
              const SizedBox(height: 12),
              GridView.extent(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                maxCrossAxisExtent: 116,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.12,
                children: [
                  for (final kind in DeviceKind.values)
                    _KindTile(
                      kind: kind,
                      isSelected: kind == _kind,
                      onTap: () => setState(() => _kind = kind),
                    ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            TextFormField(
              controller: _name,
              maxLength: 30,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Name',
                hintText: 'Hallway ${_kind.label.toLowerCase()}',
              ),
              validator: Validators.required,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: rooms.any((r) => r.id == _roomId) ? _roomId : null,
              decoration: const InputDecoration(labelText: 'Room'),
              items: [
                for (final room in rooms)
                  DropdownMenuItem(value: room.id, child: Text(room.name)),
              ],
              validator: (v) => v == null ? 'Choose a room' : null,
              onChanged: (v) => _roomId = v,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show in favourites'),
              subtitle: const Text('One tap away on the home tab'),
              value: _isFavourite,
              onChanged: (v) => setState(() => _isFavourite = v),
            ),
          ],
        ),
      ),
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({
    required this.kind,
    required this.isSelected,
    required this.onTap,
  });

  final DeviceKind kind;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected
        ? context.colors.onPrimary
        : context.colors.onSurface;
    return AppCard(
      color: isSelected ? context.colors.primary : null,
      padding: const EdgeInsets.all(8),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(deviceIcon(kind), color: foreground, size: 26),
          const SizedBox(height: 8),
          Text(
            kind.label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
