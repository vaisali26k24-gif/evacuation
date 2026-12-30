import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class UserAccount {
  const UserAccount({
    required this.name,
    required this.email,
    required this.password,
    this.role = 'Safety Manager',
    this.avatarId = 0,
  });

  final String name;
  final String email;
  final String password;
  final String role;
  final int avatarId;

  UserAccount copyWith({
    String? name,
    String? email,
    String? password,
    String? role,
    int? avatarId,
  }) {
    return UserAccount(
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      role: role ?? this.role,
      avatarId: avatarId ?? this.avatarId,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'password': password,
        'role': role,
        'avatarId': avatarId,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) => UserAccount(
        name: (json['name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        password: (json['password'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'Safety Manager',
        avatarId: (json['avatarId'] as int?) ?? 0,
      );
}

class UserPreferences {
  const UserPreferences({
    this.drillReminders = true,
    this.highContrastMap = false,
    this.autoVerifyExits = true,
    this.darkMode = false,
    this.languageCode = 'en',
  });

  final bool drillReminders;
  final bool highContrastMap;
  final bool autoVerifyExits;
  final bool darkMode;
  final String languageCode;

  UserPreferences copyWith({
    bool? drillReminders,
    bool? highContrastMap,
    bool? autoVerifyExits,
    bool? darkMode,
    String? languageCode,
  }) {
    return UserPreferences(
      drillReminders: drillReminders ?? this.drillReminders,
      highContrastMap: highContrastMap ?? this.highContrastMap,
      autoVerifyExits: autoVerifyExits ?? this.autoVerifyExits,
      darkMode: darkMode ?? this.darkMode,
      languageCode: languageCode ?? this.languageCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'drillReminders': drillReminders,
        'highContrastMap': highContrastMap,
        'autoVerifyExits': autoVerifyExits,
        'darkMode': darkMode,
        'languageCode': languageCode,
      };

      factory UserPreferences.fromJson(Map<String, dynamic> json) {
        final storedLanguage = json['languageCode'] as String?;
        return UserPreferences(
          drillReminders: (json['drillReminders'] as bool?) ?? true,
          highContrastMap: (json['highContrastMap'] as bool?) ?? false,
          autoVerifyExits: (json['autoVerifyExits'] as bool?) ?? true,
          darkMode: (json['darkMode'] as bool?) ?? false,
          languageCode: storedLanguage == 'ta' ? 'ta' : 'en',
        );
      }
}

class AuthResult {
  const AuthResult._({required this.success, this.error, this.user});

  final bool success;
  final String? error;
  final UserAccount? user;

  factory AuthResult.ok(UserAccount user) => AuthResult._(success: true, user: user);
  factory AuthResult.fail(String error) => AuthResult._(success: false, error: error);
}

class AuthService {
  static const _accountsKey = 'evacuation_flow_accounts';
  static const _sessionKey = 'evacuation_flow_session_email';
  static const _onboardingKey = 'evacuation_flow_onboarding_done';
  static const _prefsKey = 'evacuation_flow_user_prefs';

  Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> setOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }

  Future<UserAccount?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_sessionKey);
    if (email == null || email.isEmpty) return null;
    final accounts = _readAccounts(prefs);
    for (final account in accounts) {
      if (account.email.toLowerCase() == email.toLowerCase()) {
        return account;
      }
    }
    return null;
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) return AuthResult.fail('Please enter your full name.');
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return AuthResult.fail('Please enter a valid email address.');
    }
    if (password.length < 6) {
      return AuthResult.fail('Password must be at least 6 characters.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = _readAccounts(prefs);
    if (accounts.any((a) => a.email.toLowerCase() == cleanEmail)) {
      return AuthResult.fail('An account with this email already exists.');
    }

    final newUser = UserAccount(
      name: cleanName,
      email: cleanEmail,
      password: password,
    );
    accounts.add(newUser);
    await _saveAccounts(prefs, accounts);
    await prefs.setString(_sessionKey, cleanEmail);
    return AuthResult.ok(newUser);
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return AuthResult.fail('Email and password are required.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = _readAccounts(prefs);
    for (final account in accounts) {
      if (account.email.toLowerCase() == cleanEmail && account.password == password) {
        await prefs.setString(_sessionKey, cleanEmail);
        return AuthResult.ok(account);
      }
    }
    return AuthResult.fail('Invalid email or password.');
  }

  Future<AuthResult> updateProfile({
    required String previousEmail,
    required UserAccount updated,
  }) async {
    final cleanName = updated.name.trim();
    final cleanEmail = updated.email.trim().toLowerCase();
    if (cleanName.isEmpty) return AuthResult.fail('Name cannot be empty.');
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return AuthResult.fail('Enter a valid email address.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = _readAccounts(prefs);
    final normalizedPrev = previousEmail.trim().toLowerCase();

    final duplicate = accounts.any(
      (a) => a.email.toLowerCase() == cleanEmail && a.email.toLowerCase() != normalizedPrev,
    );
    if (duplicate) {
      return AuthResult.fail('Another account already uses this email.');
    }

    final savedUser = updated.copyWith(
      name: cleanName,
      email: cleanEmail,
      role: updated.role.trim().isEmpty ? 'Safety Manager' : updated.role.trim(),
    );

    final index = accounts.indexWhere((a) => a.email.toLowerCase() == normalizedPrev);
    if (index >= 0) {
      accounts[index] = savedUser;
    } else {
      accounts.add(savedUser);
    }

    await _saveAccounts(prefs, accounts);
    await prefs.setString(_sessionKey, cleanEmail);
    return AuthResult.ok(savedUser);
  }

  Future<void> deleteAccount(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = _readAccounts(prefs)
      ..removeWhere((a) => a.email.toLowerCase() == email.trim().toLowerCase());
    await _saveAccounts(prefs, accounts);
    await prefs.remove(_sessionKey);
  }

  Future<UserPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const UserPreferences();
    return UserPreferences.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> savePreferences(UserPreferences preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(preferences.toJson()));
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  List<UserAccount> _readAccounts(SharedPreferences prefs) {
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(UserAccount.fromJson)
        .toList();
  }

  Future<void> _saveAccounts(SharedPreferences prefs, List<UserAccount> accounts) async {
    await prefs.setString(
      _accountsKey,
      jsonEncode(accounts.map((a) => a.toJson()).toList()),
    );
  }
}
