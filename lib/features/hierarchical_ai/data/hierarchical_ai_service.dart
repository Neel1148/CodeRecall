import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/state/auth_state.dart';
import '../models/hierarchy_models.dart';

final hierarchicalAiServiceProvider = Provider<HierarchicalAiService>((ref) {
  return HierarchicalAiService(ref);
});

class HierarchicalAiService {
  const HierarchicalAiService(this._ref);

  final Ref _ref;

  ({String baseUrl, String token})? _authInfo() {
    final auth = _ref.read(authProvider).value;
    if (auth == null || !auth.isSignedIn || auth.token == null) return null;
    return (baseUrl: auth.baseUrl, token: auth.token!);
  }

  Future<List<HierarchyLanguage>> fetchLanguages() async {
    final info = _authInfo();
    if (info == null) return const [];
    final res = await _ref.read(apiClientProvider).request(
          method: 'GET',
          baseUrl: info.baseUrl,
          path: '/api/hierarchy/languages',
          token: info.token,
        );
    return (res['languages'] as List<dynamic>? ?? [])
        .map((e) => HierarchyLanguage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> fetchLanguageTree(String languageId) async {
    final info = _authInfo();
    if (info == null) return const {};
    return _ref.read(apiClientProvider).request(
          method: 'GET',
          baseUrl: info.baseUrl,
          path: '/api/hierarchy/tree/$languageId',
          token: info.token,
        );
  }

  Future<Map<String, dynamic>> fetchProgress(String languageId) async {
    final info = _authInfo();
    if (info == null) return const {};
    return _ref.read(apiClientProvider).request(
          method: 'GET',
          baseUrl: info.baseUrl,
          path: '/api/hierarchy/progress?language=$languageId',
          token: info.token,
        );
  }

  Future<TeachPlan> teach({
    required String query,
    required String language,
    String? conceptId,
  }) async {
    final info = _authInfo();
    if (info == null) {
      throw StateError('Sign in on Profile to use the Hierarchical AI Tutor.');
    }
    final res = await _ref.read(apiClientProvider).request(
          method: 'POST',
          baseUrl: info.baseUrl,
          path: '/api/hierarchy/teach',
          token: info.token,
          body: {
            'query': query,
            'language': language,
            if (conceptId != null) 'conceptId': conceptId,
          },
        );
    return TeachPlan.fromJson(res);
  }

  Future<PracticeEvaluationResult> submitPractice({
    required String conceptId,
    required String submittedAnswer,
  }) async {
    final info = _authInfo();
    if (info == null) {
      throw StateError('Sign in on Profile to submit practice answers.');
    }
    final res = await _ref.read(apiClientProvider).request(
          method: 'POST',
          baseUrl: info.baseUrl,
          path: '/api/hierarchy/practice/submit',
          token: info.token,
          body: {
            'conceptId': conceptId,
            'submittedAnswer': submittedAnswer,
          },
        );
    return PracticeEvaluationResult.fromJson(res);
  }

  Future<Map<String, dynamic>> reportFeedback({
    required String question,
    required String aiResponse,
    required String errorCategory,
    required String language,
    String topic = '',
    String candidateCorrection = '',
  }) async {
    final info = _authInfo();
    if (info == null) {
      throw StateError('Sign in on Profile to report AI feedback.');
    }
    return _ref.read(apiClientProvider).request(
          method: 'POST',
          baseUrl: info.baseUrl,
          path: '/ai/feedback/report',
          token: info.token,
          body: {
            'question': question,
            'aiResponse': aiResponse,
            'errorCategory': errorCategory,
            'language': language,
            'topic': topic,
            'candidateCorrection': candidateCorrection,
          },
        );
  }

  Future<Map<String, dynamic>> fetchTrainingStatus() async {
    final info = _authInfo();
    if (info == null) return const {};
    return _ref.read(apiClientProvider).request(
          method: 'GET',
          baseUrl: info.baseUrl,
          path: '/ai/training/status',
          token: info.token,
        );
  }

  Future<Map<String, dynamic>> triggerTrainingAction(String action) async {
    final info = _authInfo();
    if (info == null) {
      throw StateError('Sign in on Profile to control AI training.');
    }
    return _ref.read(apiClientProvider).request(
          method: 'POST',
          baseUrl: info.baseUrl,
          path: '/ai/training/$action',
          token: info.token,
          body: const {},
        );
  }

  Future<Map<String, dynamic>> switchModelVersion(String version) async {
    final info = _authInfo();
    if (info == null) {
      throw StateError('Sign in on Profile to switch AI model versions.');
    }
    return _ref.read(apiClientProvider).request(
          method: 'POST',
          baseUrl: info.baseUrl,
          path: '/ai/training/switch-version',
          token: info.token,
          body: {'version': version},
        );
  }
}
