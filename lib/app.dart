import 'package:homehub/core/core.dart';

import 'data/mappers.dart';
import 'domain/automation.dart';
import 'domain/climate.dart';
import 'domain/energy.dart';
import 'domain/home.dart';
import 'domain/safety.dart';
import 'domain/scene.dart';
import 'presentation/cubits/home_settings_cubit.dart';
import 'presentation/pages/automate_page.dart';
import 'presentation/pages/climate_page.dart';
import 'presentation/pages/energy_page.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/pages/safety_page.dart';
import 'presentation/widgets/intro_art.dart';
import 'presentation/widgets/schedule_host.dart';

class HomehubApp extends StatelessWidget {
  const HomehubApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => BrandedApp(
    services: services,
    title: 'HomeHub',
    brand: const Brand(
      color: Color(0xFF0B7FBF),
      accent: Color(0xFFF59E0B),
      font: BrandFont.manrope,
      radius: 24,
    ),
    providers: [
      BlocProvider<HomeSettingsCubit>(
        create: (_) => HomeSettingsCubit(services),
      ),
      BlocProvider<CollectionCubit<Room>>(
        lazy: false,
        create: (_) => CollectionCubit<Room>(roomRepository(services.api)),
      ),
      BlocProvider<CollectionCubit<Device>>(
        lazy: false,
        create: (_) => CollectionCubit<Device>(deviceRepository(services.api)),
      ),
      BlocProvider<CollectionCubit<HomeScene>>(
        lazy: false,
        create: (_) =>
            CollectionCubit<HomeScene>(sceneRepository(services.api)),
      ),
      BlocProvider<CollectionCubit<Automation>>(
        lazy: false,
        create: (_) =>
            CollectionCubit<Automation>(automationRepository(services.api)),
      ),
      BlocProvider<CollectionCubit<HeatingBlock>>(
        lazy: false,
        create: (_) =>
            CollectionCubit<HeatingBlock>(heatingRepository(services.api)),
      ),
      BlocProvider<CollectionCubit<EnergyDay>>(
        lazy: false,
        create: (_) =>
            CollectionCubit<EnergyDay>(energyRepository(services.api)),
      ),
      BlocProvider<CollectionCubit<Member>>(
        lazy: false,
        create: (_) => CollectionCubit<Member>(memberRepository(services.api)),
      ),
      BlocProvider<CollectionCubit<ActivityEvent>>(
        lazy: false,
        create: (_) =>
            CollectionCubit<ActivityEvent>(eventRepository(services.api)),
      ),
    ],
    intro: const [
      IntroSlide(
        icon: Icons.home_rounded,
        title: 'Your whole home in one place',
        body:
            'Lights, locks, blinds and heating, grouped by room and one tap '
            'away.',
        artwork: HouseArtwork(),
      ),
      IntroSlide(
        icon: Icons.auto_awesome_rounded,
        title: 'It runs itself',
        body:
            'Wake up to open blinds and warm coffee. Leave, and everything '
            'locks and switches off.',
      ),
      IntroSlide(
        icon: Icons.bolt_rounded,
        title: 'Know before the bill comes',
        body:
            'Follow energy by room and get a warning when the month heads '
            'over budget.',
      ),
    ],
    requiresAccount: true,
    authArtwork: const HouseArtwork(),
    home: const ScheduleHost(
      child: AppShell(
        tabs: [
          ShellTab(
            label: 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            page: HomePage(),
          ),
          ShellTab(
            label: 'Climate',
            icon: Icons.thermostat_rounded,
            page: ClimatePage(),
          ),
          ShellTab(
            label: 'Automate',
            icon: Icons.auto_awesome_outlined,
            selectedIcon: Icons.auto_awesome,
            page: AutomatePage(),
          ),
          ShellTab(
            label: 'Energy',
            icon: Icons.bolt_outlined,
            selectedIcon: Icons.bolt_rounded,
            page: EnergyPage(),
          ),
          ShellTab(
            label: 'Safety',
            icon: Icons.shield_outlined,
            selectedIcon: Icons.shield_rounded,
            page: SafetyPage(),
          ),
        ],
      ),
    ),
  );
}
