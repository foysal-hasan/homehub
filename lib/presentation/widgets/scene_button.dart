import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../../domain/scene.dart';
import '../cubits/home_controller.dart';
import 'looks.dart';

/// Runs [scene] and reports what happened, including skipped devices.
void runScene(BuildContext context, HomeScene scene) {
  final devices = context.read<CollectionCubit<Device>>().items;
  final skipped = scene.unreachable(devices).length;
  final changed = HomeController.of(context).runScene(scene);
  final result = changed == 0
      ? 'already set'
      : '$changed ${changed == 1 ? 'device' : 'devices'} changed';
  context.toast(
    '${scene.name}: $result${skipped > 0 ? ', $skipped offline' : ''}',
  );
}

class SceneButton extends StatelessWidget {
  const SceneButton(this.scene, {super.key});

  final HomeScene scene;

  @override
  Widget build(BuildContext context) {
    final look = sceneLook(scene.look);
    final isActive = scene.isActive(
      context.watch<CollectionCubit<Device>>().items,
    );
    return Material(
      color: isActive ? look.color : context.colors.surfaceContainerLow,
      shape: StadiumBorder(
        side: BorderSide(
          color: isActive ? look.color : context.colors.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => runScene(context, scene),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isActive
                    ? Colors.white.withValues(alpha: 0.22)
                    : look.color,
                child: Icon(
                  isActive ? Icons.check_rounded : look.icon,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                scene.name,
                style: context.text.labelLarge?.copyWith(
                  color: isActive ? Colors.white : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
