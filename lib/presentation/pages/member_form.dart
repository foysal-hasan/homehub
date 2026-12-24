import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:homehub/core/core.dart';

import '../../domain/safety.dart';
import '../widgets/looks.dart';

/// Adds a person or edits their role, door code and guest pass.
class MemberFormPage extends StatefulWidget {
  const MemberFormPage({super.key, this.member});

  final Member? member;

  @override
  State<MemberFormPage> createState() => _MemberFormPageState();
}

class _MemberFormPageState extends State<MemberFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.member?.name);
  late final _code = TextEditingController(text: widget.member?.code);
  late MemberRole _role = widget.member?.role ?? MemberRole.guest;
  late DateTime _until =
      widget.member?.accessUntil ?? DateTime.now().add(const Duration(days: 3));

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _suggestCode() {
    final members = context.read<CollectionCubit<Member>>().items;
    final random = math.Random.secure();
    String code;
    do {
      code = random.nextInt(10000).toString().padLeft(4, '0');
    } while (codeError(code, members) != null);
    setState(() => _code.text = code);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _until.isBefore(now) ? now : _until,
      firstDate: now,
      lastDate: DateTime(now.year + 1, now.month, now.day),
    );
    if (date == null || !mounted) return;
    // A pass is valid through the whole chosen day.
    setState(() => _until = DateTime(date.year, date.month, date.day, 23, 59));
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<CollectionCubit<Member>>();
    final existing = widget.member;
    if (existing != null &&
        _role != MemberRole.owner &&
        !canRemoveMember(existing, cubit.items)) {
      context.toast('A home needs at least one owner');
      return;
    }
    final member = Member(
      id: existing?.id ?? newId(),
      name: _name.text.trim(),
      role: _role,
      code: _code.text,
      accessUntil: _role == MemberRole.guest ? _until : null,
    );
    existing == null ? cubit.add(member) : cubit.update(member);
    context
      ..pop<void>()
      ..toast('${member.name} saved');
  }

  void _remove(Member member) {
    final cubit = context.read<CollectionCubit<Member>>();
    if (!canRemoveMember(member, cubit.items)) {
      context.toast('A home needs at least one owner');
      return;
    }
    cubit.remove(member.id);
    context
      ..showUndo('${member.name} removed', () => cubit.add(member))
      ..pop<void>();
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    return Scaffold(
      appBar: AppBar(
        title: Text(member == null ? 'Add person' : member.name),
        actions: [
          if (member != null)
            IconButton(
              tooltip: 'Remove person',
              onPressed: () => _remove(member),
              icon: const Icon(Icons.person_remove_outlined),
            ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(onPressed: _save, child: const Text('Save')),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: Validators.required,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 4,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Door code',
                suffixIcon: IconButton(
                  tooltip: 'Suggest a code',
                  onPressed: _suggestCode,
                  icon: const Icon(Icons.casino_outlined),
                ),
              ),
              validator: (v) => codeError(
                v ?? '',
                context.read<CollectionCubit<Member>>().items,
                ignoreId: member?.id,
              ),
            ),
            const SectionHeader('Role'),
            RadioGroup<MemberRole>(
              groupValue: _role,
              onChanged: (role) => setState(() => _role = role!),
              child: Card(
                child: Column(
                  children: [
                    for (final role in MemberRole.values)
                      RadioListTile<MemberRole>(
                        value: role,
                        title: Text(role.label),
                        subtitle: Text(role.summary),
                      ),
                  ],
                ),
              ),
            ),
            if (_role == MemberRole.guest) ...[
              const SectionHeader('Guest pass'),
              AppCard(
                onTap: _pickDate,
                child: Row(
                  children: [
                    const IconBadge(Icons.event_rounded),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Valid until ${Fmt.date(_until)}',
                        style: context.text.titleSmall,
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
