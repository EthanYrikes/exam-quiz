import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'quiz_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  String _query = '';

  static const _suggestions = ['中国式现代化', '两个结合', '全过程人民民主', '自我革命', '共同富裕', '高质量发展'];

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final results = state.repo.search(_query);
    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(JSpace.x2, JSpace.x2, JSpace.x5, JSpace.x2),
                child: Row(
                  children: [
                    BarAction(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                    Expanded(
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: JColor.paperCard,
                          border: Border.all(color: JColor.lineStrong),
                          borderRadius: BorderRadius.circular(JRadius.xs),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, size: 18, color: JColor.ink3),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _controller,
                                focusNode: _focus,
                                autofocus: true,
                                style: JText.sansStyle(size: 14, color: JColor.ink),
                                cursorColor: JColor.verm,
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: '搜索题干或选项',
                                  hintStyle: JText.sansStyle(size: 13, color: JColor.ink4),
                                ),
                                onChanged: (v) => setState(() => _query = v),
                              ),
                            ),
                            if (_query.isNotEmpty)
                              Pressable(
                                onTap: () {
                                  _controller.clear();
                                  setState(() => _query = '');
                                  _focus.requestFocus();
                                },
                                child: const Icon(Icons.close_rounded, size: 16, color: JColor.ink4),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _query.trim().isEmpty ? _buildHints(context) : _buildResults(context, results),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHints(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x7, JSpace.x5, JSpace.x8),
      children: [
        Center(
          child: Column(
            children: [
              const SealMark(text: '寻', size: 54, filled: false, angle: 0.04),
              const SizedBox(height: JSpace.x4),
              Text('在 ${AppScope.read(context).questions.length} 题中查找', style: JText.h3.copyWith(fontSize: 17)),
              const SizedBox(height: 4),
              Text('输入关键词，题干与选项都会参与匹配', style: JText.sansStyle(size: 11, color: JColor.ink3)),
            ],
          ),
        ),
        const SizedBox(height: JSpace.x7),
        Text('可以试试', style: JText.sansStyle(size: 11.5, color: JColor.ink4, letterSpacing: 2)),
        const SizedBox(height: JSpace.x3),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestions.map((s) {
            return Pressable(
              onTap: () {
                _controller.text = s;
                _controller.selection = TextSelection.collapsed(offset: s.length);
                setState(() => _query = s);
                _focus.unfocus();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: JColor.paperCard,
                  border: Border.all(color: JColor.line),
                  borderRadius: BorderRadius.circular(JRadius.xs),
                ),
                child: Text(s, style: JText.serifStyle(size: 12.5, color: JColor.ink2)),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildResults(BuildContext context, List<Question> results) {
    if (results.isEmpty) {
      return const EmptyState(
        icon: '无',
        title: '没有找到相关题目',
        message: '换一个更短的关键词试试，\n例如「现代化」「人民」「改革」。',
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(JSpace.x5, 2, JSpace.x5, JSpace.x2),
          child: Row(
            children: [
              Text('找到 ${results.length} 题', style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.8)),
              const Spacer(),
              Text('点击查看答案', style: JText.sansStyle(size: 11, color: JColor.ink4)),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(JSpace.x5, 0, JSpace.x5, JSpace.x8),
            itemCount: results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 9),
            itemBuilder: (context, i) {
              final q = results[i];
              return PaperCard(
                padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x4, JSpace.x3, JSpace.x3),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => QuizScreen(questions: [q], title: '题目回顾', review: true),
                )),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TypeTag(type: q.type, dense: true),
                        const SizedBox(width: JSpace.x2),
                        PageTag(page: q.page),
                        const Spacer(),
                        Text('答案 ${q.answerSymbol}', style: JText.sansStyle(size: 11.5, color: JColor.ink4)),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right_rounded, size: 16, color: JColor.ink4),
                      ],
                    ),
                    const SizedBox(height: 9),
                    _Highlight(text: q.stem, query: _query.trim(), style: JText.serifStyle(size: 14.5, height: 1.65)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Highlight extends StatelessWidget {
  const _Highlight({required this.text, required this.query, required this.style});
  final String text;
  final String query;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return Text(text, maxLines: 3, overflow: TextOverflow.ellipsis, style: style);
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;
    while (true) {
      final idx = lower.indexOf(q, start);
      if (idx < 0) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (idx > start) spans.add(TextSpan(text: text.substring(start, idx)));
      spans.add(TextSpan(
        text: text.substring(idx, idx + query.length),
        style: style.copyWith(color: JColor.verm, fontWeight: FontWeight.w600),
      ));
      start = idx + query.length;
    }
    return Text.rich(
      TextSpan(children: spans, style: style),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }
}
