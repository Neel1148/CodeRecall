import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../state/playground_state.dart';

/// Controller for triggering runs or recreating the preview WebView on Stop.
class PreviewController {
  _PreviewWebViewState? _state;

  void _attach(_PreviewWebViewState state) => _state = state;
  void _detach(_PreviewWebViewState state) {
    if (_state == state) _state = null;
  }

  Future<void> run({
    required String html,
    required String css,
    required String js,
    bool isReact = false,
  }) async {
    await _state?._run(html: html, css: css, js: js, isReact: isReact);
  }
}

/// Separate WebView hosting an `<iframe sandbox="allow-scripts">` (no allow-same-origin).
/// Changing [generation] recreates the WebView from scratch (used by the Stop button).
class PreviewWebView extends StatefulWidget {
  const PreviewWebView({
    super.key,
    required this.generation,
    required this.onConsoleEntry,
    this.controller,
  });

  final int generation;
  final ValueChanged<ConsoleEntry> onConsoleEntry;
  final PreviewController? controller;

  @override
  State<PreviewWebView> createState() => _PreviewWebViewState();
}

class _PreviewWebViewState extends State<PreviewWebView> {
  late final WebViewController _webController;
  bool _isReady = false;
  ({String html, String css, String js, bool isReact})? _queuedRun;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.background)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final url = request.url;
            // Allow only local asset host, about:blank, or srcdoc. Block external URLs.
            if (url.startsWith('file:///android_asset/') ||
                url == 'about:blank' ||
                url.startsWith('about:srcdoc')) {
              return NavigationDecision.navigate;
            }
            widget.onConsoleEntry(
              ConsoleEntry(
                level: 'error',
                message: 'Blocked external navigation: $url',
                timestamp: DateTime.now(),
              ),
            );
            return NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            _isReady = true;
            final queued = _queuedRun;
            if (queued != null) {
              _queuedRun = null;
              _run(
                html: queued.html,
                css: queued.css,
                js: queued.js,
                isReact: queued.isReact,
              );
            }
          },
        ),
      )
      ..addJavaScriptChannel(
        'ConsoleBridge',
        onMessageReceived: (message) {
          try {
            final data = jsonDecode(message.message) as Map<String, dynamic>;
            widget.onConsoleEntry(
              ConsoleEntry(
                level: (data['level'] as String?) ?? 'log',
                message: (data['message'] as String?) ?? '',
                timestamp: DateTime.now(),
              ),
            );
          } catch (_) {}
        },
      )
      ..loadFlutterAsset('assets/preview/preview_host.html');
  }

  @override
  void didUpdateWidget(covariant PreviewWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    super.dispose();
  }

  Future<void> _run({
    required String html,
    required String css,
    required String js,
    bool isReact = false,
  }) async {
    if (!_isReady) {
      _queuedRun = (html: html, css: css, js: js, isReact: isReact);
      return;
    }
    final h = jsonEncode(html);
    final c = jsonEncode(css);
    final j = jsonEncode(js);
    final fn = isReact ? 'runReactCode' : 'runUserCode';
    await _webController.runJavaScript(
      'window.$fn && window.$fn($h, $c, $j);',
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(
      key: ValueKey('preview_webview_${widget.generation}'),
      controller: _webController,
    );
  }
}
