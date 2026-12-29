import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../shared/models/challenge.dart';

/// Hidden/background sandboxed WebView that evaluates deterministic DOM checks
/// inside `<iframe sandbox="allow-scripts">` (never `allow-same-origin`).
class RecallCheckRunner extends StatefulWidget {
  const RecallCheckRunner({super.key, required this.controller});

  final RecallCheckRunnerController controller;

  @override
  State<RecallCheckRunner> createState() => _RecallCheckRunnerState();
}

class RecallCheckRunnerController {
  _RecallCheckRunnerState? _state;

  void _attach(_RecallCheckRunnerState state) => _state = state;
  void _detach(_RecallCheckRunnerState state) {
    if (_state == state) _state = null;
  }

  Future<List<CheckResult>> evaluate({
    required Challenge challenge,
    required String html,
    required String css,
    required String js,
  }) async {
    final state = _state;
    if (state == null) {
      return challenge.checks
          .map(
            (c) => CheckResult(
              check: c,
              passed: false,
              detail: 'Check runner not ready.',
            ),
          )
          .toList();
    }
    return state._evaluate(
      challenge: challenge,
      html: html,
      css: css,
      js: js,
    );
  }
}

class _RecallCheckRunnerState extends State<RecallCheckRunner> {
  late final WebViewController? _webController;
  bool _isReady = false;
  Completer<void>? _readyCompleter;
  Completer<List<CheckResult>>? _pendingEvaluation;
  Challenge? _activeChallenge;

  @override
  void initState() {
    super.initState();
    widget.controller._attach(this);
    _readyCompleter = Completer<void>();

    if (WebViewPlatform.instance == null) {
      _webController = null;
      return;
    }

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final url = request.url;
            if (url.startsWith('file:///android_asset/') ||
                url == 'about:blank' ||
                url.startsWith('about:srcdoc')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            _isReady = true;
            if (_readyCompleter != null && !_readyCompleter!.isCompleted) {
              _readyCompleter!.complete();
            }
          },
        ),
      )
      ..addJavaScriptChannel(
        'ChecksBridge',
        onMessageReceived: (message) {
          final completer = _pendingEvaluation;
          final challenge = _activeChallenge;
          if (completer == null || completer.isCompleted || challenge == null) {
            return;
          }
          try {
            final rawList = jsonDecode(message.message) as List<dynamic>;
            final byId = <String, ({bool passed, String? detail})>{};
            for (final item in rawList) {
              final map = item as Map<String, dynamic>;
              byId[map['id'] as String] = (
                passed: map['passed'] == true,
                detail: map['detail'] as String?,
              );
            }
            final results = challenge.checks.map((c) {
              final match = byId[c.id];
              return CheckResult(
                check: c,
                passed: match?.passed ?? false,
                detail: match?.detail,
              );
            }).toList();
            completer.complete(results);
          } catch (e) {
            completer.complete(
              challenge.checks
                  .map(
                    (c) => CheckResult(
                      check: c,
                      passed: false,
                      detail: e.toString(),
                    ),
                  )
                  .toList(),
            );
          }
        },
      )
      ..loadFlutterAsset('assets/preview/preview_host.html');
  }

  @override
  void dispose() {
    widget.controller._detach(this);
    super.dispose();
  }

  Future<List<CheckResult>> _evaluate({
    required Challenge challenge,
    required String html,
    required String css,
    required String js,
  }) async {
    final controller = _webController;
    if (controller == null) {
      return challenge.checks
          .map(
            (c) => CheckResult(
              check: c,
              passed: false,
              detail: 'WebView not available in test environment.',
            ),
          )
          .toList();
    }
    if (!_isReady && _readyCompleter != null) {
      await _readyCompleter!.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    }

    _activeChallenge = challenge;
    final completer = Completer<List<CheckResult>>();
    _pendingEvaluation = completer;

    final checksPayload = challenge.checks
        .map((c) => {'id': c.id, 'jsAssertion': c.jsAssertion})
        .toList();

    await controller.runJavaScript(
      'window.runChecks && window.runChecks(${jsonEncode(html)}, ${jsonEncode(css)}, ${jsonEncode(js)}, ${jsonEncode(checksPayload)});',
    );

    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => challenge.checks
          .map(
            (c) => CheckResult(
              check: c,
              passed: false,
              detail: 'Timed out evaluating check.',
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _webController;
    if (controller == null) {
      return const SizedBox.shrink();
    }
    // 1x1 off-layout WebView so the sandboxed iframe can render and run DOM checks.
    return SizedBox(
      width: 1,
      height: 1,
      child: WebViewWidget(controller: controller),
    );
  }
}
