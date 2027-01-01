import 'dart:convert';
import 'dart:io';

/// Fetches the latest backend URLs (Pinggy / Cloudflare tunnels and LAN IPs)
/// published to ntfy so the mobile app connects automatically with or without USB.
class TunnelDiscovery {
  const TunnelDiscovery({
    this.discoveryUrl = const String.fromEnvironment(
      'TUNNEL_DISCOVERY_URL',
      defaultValue: 'https://ntfy.sh/coderecall-8f3a9c2e1b4d',
    ),
  });

  final String discoveryUrl;

  static final RegExp _tunnelUrlRe = RegExp(
    r'^https://[a-zA-Z0-9.-]+\.(?:pinggy\.(?:link|net|io)|pinggy-free\.link|trycloudflare\.com)$',
    caseSensitive: false,
  );

  static final RegExp _lanUrlRe = RegExp(
    r'^http://(?:192\.168\.\d{1,3}\.\d{1,3}|10\.\d{1,3}\.\d{1,3}\.\d{1,3}|172\.(?:1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3}):\d{2,5}$',
  );

  static bool isValidTunnelUrl(String url) {
    final trimmed = url.trim();
    if (!_tunnelUrlRe.hasMatch(trimmed)) return false;
    return !trimmed.toLowerCase().contains('dashboard.pinggy.io');
  }

  static bool isValidLanUrl(String url) => _lanUrlRe.hasMatch(url.trim());

  /// Parses the newest valid HTTPS tunnel URL from an ntfy NDJSON payload.
  static String? parseLatestTunnelUrl(String ndjsonBody) {
    String? latest;
    for (final msg in _extractMessages(ndjsonBody)) {
      if (isValidTunnelUrl(msg)) {
        latest = msg;
      }
    }
    return latest;
  }

  /// Parses all valid tunnel and LAN URLs from an ntfy NDJSON payload,
  /// deduplicated and ordered newest-first.
  static List<String> parseCandidateUrls(String ndjsonBody) {
    final ordered = <String>[];
    final seen = <String>{};
    final messages = _extractMessages(ndjsonBody);
    for (var i = messages.length - 1; i >= 0; i--) {
      final msg = messages[i];
      if ((isValidTunnelUrl(msg) || isValidLanUrl(msg)) && seen.add(msg)) {
        ordered.add(msg);
      }
    }
    return ordered;
  }

  static List<String> _extractMessages(String ndjsonBody) {
    final messages = <String>[];
    final lines = ndjsonBody
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty);

    for (final line in lines) {
      try {
        final decoded = jsonDecode(line) as Map<String, dynamic>;
        final msg = (decoded['message'] as String?)?.trim();
        if (msg != null && msg.isNotEmpty) {
          messages.add(msg);
        }
      } catch (_) {
        // Ignore malformed lines.
      }
    }
    return messages;
  }

  Future<String?> _fetchRawPayload() async {
    if (discoveryUrl.isEmpty) return null;
    final uri = Uri.parse('$discoveryUrl/json?poll=1&since=all');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 3));
      final res = await req.close().timeout(const Duration(seconds: 3));
      if (res.statusCode >= 400) return null;
      return await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 3));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<String?> fetchLatestUrl() async {
    final body = await _fetchRawPayload();
    if (body == null) return null;
    return parseLatestTunnelUrl(body);
  }

  Future<List<String>> fetchCandidateUrls() async {
    final body = await _fetchRawPayload();
    if (body == null) return const [];
    return parseCandidateUrls(body);
  }
}
