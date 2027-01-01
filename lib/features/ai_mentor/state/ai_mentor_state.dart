import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/state/auth_state.dart';

class AiHintResult {
  const AiHintResult({
    required this.level,
    required this.message,
    this.remaining,
  });

  final String level;
  final String message;
  final int? remaining;
}

class AiAnalysisResult {
  const AiAnalysisResult({
    required this.summary,
    required this.concepts,
    required this.questions,
    this.remaining,
  });

  final String summary;
  final List<String> concepts;
  final List<({String question, String answer})> questions;
  final int? remaining;
}

final aiMentorServiceProvider = Provider<AiMentorService>((ref) {
  return AiMentorService(ref);
});

class AiMentorService {
  const AiMentorService(this._ref);

  final Ref _ref;

  Future<AiHintResult> requestHint({
    required String level,
    required String topic,
    required String code,
    bool confirmSolution = false,
  }) async {
    final auth =
        _ref.read(authProvider).value ?? await _ref.read(authProvider.future);
    if (auth == null || !auth.isSignedIn || auth.token == null) {
      return const AiHintResult(
        level: 'hint',
        message:
            'Sign in on Profile to use the CodeRecall AI Mentor. Offline lessons and deterministic checks still work without AI.',
      );
    }

    final res = await _ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: auth.baseUrl,
      path: '/ai/hint',
      token: auth.token,
      body: {
        'level': level,
        'topic': topic,
        'code': code,
        'confirmSolution': confirmSolution,
      },
    );

    return AiHintResult(
      level: (res['level'] as String?) ?? level,
      message: (res['message'] as String?) ?? '',
      remaining: res['remaining'] as int?,
    );
  }

  Future<AiAnalysisResult> analyzeCode({
    required String code,
    required String language,
  }) async {
    final auth =
        _ref.read(authProvider).value ?? await _ref.read(authProvider.future);
    if (auth == null || !auth.isSignedIn || auth.token == null) {
      return const AiAnalysisResult(
        summary: 'Sign in on Profile to analyze code with CodeRecall AI.',
        concepts: [],
        questions: [],
      );
    }

    final res = await _ref.read(apiClientProvider).request(
      method: 'POST',
      baseUrl: auth.baseUrl,
      path: '/ai/analyze',
      token: auth.token,
      body: {'code': code, 'language': language},
    );

    final rawConcepts = (res['concepts'] as List<dynamic>?) ?? const [];
    final rawQuestions = (res['questions'] as List<dynamic>?) ?? const [];

    return AiAnalysisResult(
      summary: (res['summary'] as String?) ?? '',
      concepts: rawConcepts.map((e) => e.toString()).toList(),
      questions: rawQuestions.map((q) {
        final m = q as Map<String, dynamic>;
        return (
          question: (m['question'] as String?) ?? '',
          answer: (m['answer'] as String?) ?? '',
        );
      }).toList(),
      remaining: res['remaining'] as int?,
    );
  }
}
