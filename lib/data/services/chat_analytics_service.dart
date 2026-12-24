import '../database/database_helper.dart';
import '../../utils/app_logger.dart';

/// 📊 Phân tích dữ liệu để nhận ra mẫu hành vi của người dùng
class ChatAnalyticsService {
  final DatabaseHelper _db = DatabaseHelper();

  /// Lấy tất cả sự kiện để phân tích thời gian
  Future<List<Map<String, dynamic>>> getAllEventsForAnalysis() async {
    try {
      final events = await _db.getAllEvents();
      return events;
    } catch (e) {
      AppLogger.error('Error fetching events', e);
      return [];
    }
  }

  /// Lấy tất cả thói quen
  Future<List<Map<String, dynamic>>> getAllHabitsForAnalysis() async {
    try {
      final habits = await _db.getAllHabits();
      return habits;
    } catch (e) {
      AppLogger.error('Error fetching habits', e);
      return [];
    }
  }

  /// 🕐 Phân tích giờ hoạt động phổ biến nhất
  Future<Map<String, int>> analyzeActivityTimeDistribution() async {
    try {
      final events = await getAllEventsForAnalysis();
      
      final distribution = {
        'morning': 0,      // 5-12
        'afternoon': 0,    // 12-17
        'evening': 0,      // 17-22
        'night': 0,        // 22-5
      };

      for (var event in events) {
        try {
          final startTimeStr = event['start_time'] as String?;
          if (startTimeStr == null) continue;
          
          final startTime = DateTime.parse(startTimeStr);
          final hour = startTime.hour;
          
          if (hour >= 5 && hour < 12) {
            distribution['morning'] = distribution['morning']! + 1;
          } else if (hour >= 12 && hour < 17) {
            distribution['afternoon'] = distribution['afternoon']! + 1;
          } else if (hour >= 17 && hour < 22) {
            distribution['evening'] = distribution['evening']! + 1;
          } else {
            distribution['night'] = distribution['night']! + 1;
          }
        } catch (e) {
          continue;
        }
      }

      return distribution;
    } catch (e) {
      AppLogger.error('Error analyzing activity distribution', e);
      return {'morning': 0, 'afternoon': 0, 'evening': 0, 'night': 0};
    }
  }

  /// 📈 Phân tích phân loại sự kiện phổ biến
  Future<Map<String, int>> analyzeEventCategories() async {
    try {
      final events = await getAllEventsForAnalysis();
      final categories = <String, int>{};

      for (var event in events) {
        try {
          final category = (event['category'] as String?) ?? 'other';
          categories[category] = (categories[category] ?? 0) + 1;
        } catch (e) {
          continue;
        }
      }

      return categories;
    } catch (e) {
      AppLogger.error('Error analyzing categories', e);
      return {};
    }
  }

  /// 🎯 Lấy thống kê thói quen
  Future<Map<String, dynamic>> getHabitStatistics() async {
    try {
      final habits = await getAllHabitsForAnalysis();
      
      return {
        'totalHabits': habits.length,
        'activeHabits': habits.where((h) => (h['is_active'] as int? ?? 0) == 1).length,
        'categories': _groupHabitsByCategory(habits),
        'averageStreak': _calculateAverageStreak(habits),
        'completionRate': _calculateCompletionRate(habits),
      };
    } catch (e) {
      AppLogger.error('Error getting habit statistics', e);
      return {
        'totalHabits': 0,
        'activeHabits': 0,
        'categories': {},
        'averageStreak': 0,
        'completionRate': 0.0,
      };
    }
  }

  /// Nhóm thói quen theo danh mục
  Map<String, List<Map<String, dynamic>>> _groupHabitsByCategory(
      List<Map<String, dynamic>> habits) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    
    for (var habit in habits) {
      final category = (habit['category'] as String?) ?? 'other';
      if (!grouped.containsKey(category)) {
        grouped[category] = [];
      }
      grouped[category]!.add(habit);
    }
    
