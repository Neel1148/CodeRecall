class LessonRecallCheck {
  const LessonRecallCheck({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.trackId,
    required this.trackTitle,
    required this.category, // 'flutter' | 'mern'
    required this.title,
    required this.explanation,
    required this.example,
    required this.exercise,
    required this.recallCheck,
  });

  final String id;
  final String trackId;
  final String trackTitle;
  final String category;
  final String title;
  final String explanation;
  final String example;
  final String exercise;
  final LessonRecallCheck recallCheck;
}
