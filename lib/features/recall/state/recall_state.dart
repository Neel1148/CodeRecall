import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/challenge.dart';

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
