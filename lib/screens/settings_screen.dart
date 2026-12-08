import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../models/record.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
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
                      padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x4, JSpace.x4, JSpace.x4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TargetSetting(
                            id: 'review-target',
                            label: '每日到期复习',
                            caption: '到期题优先，最多安排这么多',
                            value: reviewTarget,
                            min: AppSettings.reviewMin,
                            max: AppSettings.reviewMax,
                            step: 5,
                            onChanged: state.setReviewTarget,
                            onTapValue: () => _editTarget(
                              context,
                              title: '每日到期复习',
                              caption: '到期题优先安排；超过上限的题目顺延到下一次。',
                              current: reviewTarget,
                              min: AppSettings.reviewMin,
                              max: AppSettings.reviewMax,
                              onChanged: state.setReviewTarget,
                            ),
                          ),
                          const SizedBox(height: JSpace.x4),
                          const Divider(height: 1, color: JColor.line),
                          const SizedBox(height: JSpace.x4),
                          _TargetSetting(
                            id: 'new-target',
                            label: '每日新学',
                            caption: '没有学过的题，按顺序推进',
                            value: newTarget,
                            min: AppSettings.newMin,
                            max: AppSettings.newMax,
                            step: 5,
                            onChanged: state.setNewTarget,
                            onTapValue: () => _editTarget(
                              context,
                              title: '每日新学',
                              caption: '到期复习较多时，新学数量会自动减少，避免复习债。',
                              current: newTarget,
                              min: AppSettings.newMin,
                              max: AppSettings.newMax,
                              onChanged: state.setNewTarget,
                            ),
                          ),
                          const SizedBox(height: JSpace.x3),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: JSpace.x3, vertical: JSpace.x2 + 2),
                            decoration: BoxDecoration(
                              color: JColor.paperDeep.withValues(alpha: 0.55),
                              border: Border.all(color: JColor.line),
                              borderRadius: BorderRadius.circular(JRadius.xs),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.schedule_rounded, size: 14, color: JColor.ink4),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _planSummary(state),
                                    style: JText.sansStyle(size: 10.5, color: JColor.ink3, height: 1.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: JSpace.x2),
                          Text(
                            '点数字可直接输入；复习 ${AppSettings.reviewMin}–${AppSettings.reviewMax} 题，新学 ${AppSettings.newMin}–${AppSettings.newMax} 题。',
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
                                  Text('版本 1.0.5（6）', style: JText.sansStyle(size: 11.5, color: JColor.ink4)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: JSpace.x4),
                          Text(
                            '题库内容来源于课程提供的《2026 春题库·习近平新时代中国特色社会主义思想概论》。答案以原文件为准；全库 305 题已接入教材辨析（非官方），每个选项给出教材依据与错因标签。如与教材或任课教师要求不一致，以教材与课堂为准。',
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

String _planSummary(AppState state) {
  final planned = state.plannedReviewCount + state.plannedNewCount;
  if (planned == 0) return '今日暂无安排，可调高新学，或等待到期复习。';
  final minutes = (planned * 0.6).ceil().clamp(1, 999);
  final deferred = state.dueTotal > state.reviewTarget
      ? '；另有 ${state.dueTotal - state.reviewTarget} 道到期题顺延'
      : '';
  return '今日约 ${state.plannedReviewCount} 温故 + ${state.plannedNewCount} 新学 · 约 $minutes 分钟$deferred';
}

Future<void> _editTarget(
  BuildContext context, {
  required String title,
  required String caption,
  required int current,
  required int min,
  required int max,
  required ValueChanged<int> onChanged,
}) async {
  final value = await showDialog<int>(
    context: context,
    routeSettings: const RouteSettings(name: '/target-input'),
    barrierColor: JColor.ink.withValues(alpha: 0.32),
    builder: (_) => _TargetInputDialog(
      title: title,
      caption: caption,
      current: current,
      min: min,
      max: max,
    ),
  );
  if (value != null) onChanged(value);
}

class _TargetSetting extends StatelessWidget {
  const _TargetSetting({
    required this.id,
    required this.label,
    required this.caption,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    required this.onTapValue,
  });

  final String id;
  final String label;
  final String caption;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;
  final VoidCallback onTapValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: JText.sansStyle(size: 12.5, color: JColor.ink, weight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(caption, style: JText.sansStyle(size: 10.5, color: JColor.ink4, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(width: JSpace.x2),
            Text('$value 题', style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.verm)),
          ],
        ),
        const SizedBox(height: JSpace.x2 + 2),
        Container(
          height: 46,
          decoration: BoxDecoration(
            border: Border.all(color: JColor.line),
            borderRadius: BorderRadius.circular(JRadius.xs),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(JRadius.xs),
            child: Row(
              children: [
                _StepButton(
                  key: Key('$id-minus'),
                  icon: Icons.remove_rounded,
                  semanticsLabel: '减少 $step 题',
                  enabled: value > min,
                  onTap: () => onChanged((value - step).clamp(min, max).toInt()),
                ),
                Container(width: 1, color: JColor.line),
                Expanded(
                  child: Pressable(
                    key: Key('$id-value'),
                    onTap: onTapValue,
                    child: Container(
                      color: JColor.paperCard,
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$value', style: JText.serifStyle(size: 21, weight: FontWeight.w600, height: 1.1)),
                          const SizedBox(width: 3),
                          Text('题', style: JText.sansStyle(size: 10.5, color: JColor.ink3)),
                          const SizedBox(width: 7),
                          const Icon(Icons.edit_outlined, size: 13, color: JColor.ink4),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(width: 1, color: JColor.line),
                _StepButton(
                  key: Key('$id-plus'),
                  icon: Icons.add_rounded,
                  semanticsLabel: '增加 $step 题',
                  enabled: value < max,
                  onTap: () => onChanged((value + step).clamp(min, max).toInt()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.icon,
    required this.semanticsLabel,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String semanticsLabel;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticsLabel,
      child: Pressable(
        enabled: enabled,
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(
            icon,
            size: 19,
            color: enabled ? JColor.ink2 : JColor.ink4.withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}

class _TargetInputDialog extends StatefulWidget {
  const _TargetInputDialog({
    required this.title,
    required this.caption,
    required this.current,
    required this.min,
    required this.max,
  });

  final String title;
  final String caption;
  final int current;
  final int min;
  final int max;

  @override
  State<_TargetInputDialog> createState() => _TargetInputDialogState();
}

class _TargetInputDialogState extends State<_TargetInputDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    final text = '${widget.current}';
    _controller = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < widget.min || value > widget.max) {
      setState(() => _error = '请输入 ${widget.min}–${widget.max} 之间的整数');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: JColor.paperCard,
      insetPadding: const EdgeInsets.symmetric(horizontal: JSpace.x6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JRadius.md),
        side: const BorderSide(color: JColor.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x5, JSpace.x5, JSpace.x4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: JText.h2.copyWith(fontSize: 19)),
            const SizedBox(height: 5),
            Text(widget.caption, style: JText.sansStyle(size: 11.5, color: JColor.ink3, height: 1.65)),
            const SizedBox(height: JSpace.x4),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              style: JText.serifStyle(size: 30, weight: FontWeight.w600, height: 1.2),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: JColor.paper,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                suffixText: '题',
                suffixStyle: JText.sansStyle(size: 12, color: JColor.ink3),
                helperText: '可输入 ${widget.min}–${widget.max} 之间的整数',
                helperStyle: JText.sansStyle(size: 10.5, color: JColor.ink4),
                errorText: _error,
                errorStyle: JText.sansStyle(size: 10.5, color: JColor.verm),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(JRadius.xs),
                  borderSide: const BorderSide(color: JColor.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(JRadius.xs),
                  borderSide: const BorderSide(color: JColor.verm, width: 1.2),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(JRadius.xs),
                  borderSide: const BorderSide(color: JColor.verm),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(JRadius.xs),
                  borderSide: const BorderSide(color: JColor.verm, width: 1.2),
                ),
              ),
            ),
            const SizedBox(height: JSpace.x3),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('取消', style: JText.sansStyle(size: 12, color: JColor.ink3, letterSpacing: 0.5)),
                ),
                const SizedBox(width: JSpace.x1),
                Pressable(
                  onTap: _submit,
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: JSpace.x5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: JColor.verm,
                      borderRadius: BorderRadius.circular(JRadius.xs),
                    ),
                    child: Text('确定', style: JText.sansStyle(size: 12, color: JColor.white, letterSpacing: 1)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

