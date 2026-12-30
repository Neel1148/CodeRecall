import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/tunnel_discovery.dart';

class OnboardingProfile {
  const OnboardingProfile({
    this.experienceLevel = 'beginner',
    this.interests = const ['flutter', 'mern'],
    this.dailyTargetMinutes = 15,
    this.learningGoal = '',
    this.completed = false,
    this.remindersEnabled = true,
    this.reminderTime = '19:00',
  });

  final String experienceLevel;
  final List<String> interests;
  final int dailyTargetMinutes;
  final String learningGoal;
  final bool completed;
  final bool remindersEnabled;
  final String reminderTime;

  OnboardingProfile copyWith({
    String? experienceLevel,
    List<String>? interests,
    int? dailyTargetMinutes,
    String? learningGoal,
    bool? completed,
    bool? remindersEnabled,
    String? reminderTime,
  }) {
    return OnboardingProfile(
      experienceLevel: experienceLevel ?? this.experienceLevel,
      interests: interests ?? this.interests,
      dailyTargetMinutes: dailyTargetMinutes ?? this.dailyTargetMinutes,
      learningGoal: learningGoal ?? this.learningGoal,
      completed: completed ?? this.completed,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
    );
  }

  Map<String, dynamic> toJson() => {
    'experienceLevel': experienceLevel,
    'interests': interests,
    'dailyTargetMinutes': dailyTargetMinutes,
    'learningGoal': learningGoal,
    'completed': completed,
    'remindersEnabled': remindersEnabled,
    'reminderTime': reminderTime,
  };

  factory OnboardingProfile.fromJson(Map<String, dynamic> json) {
    return OnboardingProfile(
      experienceLevel: (json['experienceLevel'] as String?) ?? 'beginner',
      interests: (json['interests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['flutter', 'mern'],
      dailyTargetMinutes: (json['dailyTargetMinutes'] as int?) ?? 15,
      learningGoal: (json['learningGoal'] as String?) ?? '',
      completed: json['completed'] == true,
      remindersEnabled: json['remindersEnabled'] != false,
      reminderTime: (json['reminderTime'] as String?) ?? '19:00',
    );
  }
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.onboarding,
  });

  final String id;
  final String email;
  final String name;
  final OnboardingProfile onboarding;

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'onboarding': onboarding.toJson(),
  };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Developer',
      onboarding: json['onboarding'] is Map<String, dynamic>
          ? OnboardingProfile.fromJson(
              json['onboarding'] as Map<String, dynamic>,
            )
          : const OnboardingProfile(),
    );
  }
}

class AuthState {
  const AuthState({
    this.baseUrl = 'http://10.0.2.2:4000',
    this.token,
    this.user,
    this.localOnboarding = const OnboardingProfile(),
  });

  final String baseUrl;
  final String? token;
  final AuthUser? user;
  final OnboardingProfile localOnboarding;

  bool get isSignedIn => token != null && token!.isNotEmpty && user != null;
  OnboardingProfile get activeOnboarding =>
      user?.onboarding ?? localOnboarding;

  AuthState copyWith({
    String? baseUrl,
    String? token,
    AuthUser? user,
    bool clearAuth = false,
    OnboardingProfile? localOnboarding,
  }) {
    return AuthState(
      baseUrl: baseUrl ?? this.baseUrl,
      token: clearAuth ? null : (token ?? this.token),
      user: clearAuth ? null : (user ?? this.user),
      localOnboarding: localOnboarding ?? this.localOnboarding,
    );
  }

  Map<String, dynamic> toJson() => {
    'baseUrl': baseUrl,
    'token': token,
    'user': user?.toJson(),
    'localOnboarding': localOnboarding.toJson(),
  };

  factory AuthState.fromJson(Map<String, dynamic> json) {
    return AuthState(
      baseUrl: (json['baseUrl'] as String?) ?? 'http://10.0.2.2:4000',
      token: json['token'] as String?,
      user: json['user'] is Map<String, dynamic>
          ? AuthUser.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      localOnboarding: json['localOnboarding'] is Map<String, dynamic>
          ? OnboardingProfile.fromJson(
              json['localOnboarding'] as Map<String, dynamic>,
            )
          : const OnboardingProfile(),
    );
  }
}

abstract class SessionStorage {
  Future<AuthState> load();
  Future<void> save(AuthState state);
}

