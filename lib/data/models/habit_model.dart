import '../../domain/entities/habit.dart';

class HabitModel extends Habit {
  HabitModel({
    required String id,
    required String name,
    String description = '',
    required String category,
    int frequency = 1,
    String frequencyType = 'daily',
    required DateTime createdAt,
    List<DateTime> completedDates = const [],
    bool isActive = true,
    int streakCount = 0,
  }) : super(
    id: id,
    name: name,
    description: description,
    category: category,
    frequency: frequency,
    frequencyType: frequencyType,
    createdAt: createdAt,
    completedDates: completedDates,
    isActive: isActive,
    streakCount: streakCount,
  );

  factory HabitModel.fromJson(Map<String, dynamic> json) {
    return HabitModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      category: json['category'] as String,
      frequency: json['frequency'] as int? ?? 1,
      frequencyType: json['frequencyType'] as String? ?? 'daily',
      createdAt: DateTime.parse(json['createdAt'] as String),
      completedDates: (json['completedDates'] as List? ?? [])
          .map((e) => DateTime.parse(e as String))
          .toList(),
      isActive: json['isActive'] as bool? ?? true,
      streakCount: json['streakCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'category': category,
    'frequency': frequency,
    'frequencyType': frequencyType,
    'createdAt': createdAt.toIso8601String(),
    'completedDates': completedDates.map((e) => e.toIso8601String()).toList(),
    'isActive': isActive,
    'streakCount': streakCount,
  };
}
