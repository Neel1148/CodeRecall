import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/academy_models.dart';
import '../state/academy_state.dart';
import 'widgets/academy_widgets.dart';

/// G. Quiz Screen: 4-option MCQs, Previous/Next navigation, Submit Quiz,
/// score calculation, and final result screen with detailed explanations.
class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _currentIndex = 0;
  final Map<int, int> _answers = {};
  bool _submitted = false;

  Future<void> _submitQuiz(AcademyLesson lesson) async {
    final questions = lesson.quiz;
    int score = 0;
    final answerList = <int>[];
    for (var i = 0; i < questions.length; i++) {
      final sel = _answers[i] ?? -1;
      answerList.add(sel);
      if (sel == questions[i].correctIndex) score++;
    }
    final total = questions.length;
    final passed = total > 0 && ((score / total) * 100).round() >= 70;

    await ref.read(academyProgressProvider.notifier).submitQuiz(
          quizId: lesson.quizId,
          lessonId: lesson.id,
          courseId: lesson.courseId,
          answers: answerList,
          score: score,
          total: total,
          passed: passed,
        );
    setState(() => _submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    final p = AcademyPalette.of(context);
    final coursesAsync = ref.watch(academyCoursesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Lesson Quiz')),
      body: coursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (courses) {
          final lesson = courses
              .expand((c) => c.allLessons)
              .firstWhere(
                (l) => l.id == widget.lessonId,
                orElse: () => courses.first.allLessons.first,
              );
          final questions = lesson.quiz;
          if (questions.isEmpty) {
            return const Center(child: Text('No quiz available for this lesson.'));
          }

          if (_submitted) {
            int score = 0;
            for (var i = 0; i < questions.length; i++) {
              if (_answers[i] == questions[i].correctIndex) score++;
            }
            final percent = ((score / questions.length) * 100).round();
            final passed = percent >= 70;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AcademyCard(
                  borderColor: passed ? p.success : p.warning,
                  child: Column(
                    children: [
                      Icon(
                        passed ? Icons.emoji_events_rounded : Icons.refresh_rounded,
                        size: 44,
                        color: passed ? p.success : p.warning,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        passed ? 'Quiz Passed! (+25 XP)' : 'Keep Practicing',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Score: $score / ${questions.length} ($percent%)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: passed ? p.success : p.warning,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(questions.length, (i) {
                  final q = questions[i];
                  final sel = _answers[i] ?? -1;
                  final isCorrect = sel == q.correctIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AcademyCard(
                      borderColor: isCorrect ? p.success : p.error,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Q${i + 1}: ${q.question}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Your answer: ${sel >= 0 && sel < q.options.length ? q.options[sel] : 'Not answered'}',
                            style: TextStyle(
                              fontSize: 13,
                              color: isCorrect ? p.success : p.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (!isCorrect)
                            Text(
                              'Correct: ${q.options[q.correctIndex]}',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          const SizedBox(height: 6),
                          Text(
                            q.explanation,
                            style: TextStyle(fontSize: 12.5, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _submitted = false;
                      _currentIndex = 0;
                      _answers.clear();
                    });
                  },
                  child: const Text('Retake Quiz'),
                ),
              ],
            );
          }

          final q = questions[_currentIndex];
          final selected = _answers[_currentIndex];

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Question ${_currentIndex + 1} of ${questions.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (_currentIndex + 1) / questions.length,
                    minHeight: 6,
                    backgroundColor: p.track,
                    valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  q.question,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(q.options.length, (optIdx) {
                  final isSel = selected == optIdx;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AcademyCard(
                      borderColor: isSel ? p.accent : p.border,
                      onTap: () => setState(() => _answers[_currentIndex] = optIdx),
                      child: Row(
                        children: [
                          Icon(
                            isSel
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: isSel ? p.accent : p.muted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              q.options[optIdx],
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight:
                                    isSel ? FontWeight.w700 : FontWeight.w500,
                                color: p.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _currentIndex > 0
                            ? () => setState(() => _currentIndex--)
                            : null,
                        child: const Text('Previous'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _currentIndex < questions.length - 1
                          ? ElevatedButton(
                              onPressed: () => setState(() => _currentIndex++),
                              child: const Text('Next'),
                            )
                          : ElevatedButton(
                              onPressed: () => _submitQuiz(lesson),
                              child: const Text('Submit Quiz'),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
