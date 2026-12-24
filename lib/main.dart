import 'package:homehub/core/core.dart';

import 'app.dart';
import 'data/mock_seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.create(
    namespace: 'homehub',
    seed: mockSeed,
  );
  runApp(HomehubApp(services: services));
}
