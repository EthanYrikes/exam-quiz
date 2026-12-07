import 'package:flutter/foundation.dart';

enum QuestionType { single, multi, judge }

extension QuestionTypeX on QuestionType {
  String get label => switch (this) {
        QuestionType.single => '单选题',
        QuestionType.multi => '多选题',
        QuestionType.judge => '判断题',
      };

  String get shortLabel => switch (this) {
        QuestionType.single => '单选',
        QuestionType.multi => '多选',
        QuestionType.judge => '判断',
      };

  String get code => switch (this) {
        QuestionType.single => 'single',
        QuestionType.multi => 'multi',
        QuestionType.judge => 'judge',
      };

  static QuestionType parse(String s) => switch (s) {
        'multi' => QuestionType.multi,
        'judge' => QuestionType.judge,
        _ => QuestionType.single,
      };
}

class QuestionOption {
  const QuestionOption({required this.key, required this.text});
  final String key;
  final String text;

  factory QuestionOption.fromJson(Map<String, dynamic> json) =>
      QuestionOption(key: json['key'] as String, text: (json['text'] as String).trim());
}

class Question {
  Question({
    required this.id,
    required this.type,
    required this.no,
    required this.stem,
    required this.options,
    required this.answer,
    this.page,
  });

  final String id;
  final QuestionType type;
  final int no;
  final String stem;
  final List<QuestionOption> options;
  /// 单选/多选: "ABD"; 判断: "√" / "×"
  final String answer;
  final String? page;

  String get typeLabel => type.label;
  String get typeShort => type.shortLabel;
  bool get isMulti => type == QuestionType.multi;
  bool get isJudge => type == QuestionType.judge;

  List<QuestionOption> get effectiveOptions {
    if (isJudge && options.isEmpty) {
      return const [
        QuestionOption(key: 'A', text: '正确'),
        QuestionOption(key: 'B', text: '错误'),
      ];
    }
    return options;
  }

  /// 统一成选项字母，判断题为 A(正确)/B(错误)
  String get answerKeys {
    if (isJudge) return answer.trim() == '√' ? 'A' : 'B';
    final chars = answer.toUpperCase().replaceAll(RegExp(r'[^A-H]'), '').split('');
    chars.sort();
    return chars.join();
  }

  List<String> get answerKeyList => answerKeys.split('');

  bool isCorrect(Set<String> selected) {
    if (selected.isEmpty) return false;
    final a = selected.toList()..sort();
    return a.join() == answerKeys;
  }

  /// 判断题用 √ / × 显示，避免出现 A/B 这种与题干不符的字母
  String get answerSymbol => isJudge ? (answerKeys == 'A' ? '√' : '×') : answerKeys;

  String get answerText {
    if (isJudge) return answerKeys == 'A' ? '正确' : '错误';
    return answerKeyList
        .map((k) => effectiveOptions.where((o) => o.key == k).map((o) => '${o.key}. ${o.text}').join())
        .where((e) => e.isNotEmpty)
        .join('  ');
  }

  /// 用于列表/搜索的纯文本
  String get searchText => '$stem ${effectiveOptions.map((e) => e.text).join(' ')}';

  factory Question.fromJson(Map<String, dynamic> json) {
    final options = (json['options'] as List<dynamic>? ?? [])
        .map((e) => QuestionOption.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final type = QuestionTypeX.parse(json['type'] as String);
    var stem = (json['stem'] as String)
        .trim()
        .replaceAll(RegExp(r'[（(]\s*[）)]'), '（　　）');
    if (type == QuestionType.judge) {
      // 判断题原文末尾的（√/×）是答题标记，不应显示成空格
      stem = stem.replaceAll('（　　）', '').replaceAll(RegExp(r'\s+$'), '').trim();
    }
    return Question(
      id: json['id'] as String,
      type: type,
      no: (json['no'] as num).toInt(),
      stem: stem,
      options: options,
      answer: (json['answer'] as String).trim(),
      page: json['page']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.code,
        'no': no,
        'stem': stem,
        'options': options.map((e) => {'key': e.key, 'text': e.text}).toList(),
        'answer': answer,
        'page': page,
      };

  @override
  bool operator ==(Object other) => other is Question && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

@immutable
class TypeStat {
  const TypeStat({required this.total, required this.attempted, required this.correct});
  final int total;
  final int attempted;
  final int correct;
  double get accuracy => attempted == 0 ? 0 : correct / attempted;
}
