import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scale = state.data.settings.fontScale;
    final haptics = state.data.settings.haptics;
    final reviewTarget = state.data.settings.reviewTarget;
    final newTarget = state.data.settings.newTarget;

    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const JidiBar(title: '设置'),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x4, JSpace.x5, JSpace.x8),
                  children: [
                    const SectionTitle(title: '阅读'),
                    PaperCard(
                      padding: const EdgeInsets.all(JSpace.x4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('正文字号', style: JText.sansStyle(size: 12.5, color: JColor.ink, weight: FontWeight.w500)),
                          const SizedBox(height: 3),
                          Text('题干与选项会随之缩放', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
                          const SizedBox(height: JSpace.x3),
                          Row(
                            children: [
                              (1.0, '标准'),
                              (1.12, '大'),
                              (1.25, '特大'),
                            ].map((e) {
                              final selected = (scale - e.$1).abs() < 0.01;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Pressable(
                                    onTap: () => state.setFontScale(e.$1),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 140),
                                      height: 46,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selected ? JColor.ink : JColor.paper,
                                        border: Border.all(color: selected ? JColor.ink : JColor.line),
                                        borderRadius: BorderRadius.circular(JRadius.xs),
                                      ),
                                      child: Text(
                                        e.$2,
                                        style: JText.sansStyle(
                                          size: 12,
                                          color: selected ? JColor.paper : JColor.ink2,
                                          weight: selected ? FontWeight.w500 : FontWeight.w400,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: JSpace.x4),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: JColor.paperDeep.withValues(alpha: 0.55),
                              border: Border.all(color: JColor.line),
                            ),
                            child: Text(
                              '实现中华民族伟大复兴，是近代以来中国人民的共同梦想。',
                              style: JText.serifStyle(size: 15.5, height: 1.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x6),
                    const SectionTitle(title: '学习计划'),
                    PaperCard(
                      padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x4, JSpace.x4, JSpace.x3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('每日到期复习', style: JText.sansStyle(size: 12.5, color: JColor.ink, weight: FontWeight.w500)),
                              const Spacer(),
                              Text('$reviewTarget 题', style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.verm)),
                            ],
                          ),
                          const SizedBox(height: JSpace.x2),
                          Row(
                            children: [
                              for (final value in [10, 20, 30]) ...[
                                Expanded(
                                  child: _PlanChoice(
                                    label: '$value',
                                    selected: reviewTarget == value,
                                    onTap: () => state.setReviewTarget(value),
                                  ),
                                ),
                                if (value != 30) const SizedBox(width: 6),
                              ],
                            ],
                          ),
                          const SizedBox(height: JSpace.x4),
                          const Divider(height: 1, color: JColor.line),
                          const SizedBox(height: JSpace.x4),
                          Row(
                            children: [
                              Text('每日新学', style: JText.sansStyle(size: 12.5, color: JColor.ink, weight: FontWeight.w500)),
                              const Spacer(),
                              Text('$newTarget 题', style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.verm)),
                            ],
                          ),
                          const SizedBox(height: JSpace.x2),
                          Row(
                            children: [
                              for (final value in [0, 5, 10, 20]) ...[
                                Expanded(
                                  child: _PlanChoice(
                                    label: value == 0 ? '不学新' : '$value',
                                    selected: newTarget == value,
                                    onTap: () => state.setNewTarget(value),
                                  ),
                                ),
                                if (value != 20) const SizedBox(width: 6),
                              ],
                            ],
                          ),
                          const SizedBox(height: JSpace.x3),
                          Text(
                            '复习多时自动少排新学；到期题超过上限时，剩余题目留到下一次。',
                            style: JText.sansStyle(size: 10.5, color: JColor.ink4, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x6),
                    const SectionTitle(title: '交互'),
                    PaperCard(
                      padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('震动反馈', style: JText.sansStyle(size: 12.5, color: JColor.ink, weight: FontWeight.w500)),
                                const SizedBox(height: 2),
                                Text('作答与落章时轻微震动', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
                              ],
                            ),
                          ),
                          Switch(
                            value: haptics,
                            onChanged: state.setHaptics,
                            activeTrackColor: JColor.verm.withValues(alpha: 0.5),
                            activeThumbColor: JColor.verm,
                            inactiveTrackColor: JColor.line,
                            inactiveThumbColor: JColor.ink4,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x6),
                    const SectionTitle(title: '学习数据'),
                    PaperCard(
                      padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('清空学习记录', style: JText.sansStyle(size: 12.5, color: JColor.verm, weight: FontWeight.w500)),
                                const SizedBox(height: 2),
                                Text('答题、错题、收藏与模考成绩将一并清空', style: JText.sansStyle(size: 11.5, color: JColor.ink3, height: 1.5)),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _confirmReset(context),
                            child: Text('清空', style: JText.sansStyle(size: 11.5, color: JColor.verm, letterSpacing: 1)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x2),
                    Text(
                      '所有学习数据仅保存在本机，不上传、不联网。',
                      style: JText.sansStyle(size: 11, color: JColor.ink4, height: 1.6),
                    ),
                    const SizedBox(height: JSpace.x6),
                    const SectionTitle(title: '题库'),
                    PaperCard(
                      padding: const EdgeInsets.all(JSpace.x4),
                      child: Column(
                        children: [
                          _InfoRow(label: '题目总数', value: '${state.questions.length} 题'),
                          const Divider(height: 18, color: JColor.line),
                          _InfoRow(label: '单选题', value: '${state.typeStat(QuestionType.single).total} 题'),
                          const Divider(height: 18, color: JColor.line),
                          _InfoRow(label: '多选题', value: '${state.typeStat(QuestionType.multi).total} 题'),
                          const Divider(height: 18, color: JColor.line),
                          _InfoRow(label: '判断题', value: '${state.typeStat(QuestionType.judge).total} 题'),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x6),
                    const SectionTitle(title: '关于'),
                    PaperCard(
                      padding: const EdgeInsets.all(JSpace.x4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const SealMark(text: '考', size: 38, angle: -0.04),
                              const SizedBox(width: JSpace.x3),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('EXAM', style: JText.serifStyle(size: 18, weight: FontWeight.w600, letterSpacing: 3)),
                                  Text('版本 1.0.2（3）', style: JText.sansStyle(size: 11.5, color: JColor.ink4)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: JSpace.x4),
                          Text(
                            '题库内容来源于课程提供的《2026 春题库·习近平新时代中国特色社会主义思想概论》。答案以原文件为准；如与教材或任课教师要求不一致，以教材与课堂为准。',
                            style: JText.sansStyle(size: 11.5, color: JColor.ink2, height: 1.8),
                          ),
                          const SizedBox(height: JSpace.x3),
                          Text(
                            '记忆：SM-2 lite 间隔重复；答对拉长间隔，只有「熟知」才退出复习。\n字体：Noto Serif SC / Noto Sans SC，SIL Open Font License 1.1。\n设计：新中式 · 宣纸朱砂。全部功能离线运行，不申请网络权限。',
                            style: JText.sansStyle(size: 11.5, color: JColor.ink4, height: 1.8),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x6),
                    Center(
                      child: Text(
                        '学而时习之，不亦说乎',
                        style: JText.serifStyle(size: 11, color: JColor.ink4, letterSpacing: 2.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showJidiConfirm(
      context,
      title: '清空学习记录？',
      message: '答题记录、错题本、收藏与模考成绩都会被清除，此操作不可撤销。',
      confirmLabel: '清空',
      danger: true,
    );
    if (ok && context.mounted) {
      await AppScope.read(context).resetLearning();
      if (context.mounted) showJidiToast(context, '学习记录已清空');
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
        const Spacer(),
        Text(value, style: JText.serifStyle(size: 12.5, weight: FontWeight.w600, color: JColor.ink2)),
      ],
    );
  }
}

class _PlanChoice extends StatelessWidget {
  const _PlanChoice({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? JColor.ink : JColor.paper,
          border: Border.all(color: selected ? JColor.ink : JColor.line),
          borderRadius: BorderRadius.circular(JRadius.xs),
        ),
        child: Text(
          label,
          style: JText.sansStyle(
            size: 11.5,
            color: selected ? JColor.paper : JColor.ink2,
            weight: selected ? FontWeight.w500 : FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

