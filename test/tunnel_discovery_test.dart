import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/network/tunnel_discovery.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';

class _MemSessionStorage implements SessionStorage {
  AuthState _s = const AuthState();
  @override
  Future<AuthState> load() async => _s;
  @override
  Future<void> save(AuthState state) async => _s = state;
}

class _FakeTunnelDiscovery extends TunnelDiscovery {
  _FakeTunnelDiscovery(this.url) : super(discoveryUrl: '');
  final String? url;
  @override
  Future<String?> fetchLatestUrl() async => url;
}

void main() {
  test('TunnelDiscovery.parseLatestTunnelUrl extracts newest valid Pinggy URL', () {
    const ndjson = '''
{"event":"message","message":"https://old-111.a.free.pinggy.link"}
{"event":"message","message":"not-a-url"}
{"event":"message","message":"https://new-222.a.free.pinggy.link"}
''';
    expect(
      TunnelDiscovery.parseLatestTunnelUrl(ndjson),
      'https://new-222.a.free.pinggy.link',
    );
  });

  test('AuthNotifier automatically updates baseUrl from TunnelDiscovery', () async {
    final storage = _MemSessionStorage();
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(storage),
        tunnelDiscoveryProvider.overrideWithValue(
          _FakeTunnelDiscovery('https://fresh-999.a.free.pinggy.link'),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    await container.read(authProvider.notifier).refreshTunnelUrl();

    final auth = container.read(authProvider).value!;
    expect(auth.baseUrl, 'https://fresh-999.a.free.pinggy.link');
    expect((await storage.load()).baseUrl, 'https://fresh-999.a.free.pinggy.link');
  });
}