class FileSessionStorage implements SessionStorage {
  const FileSessionStorage();

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}session.json');
  }

  @override
  Future<AuthState> load() async {
    try {
      final f = await _file();
      if (!await f.exists()) return const AuthState();
      final raw = await f.readAsString();
      return AuthState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AuthState();
    }
  }

  @override
  Future<void> save(AuthState state) async {
    final f = await _file();
    await f.writeAsString(jsonEncode(state.toJson()));
  }
}

final sessionStorageProvider = Provider<SessionStorage>((ref) {
  return const FileSessionStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) => const ApiClient());

final tunnelDiscoveryProvider = Provider<TunnelDiscovery>(
  (ref) => const TunnelDiscovery(),
);

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final loaded = await ref.read(sessionStorageProvider).load();
    unawaited(refreshTunnelUrl());
    return loaded;
  }

  /// Fetches the latest Pinggy URL in the background and updates [AuthState.baseUrl].
  Future<String?> refreshTunnelUrl() async {
    final discovered = await ref.read(tunnelDiscoveryProvider).fetchLatestUrl();
    if (discovered == null || !ref.mounted) return null;
    final current = state.value;
    if (current != null && current.baseUrl != discovered) {
      await setBaseUrl(discovered);
    }
    return discovered;
  }

  Future<void> setBaseUrl(String url) async {
    final current = state.value ?? const AuthState();
    final next = current.copyWith(baseUrl: url.trim());
    state = AsyncData(next);
    await ref.read(sessionStorageProvider).save(next);
  }

  Future<void> register({
    required String email,
    required String password,
    required String name,
    String? baseUrl,
  }) async {
    final current = state.value ?? const AuthState();
    final targetUrl = baseUrl?.trim().isNotEmpty == true
        ? baseUrl!.trim()
        : current.baseUrl;

    final res = await ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: targetUrl,
      path: '/auth/register',
      body: {'email': email, 'password': password, 'name': name},
    );

    final next = current.copyWith(
      baseUrl: targetUrl,
      token: res['token'] as String?,
      user: AuthUser.fromJson(res['user'] as Map<String, dynamic>),
    );
    state = AsyncData(next);
    await ref.read(sessionStorageProvider).save(next);
  }

  Future<void> login({
    required String email,
    required String password,
    String? baseUrl,
  }) async {
    final current = state.value ?? const AuthState();
    final targetUrl = baseUrl?.trim().isNotEmpty == true
        ? baseUrl!.trim()
        : current.baseUrl;

    final res = await ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: targetUrl,
      path: '/auth/login',
      body: {'email': email, 'password': password},
    );

    final next = current.copyWith(
      baseUrl: targetUrl,
      token: res['token'] as String?,
      user: AuthUser.fromJson(res['user'] as Map<String, dynamic>),
    );
    state = AsyncData(next);
    await ref.read(sessionStorageProvider).save(next);
  }

  Future<void> saveOnboarding(OnboardingProfile profile) async {
    final current = state.value ?? const AuthState();
    var next = current.copyWith(
      localOnboarding: OnboardingProfile(
        experienceLevel: profile.experienceLevel,
        interests: profile.interests,
        dailyTargetMinutes: profile.dailyTargetMinutes,
        learningGoal: profile.learningGoal,
        completed: true,
      ),
    );

    if (current.isSignedIn) {
      final res = await ref.read(apiClientProvider).request(
        method: 'PUT',
        baseUrl: current.baseUrl,
        path: '/auth/onboarding',
        token: current.token,
        body: profile.toJson(),
      );
      next = next.copyWith(
        user: AuthUser.fromJson(res['user'] as Map<String, dynamic>),
      );
    }

    state = AsyncData(next);
    await ref.read(sessionStorageProvider).save(next);
  }

  Future<void> updateReminderSettings({
    required bool enabled,
    required String time,
  }) async {
    final current = state.value ?? const AuthState();
    final updatedOnboarding = current.localOnboarding.copyWith(
      remindersEnabled: enabled,
      reminderTime: time,
    );
    final next = current.copyWith(localOnboarding: updatedOnboarding);
    state = AsyncData(next);
    await ref.read(sessionStorageProvider).save(next);
  }

  Future<void> logout() async {
    final current = state.value ?? const AuthState();
    final next = current.copyWith(clearAuth: true);
    state = AsyncData(next);
    await ref.read(sessionStorageProvider).save(next);
  }
}
