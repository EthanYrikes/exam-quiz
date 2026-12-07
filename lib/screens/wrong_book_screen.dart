import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../models/record.dart';
import '../models/review.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'quiz_screen.dart';

class WrongBookScreen extends StatefulWidget {
  const WrongBookScreen({super.key});

  @override
  State<WrongBookScreen> createState() => _WrongBookScreenState();
}

class _WrongBookScreenState extends State<WrongBookScreen> {
  int _tab = 0;
  QuestionType? _filter;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final all = _tab == 0 ? state.allWrongQuestions : state.favoriteQuestions;
    final list = _filter == null ? all : all.where((q) => q.type == _filter).toList();
    final active = _tab == 0
        ? (_filter == null ? state.wrongQuestions : state.wrongQuestions.where((q) => q.type == _filter).toList())
        : list;
    final empty = all.isEmpty;
    final canPractice = active.isNotEmpty;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x2, JSpace.x2, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_tab == 0 ? '错题' : '收藏', style: JText.h1.copyWith(fontSize: 30)),
                      const SizedBox(height: 6),
                      Text(
                        _tab == 0 ? '答对会拉长间隔，熟知才移出复习' : '标记过的题，集中温习',
                        style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.6),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 10),
                  child: SealMark(text: _tab == 0 ? '订' : '藏', size: 42, filled: false, angle: -0.05),
                ),
              ],
            ),
          ),
          const SizedBox(height: JSpace.x4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: JSpace.x5),
            child: Row(
              children: [
                _TabLabel(
                  label: '错题本',
                  count: state.wrongCount,
                  selected: _tab == 0,
                  onTap: () => setState(() {
                    _tab = 0;
                    _filter = null;
                  }),
                ),
                const SizedBox(width: JSpace.x5),
                _TabLabel(
                  label: '收藏夹',
                  count: state.favoriteCount,
                  selected: _tab == 1,
                  onTap: () => setState(() {
                    _tab = 1;
                    _filter = null;
                  }),
                ),
              ],
            ),
          ),
          const HairLine(),
          Padding(
            padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x3, JSpace.x2, JSpace.x2),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(label: '全部', selected: _filter == null, onTap: () => setState(() => _filter = null)),
                        const SizedBox(width: 6),
                        _FilterChip(
                          label: '单选',
                          selected: _filter == QuestionType.single,
                          onTap: () => setState(() => _filter = QuestionType.single),
                        ),
                        const SizedBox(width: 6),
                        _FilterChip(
                          label: '多选',
                          selected: _filter == QuestionType.multi,
                          onTap: () => setState(() => _filter = QuestionType.multi),
                        ),
                        const SizedBox(width: 6),
                        _FilterChip(
                          label: '判断',
                          selected: _filter == QuestionType.judge,
                          onTap: () => setState(() => _filter = QuestionType.judge),
                        ),
                      ],
                    ),
                  ),
                ),
                if (canPractice)
                  TextButton(
                    onPressed: () => _rePractice(context, active),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('重练全部', style: JText.sansStyle(size: 11.5, color: JColor.verm, letterSpacing: 0.8)),
                  ),
                if (!empty && _tab == 0)
                  BarAction(
                    icon: Icons.delete_outline_rounded,
                    tooltip: '清空错题列表',
                    onTap: () => _clear(context),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: _tab == 0 ? '净' : '藏',
                    title: _tab == 0 ? (empty ? '错题本还是空的' : '此题型暂无错题') : (empty ? '还没有收藏' : '此题型暂无收藏'),
                    message: _tab == 0
                        ? (empty ? '做错的题会自动收进来。\n先去做几道题吧。' : '换一个题型看看。')
                        : (empty ? '读题时点右上角的书签，\n把值得回看的题留下来。' : '换一个题型看看。'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x2, JSpace.x5, JSpace.x8),
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final q = list[i];
                      final record = state.recordOf(q);
                      final status = _tab == 0 ? record.status(DateTime.now()) : MemoryStatus.suspended;
                      final color = _tab == 0
                          ? switch (status) {
                              MemoryStatus.due => JColor.verm,
                              MemoryStatus.consolidating => JColor.gold,
                              MemoryStatus.mastered => JColor.bamboo,
                              MemoryStatus.suspended => JColor.ink3,
                              MemoryStatus.fresh => JColor.ink3,
                            }
                          : JColor.gold;
                      final label = _tab == 0 ? status.label : '已收藏';
                      return _QuestionRow(
                        question: q,
                        statusLabel: label,
                        statusColor: color,
                        dueLabel: _tab == 0 ? _dueLabel(record) : null,
                        memory: _tab == 0 && status != MemoryStatus.suspended ? record.memoryStrength : null,
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => QuizScreen(questions: [q], title: '题目回顾', review: true),
                        )),
                        onAction: () {
                          if (_tab == 0) {
                            final suspend = !record.suspended;
                            state.setSuspended(q, suspend);
                            showJidiToast(context, suspend ? '已标为熟知，不再安排复习' : '已恢复复习');
                          } else {
                            state.toggleFavorite(q);
                            showJidiToast(context, '已取消收藏');
                          }
                        },
                        actionLabel: _tab == 0
                            ? (record.suspended ? '恢复' : '熟知')
                            : '取消收藏',
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _rePractice(BuildContext context, List<Question> list) {
    if (list.isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(
        questions: List.of(list),
        title: _tab == 0 ? '错题重练' : '收藏重练',
      ),
    ));
  }

  String _dueLabel(QuestionRecord record) {
    if (record.suspended) return '不再安排复习';
    if (record.dueAt == null) return '尚未安排';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = record.dueAt!;
    final dueDay = DateTime(due.year, due.month, due.day);
    final diff = dueDay.difference(today).inDays;
    if (diff < 0) return '已到期';
    if (diff == 0) return '今天复习';
    if (diff == 1) return '明天复习';
    return '${due.month} 月 ${due.day} 日复习';
  }

  Future<void> _clear(BuildContext context) async {
    final ok = await showJidiConfirm(
      context,
      title: '清空错题列表？',
      message: '只清空列表，不会改变记忆计划；已经安排好的复习仍会继续。',
      confirmLabel: '清空',
      danger: true,
    );
    if (ok && context.mounted) {
      AppScope.read(context).clearWrongBook();
      showJidiToast(context, '错题列表已清空');
    }
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.only(bottom: 9),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: selected ? JColor.verm : Colors.transparent, width: 2)),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: JText.serifStyle(
                size: 16,
                weight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? JColor.ink : JColor.ink3,
              ),
            ),
            const SizedBox(width: 5),
            Text('$count', style: JText.sansStyle(size: 11, color: selected ? JColor.verm : JColor.ink4)),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? JColor.ink : Colors.transparent,
          border: Border.all(color: selected ? JColor.ink : JColor.line),
          borderRadius: BorderRadius.circular(JRadius.xs),
        ),
        child: Text(
          label,
          style: JText.sansStyle(size: 11.5, color: selected ? JColor.paper : JColor.ink3, letterSpacing: 0.5),
        ),
      ),
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({
    required this.question,
    required this.statusLabel,
    required this.statusColor,
    required this.dueLabel,
    required this.memory,
    required this.onTap,
    required this.onAction,
    required this.actionLabel,
  });

  final Question question;
  final String statusLabel;
  final Color statusColor;
  final String? dueLabel;
  final double? memory;
  final VoidCallback onTap;
  final VoidCallback onAction;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x4, JSpace.x3, JSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TypeTag(type: question.type, dense: true),
              const SizedBox(width: JSpace.x2),
              PageTag(page: question.page),
              const Spacer(),
              Container(width: 5, height: 5, color: statusColor),
              const SizedBox(width: 4),
              Text(statusLabel, style: JText.sansStyle(size: 11, color: statusColor)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            question.stem,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: JText.serifStyle(size: 15, height: 1.68),
          ),
          if (memory != null) ...[
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(1),
              child: SizedBox(
                height: 2,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: JColor.line),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: memory!.clamp(0.0, 1.0),
                      child: ColoredBox(color: statusColor.withValues(alpha: 0.65)),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '正确答案 ${question.answerSymbol}',
                style: JText.sansStyle(size: 11, color: JColor.ink4, letterSpacing: 0.4),
              ),
              if (dueLabel != null) ...[
                const SizedBox(width: JSpace.x2),
                Text('· $dueLabel', style: JText.sansStyle(size: 10, color: JColor.ink4)),
              ],
              const Spacer(),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(actionLabel, style: JText.sansStyle(size: 11, color: JColor.ink3)),
              ),
              const Icon(Icons.chevron_right_rounded, size: 17, color: JColor.ink4),
            ],
          ),
        ],
      ),
    );
  }
}
