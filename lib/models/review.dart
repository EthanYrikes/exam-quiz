/// 记忆反馈：对应墨墨的「忘记 / 模糊 / 认识」
enum ReviewRating { again, hard, good }

extension ReviewRatingX on ReviewRating {
  String get label => switch (this) {
        ReviewRating.again => '忘记',
        ReviewRating.hard => '模糊',
        ReviewRating.good => '认识',
      };

  String get shortLabel => switch (this) {
        ReviewRating.again => '忘',
        ReviewRating.hard => '糊',
        ReviewRating.good => '识',
      };
}

/// 错题本里的记忆状态
enum MemoryStatus { fresh, due, consolidating, mastered, suspended }

extension MemoryStatusX on MemoryStatus {
  String get label => switch (this) {
        MemoryStatus.fresh => '新题',
        MemoryStatus.due => '待复习',
        MemoryStatus.consolidating => '巩固中',
        MemoryStatus.mastered => '已掌握',
        MemoryStatus.suspended => '熟知',
      };
}

class ReviewScheduler {
  static const double defaultEase = 2.3;
  static const double minEase = 1.3;
  static const double maxEase = 2.8;

  /// 做题结果自动预选：答错=忘记；答对但慢=模糊；答对且快=认识。
  static ReviewRating autoRating({required bool correct, required int seconds}) {
    if (!correct) return ReviewRating.again;
    if (seconds >= 12) return ReviewRating.hard;
    return ReviewRating.good;
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
}
