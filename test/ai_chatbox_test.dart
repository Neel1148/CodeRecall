import 'package:coderecall/core/network/api_client.dart';
import 'package:coderecall/core/theme/app_colors.dart';
import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/ai_mentor/presentation/ai_chat_screen.dart';
import 'package:coderecall/features/ai_mentor/presentation/ai_mentor_sheet.dart';
import 'package:coderecall/features/ai_mentor/presentation/widgets/ai_chatbox.dart';
import 'package:coderecall/features/auth/state/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemSessionStorage implements SessionStorage {
  _MemSessionStorage([this._state = const AuthState()]);
  AuthState _state;
  @override
  Future<AuthState> load() async => _state;
  @override
  Future<void> save(AuthState state) async => _state = state;
}

class _FakeAiApiClient extends ApiClient {
  @override
  Future<Map<String, dynamic>> request({
    required String method,
    required String baseUrl,
    required String path,
    String? token,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 150),
  }) async {
    if (path == '/ai/followup') {
      return {
        'answer':
            'Use `async` and `await` so Futures stay readable.\n\n```dart\nFuture<void> load() async {\n  await Future.delayed(Duration.zero);\n}\n```',
        'remaining': 14,
      };
    }
    if (path == '/ai/hint') {
      return {
        'level': body?['level'] ?? 'hint',
        'message': 'Check your **selector** specificity and flex alignment.',
        'remaining': 13,
      };
    }
    if (path == '/ai/analyze') {
      return {
        'summary': 'Uses semantic layout elements cleanly.',
        'concepts': ['Flexbox', 'Semantic HTML'],
        'questions': [
          {
            'question': 'Why use <nav>?',
            'answer': 'Improves accessibility for screen readers.',
          },
        ],
        'remaining': 12,
      };
    }
    throw UnimplementedError('$method $path');
  }
}

AuthState _signedInAuth() => const AuthState(
      token: 'tok-ai',
      user: AuthUser(
        id: 'u1',
        email: 'dev@coderecall.dev',
        name: 'Dev',
        onboarding: OnboardingProfile(),
      ),
    );

void main() {
  testWidgets(
    'AiChatPalette derives exact tokens from Light and Dark CodeRecall themes',
    (tester) async {
      late AiChatPalette lightPalette;
      late AiChatPalette darkPalette;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) {
              lightPalette = AiChatPalette.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(lightPalette.isDark, isFalse);
      expect(lightPalette.background, AppColors.background);
      expect(lightPalette.primary, AppColors.accent);
      expect(lightPalette.secondary, AppColors.secondary);
      expect(lightPalette.border, AppColors.border);
      expect(lightPalette.borderWidth, 2);
      expect(lightPalette.cardRadius, 6);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.modernDarkTheme,
          home: Builder(
            builder: (context) {
              darkPalette = AiChatPalette.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(darkPalette.isDark, isTrue);
      expect(darkPalette.background, AppDarkColors.background);
      expect(darkPalette.primary, AppDarkColors.accent);
      expect(darkPalette.secondary, AppDarkColors.secondary);
      expect(darkPalette.border, AppDarkColors.border);
      expect(darkPalette.borderWidth, 1);
      expect(darkPalette.cardRadius, 14);
    },
  );

  testWidgets(
    'AiChatScreen renders user/AI bubbles, fenced code blocks, and quick prompts in Dark theme',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeAiApiClient()),
            sessionStorageProvider.overrideWithValue(
              _MemSessionStorage(_signedInAuth()),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.modernDarkTheme,
            home: const AiChatScreen(
              initialTopic: 'Dart Futures',
              initialCode: 'void main() {}',
              initialLanguage: 'dart',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CodeRecall Coding Assistant'), findsOneWidget);
      expect(find.text('CODE CONTEXT'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('ai-chat-input')),
        'How does async/await work?',
      );
      await tester.tap(find.byKey(const Key('ai-chat-send-btn')));
      await tester.pumpAndSettle();

      expect(find.text('How does async/await work?'), findsOneWidget);
      expect(find.text('CODERECALL AI'), findsOneWidget);
      expect(find.text('DART'), findsWidgets);
      expect(find.text('14 left'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
    },
  );

  testWidgets(
    'showAiMentorSheet supports interactive follow-up chat in Light Neo-brutalism theme',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeAiApiClient()),
            sessionStorageProvider.overrideWithValue(
              _MemSessionStorage(_signedInAuth()),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showAiMentorSheet(
                      context,
                      topic: 'Navbar Flexbox',
                      code: '<nav></nav>',
                    ),
                    child: const Text('Open Mentor'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Mentor'));
      await tester.pumpAndSettle();

      expect(find.text('AI Mentor'), findsOneWidget);
      expect(find.text('13 left'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('mentor-chat-input')),
        'Why use flex?',
      );
      await tester.tap(find.byKey(const Key('mentor-chat-send-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Why use flex?'), findsOneWidget);
      expect(find.text('14 left'), findsOneWidget);
    },
  );
}
