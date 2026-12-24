class Statistics {
  final int totalEventsCompleted;
  final int totalEventsPending;
  final int currentStreak;
  final DateTime? lastCompletedDate;
  final Map<String, int> categoryStats; // category -> count
  final double completionRate; // 0-100
  final int totalEventsOngoing;

  Statistics({
    required this.totalEventsCompleted,
    required this.totalEventsPending,
    this.totalEventsOngoing = 0, 
    this.currentStreak = 0,
    this.lastCompletedDate,
    this.categoryStats = const {},
    this.completionRate = 0.0,
  });

  Statistics copyWith({
    int? totalEventsCompleted,
    int? totalEventsPending,
    int? totalEventsOngoing,
    int? currentStreak,
    DateTime? lastCompletedDate,
    Map<String, int>? categoryStats,
    double? completionRate,
  }) {
    return Statistics(
      totalEventsCompleted: totalEventsCompleted ?? this.totalEventsCompleted,
      totalEventsPending: totalEventsPending ?? this.totalEventsPending,
      totalEventsOngoing: totalEventsOngoing ?? this.totalEventsOngoing,
      currentStreak: currentStreak ?? this.currentStreak,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      categoryStats: categoryStats ?? this.categoryStats,
      completionRate: completionRate ?? this.completionRate,
    );
  }
}
