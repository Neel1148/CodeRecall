import 'dart:convert';
import 'dart:io';

/// Fetches the latest Pinggy tunnel URL published by `npm run tunnel`
/// so the mobile app updates automatically without manual URL pasting.
class TunnelDiscovery {
  const TunnelDiscovery({
    this.discoveryUrl = const String.fromEnvironment(
      'TUNNEL_DISCOVERY_URL',
      defaultValue: 'https://ntfy.sh/coderecall-8f3a9c2e1b4d',
    ),
  });

  final String discoveryUrl;

  /// Parses the newest `https://...pinggy.link` URL from an ntfy NDJSON payload.
  static String? parseLatestTunnelUrl(String ndjsonBody) {
    final lines = ndjsonBody
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty);
    String? latest;
    final urlRe = RegExp(r'^https://[a-zA-Z0-9.-]+\.pinggy\.link$');

    for (final line in lines) {
      try {
        final decoded = jsonDecode(line) as Map<String, dynamic>;
        final msg = (decoded['message'] as String?)?.trim();
        if (msg != null && urlRe.hasMatch(msg)) {
          latest = msg;
        }
      } catch (_) {
        // Ignore malformed lines.
      }
    }
    return latest;
  }

  Future<String?> fetchLatestUrl() async {
    if (discoveryUrl.isEmpty) return null;
    final uri = Uri.parse('$discoveryUrl/json?poll=1&since=all');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 3));
      if (res.statusCode >= 400) return null;
      final body = await res.transform(utf8.decoder).join();
      return parseLatestTunnelUrl(body);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
