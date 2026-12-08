/// 一个选项（或判断题干）的教材辨析。
class OptionExplanation {
  const OptionExplanation({
    required this.verdict,
    required this.tag,
    required this.text,
  });

  /// correct / wrong
  final String verdict;
  final String tag;
  final String text;

  bool get isCorrect => verdict == 'correct';

  factory OptionExplanation.fromJson(Map<String, dynamic> json) => OptionExplanation(
        verdict: json['verdict'] as String? ?? 'wrong',
        tag: json['tag'] as String? ?? '',
        text: json['text'] as String? ?? '',
      );
}

/// 一道题的教材辨析。只有录入了解析的题才会有这个对象。
class QuestionExplanation {
  const QuestionExplanation({
    required this.questionId,
    required this.answer,
    required this.summary,
    required this.options,
    required this.judge,
    required this.examPoint,
    required this.sourcePage,
    required this.status,
  });

  final String questionId;
  final String answer;
  final String summary;
  final Map<String, OptionExplanation> options;
  final OptionExplanation? judge;
  final String examPoint;
  final String sourcePage;
  final String status;

  bool get isVerified => status == 'verified';

  factory QuestionExplanation.fromJson(String id, Map<String, dynamic> json) {
    final rawOptions = json['options'] as Map<String, dynamic>? ?? const {};
    final rawJudge = json['judge'] as Map<String, dynamic>?;
    return QuestionExplanation(
      questionId: id,
      answer: json['answer'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      options: rawOptions.map(
        (key, value) => MapEntry(
          key,
          OptionExplanation.fromJson(Map<String, dynamic>.from(value as Map)),
        ),
      ),
      judge: rawJudge == null ? null : OptionExplanation.fromJson(rawJudge),
      examPoint: json['examPoint'] as String? ?? '',
      sourcePage: json['sourcePage'] as String? ?? '',
      status: json['status'] as String? ?? 'draft',
    );
  }
}
