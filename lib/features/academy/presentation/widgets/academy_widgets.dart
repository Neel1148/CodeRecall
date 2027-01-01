import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Theme-aware surface helper so Academy screens look crisp in both Dark & Light modes.
class AcademyPalette {
  AcademyPalette._(this.isDark);

  final bool isDark;

  static AcademyPalette of(BuildContext context) {
    return AcademyPalette._(Theme.of(context).brightness == Brightness.dark);
  }

  Color get bg => isDark ? AppDarkColors.background : AppColors.background;
  Color get surface => isDark ? AppDarkColors.surface : AppColors.surface;
  Color get card => isDark ? AppDarkColors.card : AppColors.card;
  Color get border => isDark ? AppDarkColors.border : AppColors.border;
  Color get accent => isDark ? AppDarkColors.accent : AppColors.accent;
  Color get secondary => isDark ? AppDarkColors.secondary : AppColors.secondary;
  Color get success => isDark ? AppDarkColors.success : AppColors.success;
  Color get warning => isDark ? AppDarkColors.warning : const Color(0xFFD97706);
  Color get error => isDark ? AppDarkColors.error : AppColors.error;
  Color get text => isDark ? AppDarkColors.text : AppColors.text;
  Color get muted => isDark ? AppDarkColors.muted : AppColors.muted;
  Color get track => isDark ? AppDarkColors.trackBg : AppColors.trackBg;
}

class AcademyCard extends StatelessWidget {
  const AcademyCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = AcademyPalette.of(context);
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(p.isDark ? 14 : 6),
        border: Border.all(
          color: borderColor ?? p.border,
          width: p.isDark ? 1 : 2,
        ),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(p.isDark ? 14 : 6),
        child: box,
      ),
    );
  }
}

class LanguageIconBadge extends StatelessWidget {
  const LanguageIconBadge({super.key, required this.language, this.size = 44});

  final String language;
  final double size;

  static ({Color color, IconData icon, String short}) metaFor(String lang) {
    return switch (lang.toLowerCase()) {
      'html' => (
        color: const Color(0xFFE34F26),
        icon: Icons.html_rounded,
        short: 'HTML',
      ),
      'css' => (
        color: const Color(0xFF264DE4),
        icon: Icons.css_rounded,
        short: 'CSS',
      ),
      'javascript' || 'js' => (
        color: const Color(0xFFF7DF1E),
        icon: Icons.javascript_rounded,
        short: 'JS',
      ),
      'mern' => (
        color: const Color(0xFF10B981),
        icon: Icons.layers_rounded,
        short: 'MERN',
      ),
      'dart' => (
        color: const Color(0xFF0175C2),
        icon: Icons.bolt_rounded,
        short: 'DART',
      ),
      'flutter' => (
        color: const Color(0xFF38BDF8),
        icon: Icons.flutter_dash_rounded,
        short: 'FLUTTER',
      ),
      _ => (
        color: const Color(0xFF6366F1),
        icon: Icons.code_rounded,
        short: lang.toUpperCase(),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final meta = metaFor(language);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: meta.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: meta.color.withValues(alpha: 0.45)),
      ),
      child: Icon(meta.icon, color: meta.color, size: size * 0.56),
    );
  }
}

class DifficultyPill extends StatelessWidget {
  const DifficultyPill({super.key, required this.difficulty});

  final String difficulty;

  @override
  Widget build(BuildContext context) {
    final lower = difficulty.toLowerCase();
    final color = switch (lower) {
      'beginner' => const Color(0xFF22C55E),
      'intermediate' => const Color(0xFFF59E0B),
      _ => const Color(0xFFEC4899),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        difficulty.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}

/// Syntax-highlighted code viewer with Copy Code & Open in Editor actions.
class AcademyCodeBlock extends StatelessWidget {
  const AcademyCodeBlock({
    super.key,
    required this.title,
    required this.language,
    required this.code,
    this.onOpenInEditor,
  });

  final String title;
  final String language;
  final String code;
  final VoidCallback? onOpenInEditor;

  @override
  Widget build(BuildContext context) {
    final p = AcademyPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF090D16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDarkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF111827),
              borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
              border: Border(bottom: BorderSide(color: AppDarkColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${language.toUpperCase()} • $title',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.codeStyle(
                      fontSize: 11,
                      color: AppDarkColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Code copied to clipboard'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: AppDarkColors.muted,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Copy',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppDarkColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (onOpenInEditor != null) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onOpenInEditor,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            size: 14,
                            color: p.accent,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Try in Editor',
                            style: TextStyle(
                              fontSize: 11,
                              color: p.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(14),
            child: SelectableText.rich(
              _highlightCode(code),
              style: AppTheme.codeStyle(
                fontSize: 12.5,
                color: const Color(0xFFE2E8F0),
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _highlightCode(String src) {
    final keywords = RegExp(
      r'\b(const|let|var|final|void|return|async|await|import|export|from|function|class|extends|implements|if|else|switch|case|default|for|in|of|try|catch|throw|new|required|override|StatelessWidget|StatefulWidget|Widget|BuildContext|Scaffold|MaterialApp|Text|Container|Column|Row|Stack|ElevatedButton)\b',
    );
    final strings = RegExp(r'''('[^']*'|"[^"]*"|`[^`]*`)''');
    final comments = RegExp(r'(//.*$|/\*[\s\S]*?\*/|<!--[\s\S]*?-->)', multiLine: true);

    final spans = <TextSpan>[];
    final matches = <_TokenMatch>[];

    for (final m in comments.allMatches(src)) {
      matches.add(_TokenMatch(m.start, m.end, const Color(0xFF64748B)));
    }
    for (final m in strings.allMatches(src)) {
      matches.add(_TokenMatch(m.start, m.end, const Color(0xFF86EFAC)));
    }
    for (final m in keywords.allMatches(src)) {
      matches.add(_TokenMatch(m.start, m.end, const Color(0xFF7DD3FC)));
    }

    matches.sort((a, b) => a.start.compareTo(b.start));

    int cursor = 0;
    for (final m in matches) {
      if (m.start < cursor) continue;
      if (m.start > cursor) {
        spans.add(TextSpan(text: src.substring(cursor, m.start)));
      }
      spans.add(
        TextSpan(
          text: src.substring(m.start, m.end),
          style: TextStyle(color: m.color),
        ),
      );
      cursor = m.end;
    }
    if (cursor < src.length) {
      spans.add(TextSpan(text: src.substring(cursor)));
    }
    return TextSpan(children: spans);
  }
}

class _TokenMatch {
  const _TokenMatch(this.start, this.end, this.color);
  final int start;
  final int end;
  final Color color;
}
