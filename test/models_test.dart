import 'package:flutter_test/flutter_test.dart';
import 'package:jidi_app/models/record.dart';

void main() {
  test('persisted state round trips', () {
    final state = PersistedState(
      records: {
        'S001': QuestionRecord(
          attempts: 3,
          correct: 2,
          everWrong: true,
          lastCorrect: true,
          favorite: true,
          lastAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        ),
      },
      daily: {'2026-03-01': DailyStat(answered: 5, correct: 4)},
      exams: [
        ExamRecord(
          at: DateTime.fromMillisecondsSinceEpoch(1700000000000),
          total: 20,
          correct: 17,
          seconds: 600,
          title: '综合模考 · 20 题',
        ),
      ],
      lastQuestionId: 'S001',
    );
    final decoded = PersistedState.decode(state.encode());
    expect(decoded.records['S001']!.attempts, 3);
    expect(decoded.records['S001']!.favorite, isTrue);
    expect(decoded.daily['2026-03-01']!.answered, 5);
    expect(decoded.exams.first.points, 85);
    expect(decoded.lastQuestionId, 'S001');
  });

  test('record moves into wrong book only after a wrong answer', () {
    final r = QuestionRecord();
    r.apply(isCorrect: true, at: DateTime(2026, 3, 1));
    expect(r.wrongBook, isFalse);
    r.apply(isCorrect: false, at: DateTime(2026, 3, 2));
    expect(r.wrongBook, isTrue);
    r.mastered = true;
    expect(r.wrongBook, isFalse);
  });
}
