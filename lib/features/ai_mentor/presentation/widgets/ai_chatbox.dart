import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Theme-adaptive color and geometry tokens derived directly from the active
/// CodeRecall `ThemeData` and `ColorScheme` (Light Neo-brutalism or Modern Dark).
class AiChatPalette {
  AiChatPalette._({
    required this.isDark,
    required this.colorScheme,
    required this.background,
    required this.card,
    required this.border,
    required this.muted,
    required this.track,
    required this.success,
    required this.warning,
  });

  final bool isDark;
  final ColorScheme colorScheme;
  final Color background;
  final Color card;
  final Color border;
  final Color muted;
  final Color track;
  final Color success;
  final Color warning;

  static AiChatPalette of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AiChatPalette._(
      isDark: isDark,
      colorScheme: theme.colorScheme,
      background: theme.scaffoldBackgroundColor,
      card: isDark ? AppDarkColors.card : AppColors.card,
      border: isDark ? AppDarkColors.border : AppColors.border,
      muted: isDark ? AppDarkColors.muted : AppColors.muted,
      track: isDark ? AppDarkColors.trackBg : AppColors.trackBg,
      success: isDark ? AppDarkColors.success : AppColors.success,
      warning: isDark ? AppDarkColors.warning : const Color(0xFFD97706),
    );
  }

  Color get surface => colorScheme.surface;
  Color get primary => colorScheme.primary;
  Color get onPrimary => colorScheme.onPrimary;
  Color get secondary => colorScheme.secondary;
  Color get onSecondary => colorScheme.onSecondary;
  Color get text => colorScheme.onSurface;
  Color get error => colorScheme.error;

  double get cardRadius => isDark ? 14 : 6;
  double get controlRadius => isDark ? 10 : 4;
  double get borderWidth => isDark ? 1 : 2;

  /// Hard Neo-brutalist offset shadow in Light mode; subtle elevation shadow in Dark mode.
  List<BoxShadow> get cardShadow => isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ]
      : [
          BoxShadow(
            color: border,
            offset: const Offset(3, 3),
            blurRadius: 0,
          ),
        ];

  List<BoxShadow> get smallShadow => isDark
      ? const []
      : [
          BoxShadow(
            color: border,
            offset: const Offset(2, 2),
            blurRadius: 0,
          ),
        ];

  /// Subtle brand gradient combining only existing `primary` & `secondary` tokens.
  LinearGradient get brandGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                primary,
                Color.lerp(primary, secondary, 0.35)!,
              ]
            : [
                secondary,
                Color.lerp(secondary, primary, 0.25)!,
              ],
      );

  /// User bubble decoration:
  /// - Dark mode: translucent primary-to-secondary tint with crisp accent border.
  /// - Light Neo-brutalism: vibrant primary coral surface with 2px ink border & hard shadow.
  BoxDecoration get userBubbleDecoration => BoxDecoration(
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  primary.withValues(alpha: 0.20),
                  secondary.withValues(alpha: 0.12),
                ],
              )
            : null,
        color: isDark ? null : primary,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(cardRadius),
          topRight: Radius.circular(isDark ? 4 : 2),
          bottomLeft: Radius.circular(cardRadius),
          bottomRight: Radius.circular(cardRadius),
        ),
        border: Border.all(
          color: isDark ? primary.withValues(alpha: 0.45) : border,
          width: borderWidth,
        ),
        boxShadow: isDark ? null : smallShadow,
      );

  Color get userBubbleText => isDark ? text : onPrimary;

  BoxDecoration aiBubbleDecoration({bool isError = false}) => BoxDecoration(
        color: isError
            ? (isDark
                ? error.withValues(alpha: 0.12)
                : error.withValues(alpha: 0.08))
            : card,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isDark ? 4 : 2),
          topRight: Radius.circular(cardRadius),
          bottomLeft: Radius.circular(cardRadius),
          bottomRight: Radius.circular(cardRadius),
        ),
        border: Border.all(
          color: isError ? error : border,
          width: borderWidth,
        ),
        boxShadow: smallShadow,
      );
}

