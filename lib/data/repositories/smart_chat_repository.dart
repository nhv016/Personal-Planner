import '../services/chat_analytics_service.dart';

class SmartChatRepository {
  final ChatAnalyticsService _analytics = ChatAnalyticsService();

  // 🎯 KEYWORD PATTERNS (Giữ nguyên bộ keywords của bạn)
  static const Map<String, List<String>> _keywordPatterns = {
    'optimal_time': ['thời gian tốt', 'khi nào nên', 'bao giờ', 'thời điểm', 'lúc nào'],
    'habits': ['thói quen', 'habit', 'luyện tập', 'xây dựng'],
    'workload': ['bận', 'bận rộn', 'bự', 'workload', 'công việc', 'lịch'],
    'productivity': ['năng suất', 'hiệu quả', 'stats', 'thống kê', 'tiến độ'],
    'recommendations': ['gợi ý', 'đề nghị', 'khuyến', 'suggest'],
    'features': ['tính năng', 'feature', 'cách', 'làm sao', 'như thế nào'],
    'busiest_days': ['bận nhất', 'nhất tuần', 'bận hôm nào', 'bất thường'],
    'how_long': [
      'bao lâu', 'mấy lâu', 'bao nhiêu lâu', 'khoảng bao lâu', 'mấy giờ làm', 'mất bao lâu',
      'đi chợ', 'mua sắm', 'mua đồ', 'giặc đồ', 'giặt quần áo', 'dọn dẹp', 'nấu cơm',
      'học tiếng', 'làm bài', 'chạy bộ', 'đi bộ'
    ],
    'time_when': ['mấy giờ nên', 'khi nào nên', 'nên làm lúc', 'nên làm vào'],
    'common_questions': ['quản lí', 'ưu tiên', 'mục tiêu', 'cân bằng', 'stress', 'bắt đầu'],
  };

  static const List<String> _greetingPatterns = [
    'hi', 'hello', 'hey', 'chào', 'xin chào', 'alo', 'ơi', 'buổi sáng', 'buổi tối'
  ];

  static const String _initialMessage = 'Xin chào! 👋 Tôi là trợ lý lập kế hoạch thông minh của bạn. Tôi có thể gợi ý thời gian tối ưu, phân tích thói quen và năng suất. Hãy hỏi tôi bất kỳ điều gì!';

  /// 🤖 Tạo response thông minh dựa trên user input
  Future<String> generateSmartResponse(String userMessage) async {
    try {
      final message = userMessage.toLowerCase().trim();

      // 1. Kiểm tra lời chào trước
      if (_isGreeting(message)) {
        return _generateGreetingResponse(message);
      }

      // 2. Mapping các Key Patterns
      if (_matchesExact(message, _keywordPatterns['how_long']!)) return _answerActivityDuration(message);
      if (_matchesExact(message, _keywordPatterns['time_when']!)) return _provideTimeRecommendations(message);
      if (_matchesExact(message, _keywordPatterns['productivity']!)) return await _getProductivityInsights();
      if (_matchesExact(message, _keywordPatterns['optimal_time']!)) return await _suggestOptimalTime(message);
      if (_matchesExact(message, _keywordPatterns['habits']!)) return await _analyzeHabits(message);
      if (_matchesExact(message, _keywordPatterns['workload']!)) return await _analyzeWorkload();
      if (_matchesExact(message, _keywordPatterns['busiest_days']!)) return await _getBusiestDays();
      if (_matchesExact(message, _keywordPatterns['recommendations']!)) return await _getRecommendations(message);
      if (_matchesExact(message, _keywordPatterns['features']!)) return _explainAppFeatures(message);
      if (_matchesExact(message, _keywordPatterns['common_questions']!)) return _answerCommonQuestions(message);

      return _initialMessage;
    } catch (e) {
      // ✅ FALLBACK: Nếu có lỗi (thường do thiếu data), không để Chat bị trống
      return 'Tôi đang thu thập dữ liệu lịch trình của bạn để đưa ra phân tích chính xác nhất. Hiện tại bạn hãy thử tạo thêm sự kiện hoặc hỏi tôi về các "tính năng" nhé! 🚀';
    }
  }

  // ===========================================================================
  // 🗺️ MAPPING LOGIC (SỬA LỖI CRASH KHI DỮ LIỆU TRỐNG)
  // ===========================================================================

  /// 📈 PHÂN TÍCH THÓI QUEN (Sửa typo & Safe mapping)
  Future<String> _analyzeHabits(String message) async {
    final habitStats = await _analytics.getHabitStatistics();
    final hotHabits = await _analytics.getHotHabits();

    // Map key an toàn với default values
    final totalHabits = (habitStats['totalHabits'] ?? 0) as int;
    if (totalHabits == 0) return '🎯 Bạn chưa thiết lập thói quen nào. Hãy bắt đầu xây dựng thói quen ngay hôm nay nhé!';

    final avgStreak = (habitStats['averageStreak'] ?? 0) as int;
    final completionRate = (habitStats['completionRate'] ?? 0.0) as double;

    String response = '📊 **Thống kê thói quen của bạn:**\n\n';
    response += '🔥 Streak trung bình: $avgStreak ngày\n';
    response += '📈 Tỷ lệ hoàn thành: ${(completionRate * 100).toStringAsFixed(1)}%\n';

    if (hotHabits.isNotEmpty) {
      final bestHabit = hotHabits.first['name'] ?? 'Thói quen';
      response += '\n🌟 Thói quen tốt nhất: **$bestHabit**';
    }
    return response;
  }

