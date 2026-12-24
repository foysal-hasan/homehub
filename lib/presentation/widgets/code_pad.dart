import 'package:homehub/core/core.dart';

/// Four-digit keypad. Pops the entered code.
class CodePad extends StatefulWidget {
  const CodePad({super.key, required this.title});

  final String title;

  @override
  State<CodePad> createState() => _CodePadState();
}

class _CodePadState extends State<CodePad> {
  String _code = '';

  void _press(String key) {
    setState(() => _code = '$_code$key');
    if (_code.length == 4) context.pop(_code);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(widget.title, style: context.text.titleLarge),
      Text('Enter a door code', style: context.text.bodyMedium),
      const SizedBox(height: 20),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 14,
        children: [
          for (var i = 0; i < 4; i++)
            CircleAvatar(
              radius: 8,
              backgroundColor: i < _code.length
                  ? context.colors.primary
                  : context.colors.outlineVariant,
            ),
        ],
      ),
      const SizedBox(height: 20),
      for (final row in const ['123', '456', '789', ' 0<'])
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final key in row.split(''))
              SizedBox(
                width: 88,
                height: 60,
                child: switch (key) {
                  ' ' => null,
                  '<' => IconButton(
                    tooltip: 'Delete digit',
                    onPressed: _code.isEmpty
                        ? null
                        : () => setState(
                            () => _code = _code.substring(0, _code.length - 1),
                          ),
                    icon: const Icon(Icons.backspace_outlined),
                  ),
                  _ => TextButton(
                    onPressed: () => _press(key),
                    child: Text(key, style: context.text.headlineSmall),
                  ),
                },
              ),
          ],
        ),
    ],
  );
}
