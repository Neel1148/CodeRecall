import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/network/api_client.dart';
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

  @override
  Future<List<String>> fetchCandidateUrls() async =>
      url != null ? [url!] : const [];
}

void main() {
  test('TunnelDiscovery.parseLatestTunnelUrl extracts newest valid Pinggy URL', () {
    const ndjson = '''
{"event":"message","message":"https://old-111.a.free.pinggy.link"}
{"event":"message","message":"not-a-url"}
{"event":"message","message":"https://dashboard.pinggy.io"}
{"event":"message","message":"https://kckgn-110-225-253-160.free.pinggy.net"}
{"event":"message","message":"https://lelfr-110-225-253-160.run.pinggy-free.link"}
''';
    expect(
      TunnelDiscovery.parseLatestTunnelUrl(ndjson),
      'https://lelfr-110-225-253-160.run.pinggy-free.link',
    );
  });

  test('TunnelDiscovery.parseCandidateUrls returns newest-first tunnel and LAN URLs', () {
    const ndjson = '''
{"event":"message","message":"http://192.168.1.25:4000"}
{"event":"message","message":"https://dashboard.pinggy.io"}
{"event":"message","message":"https://abc.free.pinggy.net"}
{"event":"message","message":"https://xyz.run.pinggy-free.link"}
''';
    expect(
      TunnelDiscovery.parseCandidateUrls(ndjson),
      [
        'https://xyz.run.pinggy-free.link',
        'https://abc.free.pinggy.net',
        'http://192.168.1.25:4000',
      ],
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

  test('ApiClient automatically fails over to reachable URL on SocketException', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    server.listen((req) async {
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({'ok': true, 'path': req.uri.path}));
      await req.response.close();
    });

    final fallbackUrl = 'http://127.0.0.1:${server.port}';
    String? failedObserved;
    final client = ApiClient(
      onUnreachable: (failed) async {
        failedObserved = failed;
        return fallbackUrl;
      },
    );

    // Bind and immediately close a port so the initial request reliably gets SocketException.
    final deadServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final deadPort = deadServer.port;
    await deadServer.close(force: true);
    final deadUrl = 'http://127.0.0.1:$deadPort';

    final res = await client.request(
      method: 'GET',
      baseUrl: deadUrl,
      path: '/health',
    );

    expect(failedObserved, deadUrl);
    expect(res['ok'], true);
    expect(res['path'], '/health');
  });
}