  /// 💼 PHÂN TÍCH MỨC ĐỘ BẬN RỘN (Sửa lỗi .reduce trên danh sách rỗng)
  Future<String> _analyzeWorkload() async {
    final events = await _analytics.getAllEventsForAnalysis();
    final busyDays = await _analytics.analyzeBusyDaysOfWeek();
    if (events.isEmpty) return '📅 Lịch của bạn hiện đang trống. Hãy thêm các sự kiện để tôi có thể phân tích mức độ bận rộn nhé!';

    final avgDuration = await _analytics.getAverageEventDuration();

    // Fix lỗi .reduce crash
    String mostBusyDay = 'chưa xác định';
    if (busyDays.isNotEmpty) {
      mostBusyDay = busyDays.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    }

    String response = '📊 **Phân tích lịch làm việc:**\n\n';
    response += '📅 Tổng sự kiện: ${events.length}\n';
    response += '😟 Ngày bận nhất: $mostBusyDay\n';
    response += '⏱️ TB: ${avgDuration.inHours}h ${avgDuration.inMinutes % 60}m/việc';

    return response;
  }

  /// 🎯 PHÂN TÍCH NĂNG SUẤT
  Future<String> _getProductivityInsights() async {
    final categories = await _analytics.analyzeEventCategories();
    if (categories.isEmpty) return '📈 Tôi cần thêm dữ liệu sự kiện để phân tích năng suất cho bạn.';

    final habitStats = await _analytics.getHabitStatistics();
    final completionRate = (habitStats['completionRate'] ?? 0.0) as double;

    // Fix lỗi .reduce crash
    final topCategory = categories.entries.reduce((a, b) => a.value > b.value ? a : b).key;

    String response = '📈 **Phân tích năng suất:**\n\n📂 **Phân bổ:**\n';
    categories.forEach((cat, count) => response += '  • $cat: $count việc\n');
    response += '\n🎯 Tập trung nhiều nhất vào: **$topCategory**';
    response += '\n✅ Tỷ lệ thói quen: ${(completionRate * 100).toStringAsFixed(1)}%';

    return response;
  }

  /// 📈 NGÀY BẬN NHẤT
  Future<String> _getBusiestDays() async {
    final busyDays = await _analytics.analyzeBusyDaysOfWeek();
    if (busyDays.isEmpty) return '📊 Hiện chưa có đủ dữ liệu lịch trình để xác định.';

    final sorted = busyDays.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    String response = '📊 **Các ngày bận nhất:**\n\n';
    for (var i = 0; i < sorted.take(3).length; i++) {
      response += '${i == 0 ? "🔥" : "📌"} ${sorted[i].key}: ${sorted[i].value} hoạt động\n';
    }
    return response;
  }

  // ===========================================================================
  // 🔍 HELPER METHODS & FALLBACKS
  // ===========================================================================

  bool _matchesExact(String message, List<String> keywords) {
    return keywords.any((k) => message.contains(k.toLowerCase()));
  }


  bool _isGreeting(String message) {
    return _greetingPatterns.any((p) => message.contains(p));
  }

  String _generateGreetingResponse(String message) {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng! 🌅 Bạn đã sẵn sàng cho kế hoạch hôm nay chưa?';
    if (hour < 18) return 'Chào buổi chiều! ☀️ Tôi có thể giúp gì cho công việc của bạn?';
    return 'Chào buổi tối! 🌙 Hãy cùng nhìn lại một ngày năng suất nhé.';
  }

  // --- TRẢ LỜI CÁC CÂU HỎI CỐ ĐỊNH (Giữ logic cũ của bạn) ---

  String _answerActivityDuration(String message) {
    if (message.contains('code')) return '💻 **Lập trình:** Nên dành 90-120 phút/phiên tập trung.';
    if (message.contains('nấu')) return '🍳 **Nấu ăn:** Khoảng 30-60 phút tùy món.';
    if (message.contains('tập')) return '💪 **Thể dục:** 45-60 phút là lý tưởng nhất.';
    return '⏱️ Hoạt động này thường mất 30-45 phút. Hãy block thời gian vào lịch nhé!';
  }

  Future<String> _suggestOptimalTime(String message) async {
    final suggestion = await _analytics.suggestOptimalTimeForActivity('general');
    return '⏰ **Gợi ý thời điểm:** $suggestion';
  }

  Future<String> _getRecommendations(String message) async {
    return '💡 **Gợi ý:** Bạn nên thử áp dụng quy tắc Pomodoro (25 làm - 5 nghỉ) để tối ưu sự tập trung.';
  }

  String _explainAppFeatures(String message) {
    return '🚀 **Tính năng:**\n1. Lịch: Quản lý sự kiện.\n2. Thói quen: Rèn luyện hàng ngày.\n3. Timer: Pomodoro tập trung.\n4. Thống kê: Xem biểu đồ năng suất.';
  }

  String _answerCommonQuestions(String message) {
    return '💡 **Lời khuyên:** Hãy bắt đầu ngày mới bằng việc hoàn thành nhiệm vụ quan trọng nhất (Eat that frog!).';
  }

  String _provideTimeRecommendations(String message) {
    return '⏰ **Thời gian gợi ý:**\n• 8h-11h: Việc quan trọng\n• 14h-16h: Họp hành, trao đổi\n• 20h-21h: Lên kế hoạch ngày mai.';
  }
}