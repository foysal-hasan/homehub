import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../widgets/looks.dart';
import 'room_page.dart';

/// Room management: add, edit and remove.
class RoomsPage extends StatelessWidget {
  const RoomsPage({super.key});

  Future<void> _remove(BuildContext context, Room room, int devices) async {
    if (devices > 0) {
      context.toast('Move or remove its $devices devices first');
      return;
    }
    final cubit = context.read<CollectionCubit<Room>>()..remove(room.id);
    context.showUndo('${room.name} removed', () => cubit.add(room));
  }

  @override
  Widget build(BuildContext context) {
    final devices = context.watch<CollectionCubit<Device>>().items;
    return Scaffold(
      appBar: AppBar(title: const Text('Rooms')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.sheet<void>((_) => const RoomForm()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add room'),
      ),
      body: CollectionView<Room>(
        empty: const EmptyState(
          icon: Icons.meeting_room_outlined,
          title: 'No rooms yet',
          message: 'Rooms group devices and energy use.',
        ),
        builder: (context, rooms) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: rooms.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final room = rooms[i];
            final look = roomLook(room.kind);
            final count = devices.where((d) => d.roomId == room.id).length;
            return AppCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
              onTap: () => context.push<void>(RoomPage(id: room.id)),
              child: Row(
                children: [
                  IconBadge(look.icon, color: look.color),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(room.name, style: context.text.titleMedium),
                        Text(
                          '${room.floor}, $count '
                          '${count == 1 ? 'device' : 'devices'}',
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit ${room.name}',
                    onPressed: () =>
                        context.sheet<void>((_) => RoomForm(room: room)),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Remove ${room.name}',
                    onPressed: () => _remove(context, room, count),
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class RoomForm extends StatefulWidget {
  const RoomForm({super.key, this.room});

  final Room? room;

  @override
  State<RoomForm> createState() => _RoomFormState();
}

class _RoomFormState extends State<RoomForm> {
  static const _floors = ['Ground floor', 'First floor', 'Attic', 'Outside'];

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.room?.name);
  late RoomKind _kind = widget.room?.kind ?? RoomKind.living;
  late String _floor = widget.room?.floor ?? _floors.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<CollectionCubit<Room>>();
    final room = Room(
      id: widget.room?.id ?? newId(),
      name: _name.text.trim(),
      kind: _kind,
      floor: _floor,
    );
    widget.room == null ? cubit.add(room) : cubit.update(room);
    context.pop<void>();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(
          widget.room == null ? 'New room' : 'Edit room',
          style: context.text.titleLarge,
        ),
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Name'),
          validator: (v) => roomNameError(
            v ?? '',
            context.read<CollectionCubit<Room>>().items,
            ignoreId: widget.room?.id,
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final kind in RoomKind.values)
              IconButton(
                tooltip: kind.name,
                isSelected: kind == _kind,
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(52),
                  backgroundColor: kind == _kind
                      ? roomLook(kind).color
                      : roomLook(kind).color.withValues(alpha: 0.12),
                  foregroundColor: kind == _kind
                      ? Colors.white
                      : roomLook(kind).color,
                ),
                onPressed: () => setState(() => _kind = kind),
                icon: Icon(roomLook(kind).icon),
              ),
          ],
        ),
        ChoiceChips<String>(
          values: _floors,
          selected: _floor,
          onSelected: (floor) => setState(() => _floor = floor),
        ),
        FilledButton(onPressed: _save, child: const Text('Save room')),
      ],
    ),
  );
}
