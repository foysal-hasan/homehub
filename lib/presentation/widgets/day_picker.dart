import 'package:homehub/core/core.dart';

/// Seven round weekday toggles, Monday first.
class DayPicker extends StatelessWidget {
  const DayPicker({super.key, required this.selected, required this.onChanged});

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) => Row(
    spacing: 4,
    children: [
      for (var day = 1; day <= 7; day++)
        Expanded(
          child: IconButton(
            tooltip: _names[day - 1],
            isSelected: selected.contains(day),
            style: IconButton.styleFrom(
              minimumSize: const Size(0, 44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.zero,
              backgroundColor: selected.contains(day)
                  ? context.colors.primary
                  : context.colors.outlineVariant,
            ),
            onPressed: () => onChanged(
              selected.contains(day)
                  ? ({...selected}..remove(day))
                  : {...selected, day},
            ),
            icon: Text(
              _letters[day - 1],
              style: context.text.labelLarge?.copyWith(
                color: selected.contains(day)
                    ? context.colors.onPrimary
                    : context.colors.onSurface,
              ),
            ),
          ),
        ),
    ],
  );
}

/// Asks for a time of day; returns minutes after midnight.
Future<int?> pickMinute(BuildContext context, int initial) async {
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: initial ~/ 60 % 24, minute: initial % 60),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  return time == null ? null : time.hour * 60 + time.minute;
}
