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
    this.knownUrls = const [],
    this.token,
    this.user,
    this.localOnboarding = const OnboardingProfile(),
  });

  final String baseUrl;
  final List<String> knownUrls;
  final String? token;
  final AuthUser? user;
  final OnboardingProfile localOnboarding;

  bool get isSignedIn => token != null && token!.isNotEmpty && user != null;
  OnboardingProfile get activeOnboarding =>
      user?.onboarding ?? localOnboarding;

  AuthState copyWith({
    String? baseUrl,
    List<String>? knownUrls,
    String? token,
    AuthUser? user,
    bool clearAuth = false,
    OnboardingProfile? localOnboarding,
  }) {
    return AuthState(
      baseUrl: baseUrl ?? this.baseUrl,
      knownUrls: knownUrls ?? this.knownUrls,
      token: clearAuth ? null : (token ?? this.token),
      user: clearAuth ? null : (user ?? this.user),
      localOnboarding: localOnboarding ?? this.localOnboarding,
    );
  }

  Map<String, dynamic> toJson() => {
    'baseUrl': baseUrl,
    'knownUrls': knownUrls,
    'token': token,
    'user': user?.toJson(),
    'localOnboarding': localOnboarding.toJson(),
  };

  factory AuthState.fromJson(Map<String, dynamic> json) {
    return AuthState(
      baseUrl: (json['baseUrl'] as String?) ?? 'http://10.0.2.2:4000',
      knownUrls: (json['knownUrls'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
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

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    onUnreachable: (failedUrl) => ref
        .read(authProvider.notifier)
        .resolveReachableBaseUrl(excludeUrl: failedUrl),
  );
});

final tunnelDiscoveryProvider = Provider<TunnelDiscovery>(
  (ref) => const TunnelDiscovery(),
);

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<AuthState> {
  Future<String?>? _resolvingFuture;

  @override
  Future<AuthState> build() async {
    final loaded = await ref.read(sessionStorageProvider).load();
    unawaited(resolveReachableBaseUrl(seedState: loaded));
    return loaded;
  }

  /// Fetches the latest tunnel URL in the background and updates [AuthState.baseUrl].
  Future<String?> refreshTunnelUrl() async {
    final discovered = await ref.read(tunnelDiscoveryProvider).fetchLatestUrl();
    if (discovered == null || !ref.mounted) return null;
    final current = state.value;
    if (current != null && current.baseUrl != discovered) {
      await setBaseUrl(discovered);
    }
    return discovered;
  }

  Future<bool> _isHealthy(String baseUrl) async {
    if (baseUrl.trim().isEmpty) return false;
    final normalized = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    try {
      final req = await client
          .getUrl(Uri.parse('$normalized/health'))
          .timeout(const Duration(seconds: 2));
      final res = await req.close().timeout(const Duration(seconds: 2));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<String?> _firstHealthy(List<String> urls) async {
    if (urls.isEmpty) return null;
    final results = await Future.wait(
      urls.map((url) async => (url: url, ok: await _isHealthy(url))),
    );
    for (final entry in results) {
      if (entry.ok) return entry.url;
    }
    return null;
  }

  static bool _isUsbLoopback(String url) =>
      url.startsWith('http://127.0.0.1:') ||
      url.startsWith('http://localhost:');

  static bool _isEmulatorUrl(String url) =>
      url.startsWith('http://10.0.2.2:');

  List<String> _prioritizeCandidates(
    Iterable<String> rawCandidates, {
    String? excludeUrl,
  }) {
    final unique = <String>{};
    for (final raw in rawCandidates) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty || trimmed == excludeUrl) continue;
      unique.add(trimmed);
    }

    final usb = <String>[];
    final lan = <String>[];
    final emulator = <String>[];
    final tunnels = <String>[];
    final other = <String>[];

    for (final url in unique) {
      if (_isUsbLoopback(url)) {
        usb.add(url);
      } else if (_isEmulatorUrl(url)) {
        emulator.add(url);
      } else if (TunnelDiscovery.isValidLanUrl(url)) {
        lan.add(url);
      } else if (TunnelDiscovery.isValidTunnelUrl(url)) {
        tunnels.add(url);
      } else {
        other.add(url);
      }
    }

    return [...usb, ...lan, ...emulator, ...tunnels, ...other];
  }

  /// Automatically resolves a reachable backend URL across USB (adb reverse),
  /// same-Wi-Fi LAN, Android emulator, and public Pinggy/Cloudflare tunnels.
  Future<String?> resolveReachableBaseUrl({
    String? excludeUrl,
    AuthState? seedState,
  }) {
    if (excludeUrl == null && _resolvingFuture != null) {
      return _resolvingFuture!;
    }

    final future = _doResolveReachableBaseUrl(
      excludeUrl: excludeUrl,
      seedState: seedState,
    );
    if (excludeUrl == null) {
      _resolvingFuture = future.whenComplete(() {
        if (identical(_resolvingFuture, future)) {
          _resolvingFuture = null;
        }
      });
      return _resolvingFuture!;
    }
    return future;
  }

  Future<String?> _doResolveReachableBaseUrl({
    String? excludeUrl,
    AuthState? seedState,
  }) async {
    final current = state.value ?? seedState ?? const AuthState();

    // Start remote ntfy discovery concurrently with fast local/saved probes.
    final discoveryFuture = ref
        .read(tunnelDiscoveryProvider)
        .fetchCandidateUrls();

    final localAndSaved = _prioritizeCandidates([
      'http://127.0.0.1:4000',
      'http://localhost:4000',
      'http://10.0.2.2:4000',
      if (current.baseUrl.isNotEmpty) current.baseUrl,
      ...current.knownUrls,
    ], excludeUrl: excludeUrl);

    final fastWinner = await _firstHealthy(localAndSaved);
    if (fastWinner != null) {
      await _recordReachableUrl(fastWinner, seedState: current);
      return fastWinner;
    }

    final discovered = await discoveryFuture;
    final remaining = _prioritizeCandidates(
      discovered.where((u) => !localAndSaved.contains(u)),
      excludeUrl: excludeUrl,
    );

    final remoteWinner = await _firstHealthy(remaining);
    if (remoteWinner != null) {
      await _recordReachableUrl(remoteWinner, seedState: current);
      return remoteWinner;
    }
    return null;
  }

  Future<void> _recordReachableUrl(
    String url, {
    required AuthState seedState,
  }) async {
    if (!ref.mounted) return;
    final current = state.value ?? seedState;
    final updatedKnown = <String>[
      if (!_isUsbLoopback(url) && !_isEmulatorUrl(url)) url,
      ...current.knownUrls.where((u) => u != url),
    ].take(5).toList();

    if (current.baseUrl == url &&
        _listsEqual(current.knownUrls, updatedKnown)) {
      return;
    }

    final next = current.copyWith(baseUrl: url, knownUrls: updatedKnown);
    state = AsyncData(next);
    await ref.read(sessionStorageProvider).save(next);
  }

  static bool _listsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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
    final resolvedUrl = baseUrl?.trim().isNotEmpty == true
        ? baseUrl!.trim()
        : (await resolveReachableBaseUrl() ?? current.baseUrl);

    final res = await ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: resolvedUrl,
      path: '/auth/register',
      body: {'email': email, 'password': password, 'name': name},
    );

    final latestState = state.value ?? current;
    final next = latestState.copyWith(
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
    final resolvedUrl = baseUrl?.trim().isNotEmpty == true
        ? baseUrl!.trim()
        : (await resolveReachableBaseUrl() ?? current.baseUrl);

    final res = await ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: resolvedUrl,
      path: '/auth/login',
      body: {'email': email, 'password': password},
    );

    final latestState = state.value ?? current;
    final next = latestState.copyWith(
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
