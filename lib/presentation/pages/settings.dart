import 'package:homehub/core/core.dart';

import '../../domain/climate.dart';
import '../../domain/energy.dart';
import '../cubits/home_settings_cubit.dart';

class HomeSettingsPage extends StatelessWidget {
  const HomeSettingsPage({super.key});

  Future<void> _editNumber(
    BuildContext context, {
    required String title,
    required String suffix,
    required int value,
    required int min,
    required int max,
    required HomeSettings Function(HomeSettings settings, int value) apply,
  }) async {
    final cubit = context.read<HomeSettingsCubit>();
    final next = await context.sheet<int>(
      (_) => _NumberForm(
        title: title,
        suffix: suffix,
        value: value,
        min: min,
        max: max,
      ),
    );
    if (next != null) cubit.save(apply(cubit.state, next));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<HomeSettingsCubit>();
    final settings = cubit.state;
    final tariff = settings.tariff;
    return SettingsPage(
      appName: 'HomeHub',
      sections: [
        SettingsSection(
          title: 'Energy',
          children: [
            ListTile(
              title: const Text('Monthly budget'),
              trailing: _Value(settings.money(settings.budgetCents)),
              onTap: () => _editNumber(
                context,
                title: 'Monthly budget',
                suffix: settings.currency,
                value: settings.budgetCents ~/ 100,
                min: 1,
                max: 5000,
                apply: (s, v) => s.copyWith(budgetCents: v * 100),
              ),
            ),
            ListTile(
              title: const Text('Peak price'),
              trailing: _Value('${settings.money(tariff.peak)} per kWh'),
              onTap: () => _editNumber(
                context,
                title: 'Peak price, cents per kWh',
                suffix: 'cents',
                value: tariff.peak,
                min: 1,
                max: 200,
                apply: (s, v) => s.copyWith(
                  tariff: Tariff(peak: v, offPeak: s.tariff.offPeak),
                ),
              ),
            ),
            ListTile(
              title: const Text('Off-peak price'),
              trailing: _Value('${settings.money(tariff.offPeak)} per kWh'),
              onTap: () => _editNumber(
                context,
                title: 'Off-peak price, cents per kWh',
                suffix: 'cents',
                value: tariff.offPeak,
                min: 1,
                max: 200,
                apply: (s, v) => s.copyWith(
                  tariff: Tariff(peak: s.tariff.peak, offPeak: v),
                ),
              ),
            ),
            ListTile(
              title: const Text('Warn above'),
              trailing: _Value('${settings.loadLimit} W'),
              onTap: () => _editNumber(
                context,
                title: 'High power warning',
                suffix: 'W',
                value: settings.loadLimit,
                min: 100,
                max: 20000,
                apply: (s, v) => s.copyWith(loadLimit: v),
              ),
            ),
            _Choice<String>(
              title: 'Currency',
              values: const [r'$', '€', '£'],
              selected: settings.currency,
              labelOf: (c) => c,
              onSelected: (c) => cubit.save(settings.copyWith(currency: c)),
            ),
          ],
        ),
        SettingsSection(
          title: 'Home',
          children: [
            _Choice<TemperatureUnit>(
              title: 'Temperature',
              values: TemperatureUnit.values,
              selected: settings.unit,
              labelOf: (u) => u.symbol,
              onSelected: (u) => cubit.save(settings.copyWith(unit: u)),
            ),
            SwitchListTile(
              title: const Text('Lock doors when arming'),
              subtitle: const Text('Applies to Away and Night'),
              value: settings.lockWhenArming,
              onChanged: (v) =>
                  cubit.save(settings.copyWith(lockWhenArming: v)),
            ),
          ],
        ),
      ],
      privacy: const [
        'Device states and door codes stay on this phone in the demo.',
        'HomeHub does not use your location. Sunrise and sunset come from the '
            'date at a fixed latitude.',
        'Export or delete your home data at any time from Settings.',
      ],
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.bodyMedium?.copyWith(
      color: context.colors.onSurfaceVariant,
    ),
  );
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    trailing: SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (final value in values)
          ButtonSegment(value: value, label: Text(labelOf(value))),
      ],
      selected: {selected},
      onSelectionChanged: (v) => onSelected(v.first),
    ),
  );
}

class _NumberForm extends StatefulWidget {
  const _NumberForm({
    required this.title,
    required this.suffix,
    required this.value,
    required this.min,
    required this.max,
  });

  final String title;
  final String suffix;
  final int value;
  final int min;
  final int max;

  @override
  State<_NumberForm> createState() => _NumberFormState();
}

class _NumberFormState extends State<_NumberForm> {
  final _form = GlobalKey<FormState>();
  late final _value = TextEditingController(text: '${widget.value}');

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    context.pop(num.parse(_value.text.trim().replaceAll(',', '')).round());
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(widget.title, style: context.text.titleLarge),
        TextFormField(
          controller: _value,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(suffixText: widget.suffix),
          validator: Validators.number(min: widget.min, max: widget.max),
          onFieldSubmitted: (_) => _save(),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    ),
  );
}
