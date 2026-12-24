import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import 'looks.dart';

class RoutineStep extends StatelessWidget {
  const RoutineStep({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            children: [
              IconBadge(icon, size: 36),
              const SizedBox(width: 12),
              Text(title, style: context.text.titleMedium),
            ],
          ),
          ...children,
        ],
      ),
    ),
  );
}

class DevicePicker extends StatelessWidget {
  const DevicePicker({
    super.key,
    required this.label,
    required this.devices,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final Iterable<Device> devices;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: ValueKey(label),
    initialValue: devices.any((d) => d.id == value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final device in devices)
        DropdownMenuItem(value: device.id, child: Text(device.name)),
    ],
    onChanged: onChanged,
  );
}

class OnOff extends StatelessWidget {
  const OnOff({
    super.key,
    required this.value,
    required this.on,
    required this.off,
    required this.onChanged,
  });

  final bool value;
  final String on;
  final String off;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<bool>(
    showSelectedIcon: false,
    segments: [
      ButtonSegment(value: true, label: Text(on, textAlign: TextAlign.center)),
      ButtonSegment(
        value: false,
        label: Text(off, textAlign: TextAlign.center),
      ),
    ],
    selected: {value},
    onSelectionChanged: (v) => onChanged(v.first),
  );
}