/// Immutable chat message model used across CodeRecall AI chat surfaces.
class AiChatEntry {
  const AiChatEntry({
    required this.isUser,
    required this.text,
    this.tag,
    this.isError = false,
    this.concepts = const [],
    this.questions = const [],
  });

  final bool isUser;
  final String text;
  final String? tag;
  final bool isError;
  final List<String> concepts;
  final List<({String question, String answer})> questions;
}

/// Quick prompt chip metadata for AI chat interfaces.
class AiQuickPrompt {
  const AiQuickPrompt({
    required this.label,
    required this.icon,
    this.selected = false,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
}

/// Theme-adaptive badge for the AI assistant using existing primary/secondary colors.
class AiAvatarBadge extends StatelessWidget {
  const AiAvatarBadge({super.key, this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: p.brandGradient,
        borderRadius: BorderRadius.circular(p.isDark ? 10 : 4),
        border: p.isDark
            ? null
            : Border.all(color: p.border, width: 1.5),
      ),
      child: Icon(
        Icons.auto_awesome_rounded,
        size: size * 0.56,
        color: p.isDark ? p.onPrimary : p.onSecondary,
      ),
    );
  }
}

/// Cohesive AI Chat header banner shown at the top of chat drawers/screens.
class AiChatBanner extends StatelessWidget {
  const AiChatBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: p.isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  p.card,
                  Color.lerp(p.card, p.primary, 0.12)!,
                ],
              )
            : null,
        color: p.isDark ? null : p.card,
        borderRadius: BorderRadius.circular(p.cardRadius),
        border: Border.all(color: p.border, width: p.borderWidth),
        boxShadow: p.cardShadow,
      ),
      child: Row(
        children: [
          const AiAvatarBadge(size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: AppTheme.uiFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.uiFont,
                    fontSize: 12,
                    color: p.muted,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Renders a single User or AI message bubble with rich markdown, inline code,
/// syntax-highlighted code blocks, concepts, and Q&A items.
class AiChatBubble extends StatelessWidget {
  const AiChatBubble({
    super.key,
    required this.entry,
    this.prefixLabel,
    this.onApplyCode,
  });

  final AiChatEntry entry;

  /// Optional accessible text prefix (e.g. "You: " / "AI: ") if needed.
  final String? prefixLabel;
  final ValueChanged<String>? onApplyCode;

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);

    if (entry.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.84,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: p.userBubbleDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person_rounded,
                      size: 13,
                      color: p.isDark ? p.primary : p.onPrimary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'YOU',
                      style: TextStyle(
                        fontFamily: AppTheme.uiFont,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: p.isDark ? p.primary : p.onPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _ChatFormattedContent(
                  rawText: prefixLabel != null
                      ? '$prefixLabel${entry.text}'
                      : entry.text,
                  textColor: p.userBubbleText,
                  isOnCoralLight: !p.isDark,
                  onApplyCode: onApplyCode,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.90,
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: p.aiBubbleDecoration(isError: entry.isError),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AiAvatarBadge(size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'CODERECALL AI',
                    style: TextStyle(
                      fontFamily: AppTheme.uiFont,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: entry.isError ? p.error : p.primary,
                    ),
                  ),
                  if (entry.tag != null && entry.tag!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.secondary.withValues(alpha: p.isDark ? 0.16 : 0.24),
                        borderRadius: BorderRadius.circular(p.isDark ? 6 : 4),
                        border: Border.all(
                          color: p.isDark
                              ? p.secondary.withValues(alpha: 0.4)
                              : p.border,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        entry.tag!.toUpperCase(),
                        style: TextStyle(
                          fontFamily: AppTheme.uiFont,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: p.isDark ? p.secondary : p.text,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (!entry.isError && entry.text.trim().isNotEmpty)
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(text: entry.text));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Response copied to clipboard'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: p.muted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _ChatFormattedContent(
                rawText: prefixLabel != null
                    ? '$prefixLabel${entry.text}'
                    : entry.text,
                textColor: entry.isError ? p.error : p.text,
                isOnCoralLight: false,
                onApplyCode: onApplyCode,
              ),
              if (entry.concepts.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: entry.concepts
                      .map(
                        (c) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.primary.withValues(alpha: p.isDark ? 0.14 : 0.2),
                            borderRadius: BorderRadius.circular(p.controlRadius),
                            border: Border.all(
                              color: p.isDark
                                  ? p.primary.withValues(alpha: 0.35)
                                  : p.border,
                            ),
                          ),
                          child: Text(
                            c,
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (entry.questions.isNotEmpty) ...[
                const SizedBox(height: 10),
                Divider(color: p.border.withValues(alpha: 0.5), height: 1),
                const SizedBox(height: 8),
                ...entry.questions.map(
                  (q) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.track,
                        borderRadius: BorderRadius.circular(p.controlRadius),
                        border: Border.all(
                          color: p.border.withValues(alpha: p.isDark ? 0.8 : 1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Q: ${q.question}',
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'A: ${q.answer}',
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 12,
                              height: 1.4,
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated typing / loading indicator bubble matching the CodeRecall palette.
class AiTypingBubble extends StatefulWidget {
  const AiTypingBubble({super.key, this.label = 'Thinking...'});

  final String label;

  @override
  State<AiTypingBubble> createState() => _AiTypingBubbleState();
}

class _AiTypingBubbleState extends State<AiTypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: p.aiBubbleDecoration(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AiAvatarBadge(size: 22),
            const SizedBox(width: 10),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final phase = (_controller.value - i * 0.2) % 1.0;
                    final scale = phase < 0.5
                        ? 0.65 + (phase * 2 * 0.5)
                        : 1.15 - ((phase - 0.5) * 2 * 0.5);
                    final dotColor = i == 1 ? p.secondary : p.primary;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Transform.scale(
                        scale: scale.clamp(0.65, 1.15),
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(width: 10),
            Text(
              widget.label,
              style: TextStyle(
                fontFamily: AppTheme.uiFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom composer bar with optional quick-prompt chips, multiline input field,
/// and theme-consistent Send button.
class AiChatComposer extends StatelessWidget {
  const AiChatComposer({
    super.key,
    required this.controller,
    required this.onSend,
    this.isLoading = false,
    this.enabled = true,
    this.hintText = 'Ask about code, errors, or concepts...',
    this.quickPrompts = const [],
    this.inputKey,
    this.sendButtonKey,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final bool isLoading;
  final bool enabled;
  final String hintText;
  final List<AiQuickPrompt> quickPrompts;
  final Key? inputKey;
  final Key? sendButtonKey;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          top: BorderSide(color: p.border, width: p.borderWidth),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (quickPrompts.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: quickPrompts.map((qp) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(
                        qp.icon,
                        size: 15,
                        color: qp.selected
                            ? (p.isDark ? p.primary : p.onPrimary)
                            : p.muted,
                      ),
                      label: Text(qp.label),
                      selected: qp.selected,
                      onSelected: (_) => qp.onTap(),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  key: inputKey,
                  controller: controller,
                  enabled: enabled,
                  autofocus: autofocus,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) {
                    if (!isLoading && enabled) onSend();
                  },
                  style: TextStyle(
                    fontFamily: AppTheme.uiFont,
                    fontSize: 13.5,
                    color: p.text,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: TextStyle(
                      fontFamily: AppTheme.uiFont,
                      fontSize: 13,
                      color: p.muted,
                    ),
                    filled: true,
                    fillColor: p.isDark ? p.card : p.background.withValues(alpha: 0.45),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(p.controlRadius),
                      borderSide: BorderSide(color: p.border, width: p.borderWidth),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(p.controlRadius),
                      borderSide: BorderSide(color: p.border, width: p.borderWidth),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(p.controlRadius),
                      borderSide: BorderSide(
                        color: p.isDark ? p.primary : p.border,
                        width: p.isDark ? 1.6 : 2.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _SendButton(
                key: sendButtonKey,
                isLoading: isLoading,
                enabled: enabled,
                onPressed: onSend,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    super.key,
    required this.isLoading,
    required this.enabled,
    required this.onPressed,
  });

  final bool isLoading;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    final active = enabled && !isLoading;

    return Container(
      height: 44,
      width: 44,
      decoration: BoxDecoration(
        gradient: active && p.isDark ? p.brandGradient : null,
        color: !active
            ? p.muted.withValues(alpha: 0.25)
            : (p.isDark ? null : p.primary),
        borderRadius: BorderRadius.circular(p.controlRadius),
        border: p.isDark
            ? null
            : Border.all(color: p.border, width: p.borderWidth),
        boxShadow: active ? p.smallShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(p.controlRadius),
          onTap: active ? onPressed : null,
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: p.isDark ? p.primary : p.onPrimary,
                    ),
                  )
                : Icon(
                    Icons.arrow_upward_rounded,
                    size: 20,
                    color: active ? p.onPrimary : p.muted,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Parses markdown prose + fenced code blocks (```lang ... ```) and renders them
/// with clean typography and syntax-highlighted dark code containers.
class _ChatFormattedContent extends StatelessWidget {
  const _ChatFormattedContent({
    required this.rawText,
    required this.textColor,
    required this.isOnCoralLight,
    this.onApplyCode,
  });

  final String rawText;
  final Color textColor;
  final bool isOnCoralLight;
  final ValueChanged<String>? onApplyCode;

  @override
  Widget build(BuildContext context) {
    final segments = _splitFencedCode(rawText);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < segments.length; i++) ...[
          if (segments[i].isCode)
            Padding(
              padding: EdgeInsets.only(
                top: i == 0 ? 0 : 8,
                bottom: i == segments.length - 1 ? 0 : 8,
              ),
              child: AiChatCodeBlock(
                language: segments[i].language,
                code: segments[i].content,
                onApplyCode: onApplyCode,
              ),
            )
          else if (segments[i].content.trim().isNotEmpty)
            _RichProseText(
              rawText: segments[i].content.trim(),
              textColor: textColor,
              isOnCoralLight: isOnCoralLight,
            ),
        ],
      ],
    );
  }

  List<({bool isCode, String language, String content})> _splitFencedCode(
    String input,
  ) {
    final fenceRegex = RegExp(r'```([a-zA-Z0-9_+-]*)\n?([\s\S]*?)```');
    final results = <({bool isCode, String language, String content})>[];
    var lastEnd = 0;

    for (final match in fenceRegex.allMatches(input)) {
      if (match.start > lastEnd) {
        results.add((
          isCode: false,
          language: '',
          content: input.substring(lastEnd, match.start),
        ));
      }
      final lang = (match.group(1) ?? '').trim();
      final code = (match.group(2) ?? '').trimRight();
      if (code.isNotEmpty) {
        results.add((
          isCode: true,
          language: lang.isEmpty ? 'code' : lang,
          content: code,
        ));
      }
      lastEnd = match.end;
    }

    if (lastEnd < input.length) {
      results.add((
        isCode: false,
        language: '',
        content: input.substring(lastEnd),
      ));
    }

    if (results.isEmpty) {
      results.add((isCode: false, language: '', content: input));
    }
    return results;
  }
}

class _RichProseText extends StatelessWidget {
  const _RichProseText({
    required this.rawText,
    required this.textColor,
    required this.isOnCoralLight,
  });

  final String rawText;
  final Color textColor;
  final bool isOnCoralLight;

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    final baseStyle = TextStyle(
      fontFamily: AppTheme.uiFont,
      fontSize: 13.5,
      color: textColor,
      height: 1.48,
    );
    final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.w700);
    final inlineCodeStyle = AppTheme.codeStyle(
      fontSize: 12.5,
      color: isOnCoralLight
          ? AppColors.text
          : (p.isDark ? p.primary : AppColors.text),
      fontWeight: FontWeight.w600,
      height: 1.35,
    ).copyWith(
      backgroundColor: isOnCoralLight
          ? AppColors.background.withValues(alpha: 0.75)
          : p.track,
    );

    final tokenPattern = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`');
    final spans = <InlineSpan>[];
    var lastEnd = 0;

    for (final match in tokenPattern.allMatches(rawText)) {
      if (match.start > lastEnd) {
        final plain = rawText.substring(lastEnd, match.start).replaceAll('*', '');
        if (plain.isNotEmpty) {
          spans.add(TextSpan(text: plain, style: baseStyle));
        }
      }
      if (match.group(1) != null) {
        final boldText = match.group(1)!.replaceAll('*', '');
        spans.add(TextSpan(text: boldText, style: boldStyle));
      } else if (match.group(2) != null) {
        spans.add(
          TextSpan(
            text: ' ${match.group(2)!} ',
            style: inlineCodeStyle,
          ),
        );
      }
      lastEnd = match.end;
    }

    if (lastEnd < rawText.length) {
      final tail = rawText.substring(lastEnd).replaceAll('*', '');
      if (tail.isNotEmpty) {
        spans.add(TextSpan(text: tail, style: baseStyle));
      }
    }

    if (spans.isEmpty) {
      return SelectableText(rawText.replaceAll('*', ''), style: baseStyle);
    }
    return SelectableText.rich(TextSpan(children: spans));
  }
}

/// Syntax-highlighted code block inside chat messages, visually unified with
/// `AcademyCodeBlock` (`#090D16` terminal surface, `#111827` header, JetBrainsMono).
class AiChatCodeBlock extends StatelessWidget {
  const AiChatCodeBlock({
    super.key,
    required this.language,
    required this.code,
    this.onApplyCode,
  });

  final String language;
  final String code;
  final ValueChanged<String>? onApplyCode;

  @override
  Widget build(BuildContext context) {
    final p = AiChatPalette.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF090D16),
        borderRadius: BorderRadius.circular(p.isDark ? 12 : 6),
        border: Border.all(
          color: p.isDark ? AppDarkColors.border : AppColors.border,
          width: p.isDark ? 1 : 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(p.isDark ? 11 : 4),
              ),
              border: const Border(
                bottom: BorderSide(color: AppDarkColors.border),
              ),
            ),
            child: Row(
              children: [
                Text(
                  language.toUpperCase(),
                  style: AppTheme.codeStyle(
                    fontSize: 10.5,
                    color: AppDarkColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                InkWell(
                  borderRadius: BorderRadius.circular(4),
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
                          size: 13,
                          color: AppDarkColors.muted,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Copy',
                          style: TextStyle(
                            fontFamily: AppTheme.uiFont,
                            fontSize: 11,
                            color: AppDarkColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (onApplyCode != null) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => onApplyCode!(code),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppDarkColors.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.input_rounded,
                            size: 13,
                            color: AppDarkColors.accent,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Use Code',
                            style: TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 11,
                              color: AppDarkColors.accent,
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
            padding: const EdgeInsets.all(12),
            child: SelectableText.rich(
              _highlightCode(code),
              style: AppTheme.codeStyle(
                fontSize: 12.5,
                color: const Color(0xFFE2E8F0),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _highlightCode(String src) {
    final keywords = RegExp(
      r'\b(const|let|var|final|void|return|async|await|import|export|from|function|class|extends|implements|if|else|switch|case|default|for|in|of|try|catch|throw|new|required|override|def|print|StatelessWidget|StatefulWidget|Widget|BuildContext|Scaffold|MaterialApp|Text|Container|Column|Row|Stack|ElevatedButton)\b',
    );
    final strings = RegExp(r'''('[^']*'|"[^"]*"|`[^`]*`)''');
    final comments =
        RegExp(r'(//.*$|#.*$|/\*[\s\S]*?\*/|<!--[\s\S]*?-->)', multiLine: true);

    final spans = <TextSpan>[];
    final matches = <_CodeToken>[];

    for (final m in comments.allMatches(src)) {
      matches.add(_CodeToken(m.start, m.end, const Color(0xFF64748B)));
    }
    for (final m in strings.allMatches(src)) {
      matches.add(_CodeToken(m.start, m.end, const Color(0xFF86EFAC)));
    }
    for (final m in keywords.allMatches(src)) {
      matches.add(_CodeToken(m.start, m.end, const Color(0xFF7DD3FC)));
    }

    matches.sort((a, b) => a.start.compareTo(b.start));

    var cursor = 0;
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

class _CodeToken {
  const _CodeToken(this.start, this.end, this.color);
  final int start;
  final int end;
  final Color color;
}
