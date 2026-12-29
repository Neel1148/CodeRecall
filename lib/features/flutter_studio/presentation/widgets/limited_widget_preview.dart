import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Safe, offline limited widget preview for common Flutter UI primitives:
/// AppBar title, Text('...'), ElevatedButton, Icon, and Column/Center layout.
class LimitedWidgetPreview extends StatelessWidget {
  const LimitedWidgetPreview({super.key, required this.dartCode});

  final String dartCode;

  @override
  Widget build(BuildContext context) {
    final appBarTitle = _extractAppBarTitle(dartCode);
    final texts = _extractTexts(dartCode);
    final buttonLabels = _extractButtonLabels(dartCode);
    final hasCenter = dartCode.contains('Center(');
    final hasCard = dartCode.contains('Card(');

    Widget bodyContent;
    if (texts.isEmpty && buttonLabels.isEmpty) {
      bodyContent = Text(
        'Add Text(\'...\') or ElevatedButton(...) to preview.',
        style: AppTheme.codeStyle(fontSize: 12, color: AppColors.muted),
      );
    } else {
      final children = <Widget>[
        for (final t in texts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              t,
              textAlign: hasCenter ? TextAlign.center : TextAlign.start,
              style: const TextStyle(fontSize: 15, color: AppColors.text),
            ),
          ),
        for (final b in buttonLabels)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Tapped "$b" in limited preview'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: Text(b),
            ),
          ),
      ];

      bodyContent = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: hasCenter
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: children,
      );

      if (hasCard) {
        bodyContent = Card(
          color: AppColors.card,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: bodyContent,
          ),
        );
      }

      if (hasCenter) {
        bodyContent = Center(child: bodyContent);
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (appBarTitle != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: AppColors.surface,
              child: Text(
                appBarTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: bodyContent,
            ),
          ),
        ],
      ),
    );
  }

  static String? _extractAppBarTitle(String code) {
    final match = RegExp(
      r'''AppBar\s*\([^)]*title\s*:\s*(?:const\s+)?Text\s*\(\s*['"]([^'"]+)['"]''',
    ).firstMatch(code);
    return match?.group(1);
  }

  static List<String> _extractTexts(String code) {
    // Exclude Text inside AppBar/ElevatedButton so we don't duplicate them.
    final cleaned = code
        .replaceAll(
          RegExp(r'''AppBar\s*\([^)]*title\s*:\s*(?:const\s+)?Text\s*\([^)]*\)'''),
          '',
        )
        .replaceAll(
          RegExp(r'''ElevatedButton\s*\([\s\S]*?child\s*:\s*(?:const\s+)?Text\s*\([^)]*\)'''),
          '',
        );
    return RegExp(r'''Text\s*\(\s*['"]([^'"]+)['"]''')
        .allMatches(cleaned)
        .map((m) => m.group(1)!)
        .toList();
  }

  static List<String> _extractButtonLabels(String code) {
    return RegExp(
      r'''ElevatedButton\s*\([\s\S]*?Text\s*\(\s*['"]([^'"]+)['"]''',
    ).allMatches(code).map((m) => m.group(1)!).toList();
  }
}
