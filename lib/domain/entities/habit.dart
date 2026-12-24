class Habit {
  final String id;
  final String name;
  final String description;
  final String category;
  final int frequency; // times per day/week/month
  final String frequencyType; // 'daily', 'weekly', 'monthly'
  final DateTime createdAt;
  final List<DateTime> completedDates;
  final bool isActive;
  final int streakCount;

  Habit({
    required this.id,
    required this.name,
    this.description = '',
    required this.category,
    this.frequency = 1,
    this.frequencyType = 'daily',
    required this.createdAt,
    this.completedDates = const [],
    this.isActive = true,
    this.streakCount = 0,
  });

  Habit copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    int? frequency,
    String? frequencyType,
    DateTime? createdAt,
    List<DateTime>? completedDates,
    bool? isActive,
    int? streakCount,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      frequencyType: frequencyType ?? this.frequencyType,
      createdAt: createdAt ?? this.createdAt,
      completedDates: completedDates ?? this.completedDates,
      isActive: isActive ?? this.isActive,
      streakCount: streakCount ?? this.streakCount,
    );
  }
}
