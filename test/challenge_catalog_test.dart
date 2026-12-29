import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coderecall/core/theme/app_theme.dart';
import 'package:coderecall/features/recall/data/challenge_catalog.dart';
import 'package:coderecall/features/recall/presentation/result_screen.dart';
import 'package:coderecall/features/recall/state/recall_state.dart';
import 'package:coderecall/shared/models/challenge.dart';

void main() {
  test('Responsive Navbar challenge defines 5 deterministic checks', () {
    final challenge = ChallengeCatalog.byId('navbar');
    expect(challenge.title, 'Responsive Navigation Bar');
    expect(challenge.checks.length, 5);
    expect(challenge.referenceHtml.contains('<nav'), isTrue);
    expect(challenge.referenceCss.contains('@media'), isTrue);
    expect(challenge.referenceJs.contains('addEventListener'), isTrue);
  });

  testWidgets('ResultScreen displays check counts and code comparison', (
    WidgetTester tester,
  ) async {
    final challenge = ChallengeCatalog.responsiveNavbar;
    final submission = RecallSubmission(
      challenge: challenge,
      userHtml: '<nav><a href="#">Logo</a></nav>',
      userCss: '',
      userJs: '',
      results: [
        CheckResult(check: challenge.checks[0], passed: true),
        CheckResult(check: challenge.checks[1], passed: true),
        CheckResult(check: challenge.checks[2], passed: false),
        CheckResult(check: challenge.checks[3], passed: false),
        CheckResult(check: challenge.checks[4], passed: false),
      ],
    );

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(latestRecallSubmissionProvider.notifier)
        .setSubmission(submission);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ResultScreen(targetId: 'navbar'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 / 5 checks passed'), findsOneWidget);
    expect(find.text('YOUR CODE VS ORIGINAL'), findsOneWidget);
    expect(find.text('Contains a <nav> element'), findsOneWidget);
  });
}
