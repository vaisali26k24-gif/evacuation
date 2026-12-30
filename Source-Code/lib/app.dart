import 'package:material_ui/material_ui.dart';

import 'models/building_profile.dart';
import 'screens/auth_screen.dart';
import 'screens/buildings_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/workspace_placeholder_screen.dart';
import 'services/auth_service.dart';
import 'services/building_service.dart';
import 'theme/app_theme.dart';

enum AppStage { splash, onboarding, auth, home }

class EvacuationFlowApp extends StatefulWidget {
  const EvacuationFlowApp({
    super.key,
    this.authService,
    this.buildingService,
    this.splashDuration = const Duration(milliseconds: 2200),
    this.initialStage = AppStage.splash,
  });

  final AuthService? authService;
  final BuildingService? buildingService;
  final Duration splashDuration;
  final AppStage initialStage;

  @override
  State<EvacuationFlowApp> createState() => _EvacuationFlowAppState();
}

class _EvacuationFlowAppState extends State<EvacuationFlowApp> {
  late final AuthService _authService;
  late final BuildingService _buildingService;
  late AppStage _stage;
  UserAccount? _currentUser;
  List<BuildingProfile> _buildings = [];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _buildingService = widget.buildingService ?? BuildingService();
    _stage = widget.initialStage;
    _loadBuildings();
  }

  Future<void> _loadBuildings() async {
    final loaded = await _buildingService.loadBuildings();
    if (!mounted) return;
    setState(() => _buildings = loaded);
  }

  Future<void> _addBuilding(BuildingProfile building) async {
    final updated = [building, ..._buildings];
    setState(() => _buildings = updated);
    await _buildingService.saveBuildings(updated);
  }

  Future<void> _updateBuilding(BuildingProfile building) async {
    final updated = _buildings
        .map((item) => item.id == building.id ? building : item)
        .toList();
    setState(() => _buildings = updated);
    await _buildingService.saveBuildings(updated);
  }

  Future<void> _deleteBuilding(String id) async {
    final updated = _buildings.where((item) => item.id != id).toList();
    setState(() => _buildings = updated);
    await _buildingService.saveBuildings(updated);
  }

  Future<void> _handleSplashFinished() async {
    final onboardingDone = await _authService.isOnboardingComplete();
    final user = await _authService.getCurrentUser();
    if (!mounted) return;
    setState(() {
      _currentUser = user;
      if (user != null) {
        _stage = AppStage.home;
      } else if (onboardingDone) {
        _stage = AppStage.auth;
      } else {
        _stage = AppStage.onboarding;
      }
    });
  }

  Future<void> _handleOnboardingComplete() async {
    await _authService.setOnboardingComplete();
    if (!mounted) return;
    setState(() => _stage = AppStage.auth);
  }

  void _handleAuthenticated(UserAccount user) {
    setState(() {
      _currentUser = user;
      _selectedIndex = 0;
      _stage = AppStage.home;
    });
  }

  Future<void> _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;
    setState(() {
      _currentUser = null;
      _stage = AppStage.auth;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EvacuationFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      home: switch (_stage) {
        AppStage.splash => SplashScreen(
            duration: widget.splashDuration,
            onFinished: _handleSplashFinished,
          ),
        AppStage.onboarding => OnboardingScreen(
            onComplete: _handleOnboardingComplete,
          ),
        AppStage.auth => AuthScreen(
            authService: _authService,
            onAuthenticated: _handleAuthenticated,
          ),
        AppStage.home => _HomeShell(
            user: _currentUser,
            buildings: _buildings,
            onAddBuilding: _addBuilding,
            onUpdateBuilding: _updateBuilding,
            onDeleteBuilding: _deleteBuilding,
            selectedIndex: _selectedIndex,
            onSelectIndex: (index) => setState(() => _selectedIndex = index),
            onLogout: _handleLogout,
          ),
      },
    );
  }
}

class _HomeShell extends StatelessWidget {
  const _HomeShell({
    required this.user,
    required this.buildings,
    required this.onAddBuilding,
    required this.onUpdateBuilding,
    required this.onDeleteBuilding,
    required this.selectedIndex,
    required this.onSelectIndex,
    required this.onLogout,
  });

  final UserAccount? user;
  final List<BuildingProfile> buildings;
  final ValueChanged<BuildingProfile> onAddBuilding;
  final ValueChanged<BuildingProfile> onUpdateBuilding;
  final ValueChanged<String> onDeleteBuilding;
  final int selectedIndex;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      DashboardScreen(
        user: user,
        buildings: buildings,
        onAddBuilding: onAddBuilding,
        onUpdateBuilding: onUpdateBuilding,
        onNavigateTab: onSelectIndex,
        onLogout: onLogout,
      ),
      BuildingsScreen(
        buildings: buildings,
        onAddBuilding: onAddBuilding,
        onUpdateBuilding: onUpdateBuilding,
        onDeleteBuilding: onDeleteBuilding,
      ),
      const WorkspacePlaceholderScreen(
        title: 'Evacuation Routes',
        subtitle: 'Create and visualize clear emergency exit pathways.',
        icon: Icons.alt_route_rounded,
        highlights: [
          'Map shortest-path evacuation routes per floor',
          'Highlight hazard zones and blocked-corridor alternates',
          'Preview building-wise evacuation maps',
        ],
      ),
      const WorkspacePlaceholderScreen(
        title: 'Evacuation Plans',
        subtitle: 'Generate, review, and export building safety plans.',
        icon: Icons.description_outlined,
        highlights: [
          'Compile floor-by-floor emergency evacuation sheets',
          'Download and share printable safety plans',
          'Track inspection readiness across all buildings',
        ],
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: selectedIndex, children: destinations),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelectIndex,
        backgroundColor: AppColors.pureWhite,
        indicatorColor: AppColors.softBlue,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: AppColors.modernBlue),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_outlined),
            selectedIcon: Icon(Icons.apartment, color: AppColors.modernBlue),
            label: 'Buildings',
          ),
          NavigationDestination(
            icon: Icon(Icons.alt_route_outlined),
            selectedIcon: Icon(Icons.alt_route, color: AppColors.modernBlue),
            label: 'Routes',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description, color: AppColors.modernBlue),
            label: 'Plans',
          ),
        ],
      ),
    );
  }
}
