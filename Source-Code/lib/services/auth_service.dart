import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class UserAccount {
  const UserAccount({
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'password': password,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) => UserAccount(
        name: (json['name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        password: (json['password'] as String?) ?? '',
      );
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
    await prefs.setString(
      _accountsKey,
      jsonEncode(accounts.map((a) => a.toJson()).toList()),
    );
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
}
