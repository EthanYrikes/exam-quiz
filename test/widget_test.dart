import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jidi_app/core/theme.dart';
import 'package:jidi_app/core/tokens.dart';
import 'package:jidi_app/models/question.dart';
import 'package:jidi_app/widgets/option_tile.dart';
import 'package:jidi_app/widgets/seal.dart';

void main() {
  testWidgets('option tile renders and responds', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      theme: JTheme.light,
      home: Scaffold(
        body: OptionTile(
          option: const QuestionOption(key: 'B', text: '中华民族伟大复兴'),
          state: OptionState.normal,
          onTap: () => tapped = true,
        ),
      ),
    ));
    expect(find.text('B'), findsOneWidget);
    expect(find.text('中华民族伟大复兴'), findsOneWidget);
    await tester.tap(find.text('中华民族伟大复兴'));
    expect(tapped, isTrue);
  });

  testWidgets('seal renders two characters', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: SealMark(text: '及第', size: 60))),
    ));
    expect(find.text('及第'), findsOneWidget);
  });

  test('single choice answer is order independent', () {
    final q = Question(
      id: 'S001',
      type: QuestionType.single,
      no: 1,
      stem: '测试',
      options: const [
        QuestionOption(key: 'A', text: '甲'),
        QuestionOption(key: 'B', text: '乙'),
      ],
      answer: 'B',
    );
    expect(q.answerKeys, 'B');
    expect(q.isCorrect({'B'}), isTrue);
    expect(q.isCorrect({'A'}), isFalse);
  });

  test('multi choice requires exact set', () {
    final q = Question(
      id: 'M001',
      type: QuestionType.multi,
      no: 1,
      stem: '测试',
      options: const [
        QuestionOption(key: 'A', text: '甲'),
        QuestionOption(key: 'B', text: '乙'),
        QuestionOption(key: 'C', text: '丙'),
      ],
      answer: 'AC',
    );
    expect(q.answerKeys, 'AC');
    expect(q.isCorrect({'C', 'A'}), isTrue);
    expect(q.isCorrect({'A'}), isFalse);
    expect(q.isCorrect({'A', 'B', 'C'}), isFalse);
  });

  test('judge maps tick to option A', () {
    final q = Question(
      id: 'J001',
      type: QuestionType.judge,
      no: 1,
      stem: '测试',
      options: const [],
      answer: '√',
    );
    expect(q.effectiveOptions.length, 2);
    expect(q.answerKeys, 'A');
    expect(q.answerText, contains('正确'));
  });

  test('color tokens keep ink on paper readable', () {
    expect(JColor.paper.computeLuminance(), greaterThan(JColor.ink.computeLuminance()));
  });
}
