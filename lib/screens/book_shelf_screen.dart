import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/book.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';

class BookShelfScreen extends StatefulWidget {
  const BookShelfScreen({super.key});

  @override
  State<BookShelfScreen> createState() => _BookShelfScreenState();
}

class _BookShelfScreenState extends State<BookShelfScreen> {
  bool _switching = false;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final current = state.currentBook;
    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const JidiBar(title: '书架'),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x4, JSpace.x5, JSpace.x8),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('一书一世界', style: JText.h1.copyWith(fontSize: 30)),
                              const SizedBox(height: 6),
                              Text(
                                '切换书目，练习、错题、统计都跟着这本书走',
                                style: JText.sansStyle(size: 11.5, color: JColor.ink3, height: 1.6),
                              ),
                            ],
                          ),
                        ),
                        const SealMark(text: '架', size: 42, filled: false, angle: 0.05),
                      ],
                    ),
                    const SizedBox(height: JSpace.x5),
                    const HairLine(),
                    const SizedBox(height: JSpace.x5),
                    for (final book in state.books) ...[
                      _BookCard(
                        book: book,
                        current: current?.id == book.id,
                        answered: current?.id == book.id ? state.answeredCount : null,
                        switching: _switching,
                        onTap: () => _select(context, book),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: JSpace.x4),
                    PaperCard(
                      padding: const EdgeInsets.all(JSpace.x4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SealMark(text: '增', size: 34, filled: false, angle: -0.04, color: JColor.ink3),
                          const SizedBox(width: JSpace.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('更多科目', style: JText.serifStyle(size: 16, weight: FontWeight.w600)),
                                const SizedBox(height: 3),
                                Text(
                                  '把其他科目的题库文件发给我，整理成同一格式后，就会出现在这里。',
                                  style: JText.sansStyle(size: 10.5, color: JColor.ink3, height: 1.6),
                                ),
                              ],
                            ),
                          ),
                        ],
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

  Future<void> _select(BuildContext context, Book book) async {
    final state = AppScope.read(context);
    if (state.currentBook?.id == book.id || _switching) return;
    setState(() => _switching = true);
    try {
      await state.switchBook(book);
    } catch (_) {
      if (!mounted) return;
      setState(() => _switching = false);
      if (context.mounted) showJidiToast(context, '切换失败，请重试');
      return;
    }
    if (!mounted) return;
    setState(() => _switching = false);
    if (context.mounted) Navigator.of(context).pop();
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.current,
    required this.answered,
    required this.switching,
    required this.onTap,
  });

  final Book book;
  final bool current;
  final int? answered;
  final bool switching;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: current ? null : onTap,
      scale: 0.995,
      child: Container(
        decoration: BoxDecoration(
          color: current ? JColor.paperCard : JColor.paperCard.withValues(alpha: 0.55),
          border: Border.all(color: current ? JColor.verm : JColor.line, width: current ? 1.3 : 1),
          borderRadius: BorderRadius.circular(JRadius.sm),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x4, JSpace.x4, JSpace.x3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SealMark(text: book.seal, size: 52, color: JColor.verm),
                  const SizedBox(width: JSpace.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                book.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: JText.serifStyle(size: 17, weight: FontWeight.w600, height: 1.45),
                              ),
                            ),
                            if (current) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: JColor.verm,
                                  borderRadius: BorderRadius.circular(1),
                                ),
                                child: Text('在读', style: JText.sansStyle(size: 9.5, color: JColor.white, letterSpacing: 0.5)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          book.subtitle,
                          style: JText.sansStyle(size: 10.5, color: JColor.ink3, height: 1.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          book.publisher,
                          style: JText.sansStyle(size: 10, color: JColor.ink4, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const HairLine(),
            Padding(
              padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x2 + 2, JSpace.x3, JSpace.x2 + 2),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text('${book.questionCount} 题', style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.ink2)),
                        const SizedBox(width: JSpace.x3),
                        Flexible(
                          child: Text(
                            book.pages > 0 ? '教材 ${book.pages} 页' : '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: JText.sansStyle(size: 10, color: JColor.ink4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (current && answered != null)
                    Text(
                      '已练 $answered / ${book.questionCount}',
                      style: JText.sansStyle(size: 10.5, color: JColor.ink3),
                    )
                  else if (!current)
                    Text(
                      switching ? '切换中…' : '切换到此书',
                      style: JText.sansStyle(size: 11, color: JColor.verm, letterSpacing: 0.5),
                    ),
                  const SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 17, color: current ? JColor.ink4 : JColor.verm),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
