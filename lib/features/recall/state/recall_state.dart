import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/challenge.dart';
import '../data/challenge_catalog.dart';
import '../data/custom_challenge_repository.dart';

final customChallengeRepositoryProvider = Provider<CustomChallengeRepository>((
  ref,
) {
  return const CustomChallengeRepository();
});

/// Holds user-created Recall challenges generated from saved projects.
final customChallengesProvider =
    AsyncNotifierProvider<CustomChallengesNotifier, List<Challenge>>(
      CustomChallengesNotifier.new,
    );

class CustomChallengesNotifier extends AsyncNotifier<List<Challenge>> {
  @override
  Future<List<Challenge>> build() async {
    return ref.read(customChallengeRepositoryProvider).loadAll();
  }

  Future<void> saveChallenge(Challenge challenge) async {
    await ref.read(customChallengeRepositoryProvider).save(challenge);
    final current = state.value ?? const <Challenge>[];
    state = AsyncData([
      challenge,
      ...current.where((c) => c.id != challenge.id),
    ]);
  }
}

/// Combined list of built-in and custom Recall challenges.
final allChallengesProvider = Provider<List<Challenge>>((ref) {
  final custom = ref.watch(customChallengesProvider).value ?? const [];
  return [...ChallengeCatalog.all, ...custom];
});

/// Holds the most recent Recall submission so ResultScreen can display it.
final latestRecallSubmissionProvider =
    NotifierProvider<LatestRecallSubmissionNotifier, RecallSubmission?>(
      LatestRecallSubmissionNotifier.new,
    );

class LatestRecallSubmissionNotifier extends Notifier<RecallSubmission?> {
  @override
  RecallSubmission? build() => null;

  void setSubmission(RecallSubmission submission) {
    state = submission;
  }
}
