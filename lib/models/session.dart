import 'question.dart';

class QuizAnswer {
  QuizAnswer({required this.selected, required this.correct});
  final Set<String> selected;
  final bool correct;

  bool has(String key) => selected.contains(key);
}

class ExamSession {
  ExamSession({
    required this.questions,
    required this.answers,
    required this.startedAt,
    required this.seconds,
    required this.title,
  });

  final List<Question> questions;
  final Map<String, QuizAnswer> answers;
  final DateTime startedAt;
  final int seconds;
  final String title;

  int get answeredCount => answers.length;
  int get correctCount => answers.values.where((a) => a.correct).length;
  double get accuracy => questions.isEmpty ? 0 : correctCount / questions.length;
  int get points => (accuracy * 100).round();

  Map<QuestionType, (int total, int correct)> get byType {
    final map = <QuestionType, (int, int)>{};
    for (final q in questions) {
      final prev = map[q.type] ?? (0, 0);
      final ok = answers[q.id]?.correct == true ? 1 : 0;
      map[q.type] = (prev.$1 + 1, prev.$2 + ok);
    }
    return map;
  }
}
