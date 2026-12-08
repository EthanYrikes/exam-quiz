import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/book.dart';
import '../models/explanation.dart';
import '../models/question.dart';

class QuestionRepository {
  QuestionRepository(this.book);

  final Book book;
  List<Question> _questions = const [];
  Map<String, QuestionExplanation> _explanations = const {};

  List<Question> get all => _questions;

  QuestionExplanation? explanationOf(String? id) => id == null ? null : _explanations[id];

  Future<void> load() async {
    final raw = await rootBundle.loadString(book.assetPath);
    final list = jsonDecode(raw) as List<dynamic>;
    final parsed = <Question>[];
    final counters = <QuestionType, int>{};
    for (var i = 0; i < list.length; i++) {
      final map = Map<String, dynamic>.from(list[i] as Map);
      final type = QuestionTypeX.parse(map['type'] as String? ?? 'single');
      counters[type] = (counters[type] ?? 0) + 1;
      map['id'] = (map['id'] as String?)?.trim().isNotEmpty == true
          ? map['id'] as String
          : '${type.code[0].toUpperCase()}${counters[type].toString().padLeft(3, '0')}';
      parsed.add(Question.fromJson(map));
    }
    const order = {QuestionType.single: 0, QuestionType.multi: 1, QuestionType.judge: 2};
    parsed.sort((a, b) {
      final t = order[a.type]!.compareTo(order[b.type]!);
      return t != 0 ? t : a.no.compareTo(b.no);
    });
    _questions = List.unmodifiable(parsed);
    await _loadExplanations();
  }

  Future<void> _loadExplanations() async {
    if (book.explanationAsset.isEmpty) {
      _explanations = const {};
      return;
    }
    try {
      final raw = await rootBundle.loadString(book.explanationAsset);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final items = decoded['items'] as Map<String, dynamic>? ?? const {};
      _explanations = items.map(
        (id, value) => MapEntry(
          id,
          QuestionExplanation.fromJson(id, Map<String, dynamic>.from(value as Map)),
        ),
      );
    } catch (_) {
      // 解析是可选内容：缺失或格式错误时，不影响刷题主流程。
      _explanations = const {};
    }
  }

  Question? byId(String? id) {
    if (id == null) return null;
    for (final q in _questions) {
      if (q.id == id) return q;
    }
    return null;
  }

  List<Question> ofType(QuestionType? type) =>
      type == null ? List.of(_questions) : _questions.where((q) => q.type == type).toList();

  List<Question> search(String keyword) {
    final k = keyword.trim();
    if (k.isEmpty) return const [];
    final lower = k.toLowerCase();
    return _questions.where((q) => q.searchText.toLowerCase().contains(lower)).toList();
  }
}