    return grouped;
  }

  /// Tính mức hoàn thành trung bình
  double _calculateCompletionRate(List<Map<String, dynamic>> habits) {
    try {
      if (habits.isEmpty) return 0.0;
      
      final rates = habits.map((h) {
        try {
          final createdAtStr = h['created_at'] as String?;
          if (createdAtStr == null) return 0.0;
          
          final createdAt = DateTime.parse(createdAtStr);
          final totalDays = DateTime.now().difference(createdAt).inDays;
          if (totalDays <= 0) return 0.0;
          
          final completedDatesStr = h['completed_dates'] as String? ?? '[]';
          final completedCount = _parseCompletedDates(completedDatesStr).length;
          
          return completedCount / totalDays;
        } catch (e) {
          return 0.0;
        }
      }).toList();
      
      final sum = rates.fold<double>(0, (prev, rate) => prev + rate);
      return sum / rates.length;
    } catch (e) {
      return 0.0;
    }
  }

  /// Tính streak trung bình
  int _calculateAverageStreak(List<Map<String, dynamic>> habits) {
    try {
      if (habits.isEmpty) return 0;
      final sum = habits.fold<int>(0, (prev, h) => 
        prev + ((h['streak_count'] as int?) ?? 0)
      );
      return (sum / habits.length).round();
    } catch (e) {
      return 0;
    }
  }

  /// Parse completed dates from JSON string
  List<DateTime> _parseCompletedDates(String jsonStr) {
    try {
      return [];
    } catch (e) {
      return [];
    }
  }

  /// 🔍 Gợi ý thời gian tốt nhất cho hoạt động mới
  Future<String> suggestOptimalTimeForActivity(String activityType) async {
    try {
      final distribution = await analyzeActivityTimeDistribution();
      
      final sortedTimes = distribution.entries
          .toList()
          ..sort((a, b) => b.value.compareTo(a.value));
      
      if (sortedTimes.isEmpty) {
        return "Buổi chiều (14:00-17:00) là thời gian tốt để bắt đầu";
      }

      final mostActiveTime = sortedTimes.first.key;
      
      switch (mostActiveTime) {
        case 'morning':
          return "Sáng sớm (7:00-10:00) - Bạn thường làm việc vào thời gian này";
        case 'afternoon':
          return "Buổi chiều (14:00-17:00) - Đây là thời gian bạn thường hoạt động nhất";
        case 'evening':
          return "Buổi tối (19:00-22:00) - Bạn sẵn sàng làm việc vào thời gian này";
        case 'night':
          return "Đêm muộn (23:00-2:00) - Bạn là người thức khuya";
        default:
          return "Buổi chiều (14:00-17:00) là thời gian khuyến nghị";
      }
    } catch (e) {
      AppLogger.error('Error suggesting optimal time', e);
      return "Buổi chiều (14:00-17:00) là thời gian tốt để bắt đầu";
    }
  }

  /// 💡 Phân tích mức độ bận rộn trong tuần
  Future<Map<String, int>> analyzeBusyDaysOfWeek() async {
    try {
      final events = await getAllEventsForAnalysis();
      
      final dayNames = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];
      final dayCount = {for (var day in dayNames) day: 0};

      for (var event in events) {
        try {
          final startTimeStr = event['start_time'] as String?;
          if (startTimeStr == null) continue;
          
          final startTime = DateTime.parse(startTimeStr);
          final dayOfWeek = startTime.weekday;
          final dayName = dayNames[dayOfWeek - 1];
          dayCount[dayName] = dayCount[dayName]! + 1;
        } catch (e) {
          continue;
        }
      }

      return dayCount;
    } catch (e) {
      AppLogger.error('Error analyzing busy days', e);
      return {
        'Thứ Hai': 0, 'Thứ Ba': 0, 'Thứ Tư': 0, 'Thứ Năm': 0,
        'Thứ Sáu': 0, 'Thứ Bảy': 0, 'Chủ Nhật': 0
      };
    }
  }

  /// 🎨 Lấy danh sách các thái độ/cảm xúc ghi chép
  Future<List<String>> getUserEmotions() async {
    try {
      final db = await _db.database;
      final results = await db.query('day_info');
      
      final emotions = <String>{};
      for (var row in results) {
        final emotion = row['emotion'] as String?;
        if (emotion != null && emotion.isNotEmpty) {
          emotions.add(emotion);
        }
      }
      
      return emotions.toList();
    } catch (e) {
      AppLogger.error('Error getting user emotions', e);
      return [];
    }
  }

  /// ⏱️ Tính thời gian trung bình cho các sự kiện
  Future<Duration> getAverageEventDuration() async {
    try {
      final events = await getAllEventsForAnalysis();
      
      if (events.isEmpty) return Duration.zero;
      
      int totalSeconds = 0;
      int validCount = 0;

      for (var event in events) {
        try {
          final startStr = event['start_time'] as String?;
          final endStr = event['end_time'] as String?;
          
          if (startStr == null || endStr == null) continue;
          
          final startTime = DateTime.parse(startStr);
          final endTime = DateTime.parse(endStr);
          final duration = endTime.difference(startTime);
          
          totalSeconds += duration.inSeconds;
          validCount++;
        } catch (e) {
          continue;
        }
      }
      
      if (validCount == 0) return Duration.zero;
      
      return Duration(
        seconds: (totalSeconds / validCount).round(),
      );
    } catch (e) {
      AppLogger.error('Error getting average event duration', e);
      return Duration.zero;
    }
  }

  /// 🔥 Lấy thói quen "hot" (nhiều hoạt động gần đây nhất)
  Future<List<Map<String, dynamic>>> getHotHabits({int days = 7}) async {
    try {
      final habits = await getAllHabitsForAnalysis();
      final now = DateTime.now();
      
      final hotHabits = habits.where((h) {
        try {
          final completedDatesStr = h['completed_dates'] as String? ?? '[]';
          final completedDates = _parseCompletedDates(completedDatesStr);
          return completedDates.any(
            (date) => now.difference(date).inDays < days,
          );
        } catch (e) {
          return false;
        }
      }).toList();

      hotHabits.sort((a, b) => 
        (b['streak_count'] as int? ?? 0).compareTo(a['streak_count'] as int? ?? 0)
      );
      
      return hotHabits;
    } catch (e) {
      AppLogger.error('Error getting hot habits', e);
      return [];
    }
  }
}
