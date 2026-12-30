import 'dart:convert';

import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;
import 'package:material_ui/material_ui.dart';

import 'l10n/app_translations.dart';
import 'models/building_profile.dart';
import 'screens/auth_screen.dart';
import 'screens/buildings_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/evacuation_routes_screen.dart';
import 'screens/evacuation_plans_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/building_service.dart';
import 'services/evacuation_history_service.dart';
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
  late final EvacuationHistoryService _historyService;
  late AppStage _stage;
  UserAccount? _currentUser;
  UserPreferences _preferences = const UserPreferences();
  List<BuildingProfile> _buildings = [];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _buildingService = widget.buildingService ?? BuildingService();
    _historyService = EvacuationHistoryService();
    _stage = widget.initialStage;
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final loadedBuildings = await _buildingService.loadBuildings();
    final loadedPrefs = await _authService.loadPreferences();
    if (!mounted) return;
    setState(() {
      _buildings = loadedBuildings;
      _preferences = loadedPrefs;
    });
  }

  Future<void> _addBuilding(BuildingProfile building) async {
    final updated = [building, ..._buildings];
    setState(() => _buildings = updated);
    await _buildingService.saveBuildings(updated);
  }

  Future<void> _updateBuilding(BuildingProfile building) async {
    final previous = _buildings.where((item) => item.id == building.id).firstOrNull;
    final shouldRecordHistory = previous != null &&
        _planningDataSignature(previous) != _planningDataSignature(building);
    final updated = _buildings
        .map((item) => item.id == building.id ? building : item)
        .toList();
    setState(() => _buildings = updated);
    await _buildingService.saveBuildings(updated);
    if (shouldRecordHistory) {
      await _historyService.recordBuilding(building);
    }
  }

  String _planningDataSignature(BuildingProfile building) => jsonEncode({
        'floors': building.resolvedFloors.map((floor) => floor.toJson()).toList(),
        'routes': building.evacuationRoutes.map((route) => route.toJson()).toList(),
        'emergencyPlans': building.emergencyPlans
            .map((plan) => plan.toJson())
            .toList(),
      });

  Future<void> _deleteBuilding(String id) async {
    final updated = _buildings.where((item) => item.id != id).toList();
    setState(() => _buildings = updated);
    await _buildingService.saveBuildings(updated);
  }

  Future<void> _clearBuildings() async {
    setState(() => _buildings = []);
    await _buildingService.clearAllBuildings();
  }

  Future<AuthResult> _updateProfile(UserAccount updated) async {
    final previousEmail = _currentUser?.email ?? updated.email;
    final result = await _authService.updateProfile(
      previousEmail: previousEmail,
      updated: updated,
    );
    if (result.success && result.user != null && mounted) {
      setState(() => _currentUser = result.user);
    }
    return result;
  }

  Future<void> _updatePreferences(UserPreferences preferences) async {
    setState(() => _preferences = preferences);
    await _authService.savePreferences(preferences);
  }

  Future<void> _deleteAccount() async {
    final email = _currentUser?.email;
    if (email != null && email.isNotEmpty) {
      await _authService.deleteAccount(email);
    } else {
      await _authService.logout();
    }
    if (!mounted) return;
    setState(() {
      _currentUser = null;
      _stage = AppStage.auth;
    });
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
      themeMode: _preferences.darkMode ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(_preferences.languageCode),
      supportedLocales: const [Locale('en'), Locale('ta')],
      localizationsDelegates:
          flutter_localizations.GlobalMaterialLocalizations.delegates,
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
            user: _currentUser ??
                const UserAccount(
                  name: 'Safety Lead',
                  email: 'lead@evacuationflow.app',
                  password: '',
                ),
            preferences: _preferences,
            buildings: _buildings,
            onAddBuilding: _addBuilding,
            onUpdateBuilding: _updateBuilding,
            onDeleteBuilding: _deleteBuilding,
            onClearBuildings: _clearBuildings,
            onUpdateProfile: _updateProfile,
            onUpdatePreferences: _updatePreferences,
            onDeleteAccount: _deleteAccount,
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
    required this.preferences,
    required this.buildings,
    required this.onAddBuilding,
    required this.onUpdateBuilding,
    required this.onDeleteBuilding,
    required this.onClearBuildings,
    required this.onUpdateProfile,
    required this.onUpdatePreferences,
    required this.onDeleteAccount,
    required this.selectedIndex,
    required this.onSelectIndex,
    required this.onLogout,
  });

  final UserAccount user;
  final UserPreferences preferences;
  final List<BuildingProfile> buildings;
  final ValueChanged<BuildingProfile> onAddBuilding;
  final ValueChanged<BuildingProfile> onUpdateBuilding;
  final ValueChanged<String> onDeleteBuilding;
  final Future<void> Function() onClearBuildings;
  final Future<AuthResult> Function(UserAccount updated) onUpdateProfile;
  final ValueChanged<UserPreferences> onUpdatePreferences;
  final Future<void> Function() onDeleteAccount;
  final int selectedIndex;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback onLogout;

  void _openProfile(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          user: user,
          preferences: preferences,
          buildings: buildings,
          onUpdateProfile: onUpdateProfile,
          onUpdatePreferences: onUpdatePreferences,
          onManageBuildings: () => onSelectIndex(1),
          onClearBuildings: onClearBuildings,
          onLogout: onLogout,
          onDeleteAccount: onDeleteAccount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      DashboardScreen(
        user: user,
        buildings: buildings,
        onAddBuilding: onAddBuilding,
        onUpdateBuilding: onUpdateBuilding,
        onDeleteBuilding: onDeleteBuilding,
        onNavigateTab: onSelectIndex,
        onOpenProfile: () => _openProfile(context),
      ),
      BuildingsScreen(
        buildings: buildings,
        onAddBuilding: onAddBuilding,
        onUpdateBuilding: onUpdateBuilding,
        onDeleteBuilding: onDeleteBuilding,
      ),
      EvacuationRoutesScreen(
        buildings: buildings,
        onUpdateBuilding: onUpdateBuilding,
      ),
      EvacuationPlansScreen(
        buildings: buildings,
        onUpdateBuilding: onUpdateBuilding,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: selectedIndex, children: destinations),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelectIndex,
        backgroundColor: Theme.of(context).colorScheme.surface,
        indicatorColor: Theme.of(context).colorScheme.primaryContainer,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(
              Icons.dashboard,
              color: Theme.of(context).colorScheme.primary,
            ),
            label: context.tr('Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.apartment_outlined),
            selectedIcon: Icon(
              Icons.apartment,
              color: Theme.of(context).colorScheme.primary,
            ),
            label: context.tr('Buildings'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.alt_route_outlined),
            selectedIcon: Icon(
              Icons.alt_route,
              color: Theme.of(context).colorScheme.primary,
            ),
            label: context.tr('Routes'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.description_outlined),
            selectedIcon: Icon(
              Icons.description,
              color: Theme.of(context).colorScheme.primary,
            ),
            label: context.tr('Plans'),
          ),
        ],
      ),
    );
  }
}
