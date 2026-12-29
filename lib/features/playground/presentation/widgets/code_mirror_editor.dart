import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Controller to imperatively update CodeMirror 6 document or toggle search.
class CodeMirrorController {
  _CodeMirrorEditorState? _state;

  void _attach(_CodeMirrorEditorState state) => _state = state;
  void _detach(_CodeMirrorEditorState state) {
    if (_state == state) _state = null;
  }

  Future<void> setDocument(String code, String language) async {
    await _state?._setDocument(code, language);
  }

  Future<void> toggleSearch() async {
    await _state?._toggleSearch();
  }
}

/// CodeMirror 6 WebView editor + quick-symbol key row for mobile coding.
class CodeMirrorEditor extends StatefulWidget {
  const CodeMirrorEditor({
    super.key,
    required this.initialCode,
    required this.language,
    required this.onChanged,
    this.controller,
  });

  final String initialCode;
  final String language; // 'html' | 'css' | 'js'
  final ValueChanged<String> onChanged;
  final CodeMirrorController? controller;

  @override
  State<CodeMirrorEditor> createState() => _CodeMirrorEditorState();
}

class _CodeMirrorEditorState extends State<CodeMirrorEditor> {
  static const List<String> _symbols = [
    '<',
    '>',
    '/',
    '{',
    '}',
    '(',
    ')',
    '[',
    ']',
    ';',
    '=',
    '"',
    "'",
  ];

  late final WebViewController? _webController;
  bool _isReady = false;
  late String _pendingCode;
  late String _pendingLang;

  @override
  void initState() {
    super.initState();
    _pendingCode = widget.initialCode;
    _pendingLang = widget.language;
    widget.controller?._attach(this);

    if (WebViewPlatform.instance == null) {
      _webController = null;
      return;
    }

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.background)
      ..addJavaScriptChannel(
        'EditorBridge',
        onMessageReceived: (message) {
          try {
            final data = jsonDecode(message.message) as Map<String, dynamic>;
            final type = data['type'] as String?;
            if (type == 'ready') {
              _isReady = true;
              _setDocument(_pendingCode, _pendingLang);
            } else if (type == 'change') {
              final code = (data['code'] as String?) ?? '';
              _pendingCode = code;
              widget.onChanged(code);
            }
          } catch (_) {}
        },
      )
      ..loadFlutterAsset('assets/editor/editor.html');
  }

  @override
  void didUpdateWidget(covariant CodeMirrorEditor oldWidget) {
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

  Future<void> _setDocument(String code, String language) async {
    _pendingCode = code;
    _pendingLang = language;
    final controller = _webController;
    if (!_isReady || controller == null) return;
    final encodedCode = jsonEncode(code);
    final encodedLang = jsonEncode(language);
    await controller.runJavaScript(
      'window.CodeRecallEditor && window.CodeRecallEditor.setDocument($encodedCode, $encodedLang);',
    );
  }

  Future<void> _toggleSearch() async {
    final controller = _webController;
    if (!_isReady || controller == null) return;
    await controller.runJavaScript(
      'window.CodeRecallEditor && window.CodeRecallEditor.toggleSearch();',
    );
  }

  Future<void> _insertSymbol(String symbol) async {
    final controller = _webController;
    if (!_isReady || controller == null) return;
    final encoded = jsonEncode(symbol);
    await controller.runJavaScript(
      'window.CodeRecallEditor && window.CodeRecallEditor.insertText($encoded);',
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _webController;
    return Column(
      children: [
        Expanded(
          child: controller == null
              ? const SizedBox.shrink()
              : WebViewWidget(controller: controller),
        ),
        Container(
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            itemCount: _symbols.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final sym = _symbols[index];
              return Material(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => _insertSymbol(sym),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 34),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      sym,
                      style: AppTheme.codeStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
