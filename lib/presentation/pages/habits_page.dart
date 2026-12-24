import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../config/app_config.dart';
import '../../data/models/habit_model.dart';
import '../providers/app_providers.dart';

class HabitsPage extends ConsumerStatefulWidget {
  const HabitsPage({Key? key}) : super(key: key);

  @override
  ConsumerState<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends ConsumerState<HabitsPage> {
  String _selectedFilter = 'Tất cả';
  final List<String> _categories = ['Sức khỏe', 'Học tập', 'Thể dục', 'Công việc', 'Khác'];

  // Map icon cho từng danh mục
  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Sức khỏe': return Icons.favorite_rounded;
      case 'Học tập': return Icons.menu_book_rounded;
      case 'Thể dục': return Icons.fitness_center_rounded;
      case 'Công việc': return Icons.work_rounded;
      default: return Icons.stars_rounded;
    }
  }

  // Map màu sắc cho từng danh mục
  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Sức khỏe': return Colors.redAccent;
      case 'Học tập': return Colors.blueAccent;
      case 'Thể dục': return Colors.orangeAccent;
      case 'Công việc': return Colors.purpleAccent;
      default: return Colors.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final habitsAsync = ref.watch(habitsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE), // Nền xám nhạt hiện đại
      appBar: AppBar(
        title: const Text('Thói quen của tôi', style: TextStyle(fontWeight: FontWeight.bold)),
        flexibleSpace: AppColors.appBarGradient,
        centerTitle: true,
        elevation: 0,
      ),
      body: habitsAsync.when(
        data: (habitsList) => _buildContent(habitsList),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Lỗi: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showHabitEditor(context),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white), // Chỉ dùng child thay cho label/icon
      ),
    );
  }

  Widget _buildContent(List<HabitModel> habits) {
    // Thống kê hôm nay
    final today = DateTime.now();
    final completedToday = habits.where((h) => h.completedDates.any((d) => 
        d.year == today.year && d.month == today.month && d.day == today.day)).length;
    final progress = habits.isEmpty ? 0.0 : completedToday / habits.length;

    final filteredHabits = _selectedFilter == 'Tất cả'
        ? habits
        : habits.where((h) => h.category == _selectedFilter).toList();

    return Column(
      children: [
        // 1. Dashboard tóm tắt
        _buildSummaryHeader(completedToday, habits.length, progress),

        // 2. Bộ lọc danh mục (Chips)
        _buildCategoryFilters(),

        // 3. Danh sách thói quen
        Expanded(
          child: filteredHabits.isEmpty
              ? _buildEmptyState(_selectedFilter)
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  itemCount: filteredHabits.length,
                  itemBuilder: (context, index) {
                    return _buildHabitCard(filteredHabits[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSummaryHeader(int completed, int total, double progress) {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha:0.7)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tiến độ hôm nay', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Text('$completed/$total thói quen', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 60, height: 60,
                child: CircularProgressIndicator(value: progress, strokeWidth: 6, color: Colors.white, backgroundColor: Colors.white24),
              ),
              Text('${(progress * 100).toInt()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _categories.length + 1,
        itemBuilder: (context, index) {
          final cat = index == 0 ? 'Tất cả' : _categories[index - 1];
          final isSelected = _selectedFilter == cat;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FilterChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedFilter = cat),
              selectedColor: AppColors.primary.withValues(alpha: 0.2),
              checkmarkColor: AppColors.primary,
              labelStyle: TextStyle(color: isSelected ? AppColors.primary : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? AppColors.primary : Colors.transparent)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHabitCard(HabitModel habit) {
    final today = DateTime.now();
    final isDone = habit.completedDates.any((d) => d.year == today.year && d.month == today.month && d.day == today.day);
    final catColor = _getCategoryColor(habit.category);

    return Dismissible(
      key: Key(habit.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 30),
      ),
      onDismissed: (_) => ref.read(habitsProvider.notifier).deleteHabit(habit.id),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
        child: InkWell(
          onTap: () => _showHabitEditor(context, habitToEdit: habit),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon Danh mục
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: catColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: Icon(_getCategoryIcon(habit.category), color: catColor),
                ),
                const SizedBox(width: 16),
                // Thông tin thói quen
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(habit.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department_rounded, size: 14, color: Colors.orange),
                          const SizedBox(width: 4),
                          Text('${habit.streakCount} ngày liên tiếp', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                // Nút hoàn thành (Tròn)
                GestureDetector(
                  onTap: () => _toggleHabit(habit),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: isDone ? Colors.green : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: isDone ? Colors.green : Colors.grey[300]!, width: 2),
                    ),
                    child: isDone ? const Icon(Icons.check, color: Colors.white, size: 24) : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _toggleHabit(HabitModel habit) {
  final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  List<DateTime> updatedDates = List.from(habit.completedDates);
  
  // Kiểm tra xem hôm nay đã hoàn thành chưa
  bool isAlreadyDone = updatedDates.any((d) => 
      d.year == today.year && d.month == today.month && d.day == today.day);

  if (isAlreadyDone) {
    updatedDates.removeWhere((d) => 
        d.year == today.year && d.month == today.month && d.day == today.day);
  } else {
    updatedDates.add(today);
  }

  // 🔥 TẠO ĐỐI TƯỢNG MỚI ĐỂ TRÁNH LỖI TYPE
  final updatedHabit = HabitModel(
    id: habit.id,
    name: habit.name,
    description: habit.description,
    category: habit.category,
    frequencyType: habit.frequencyType,
    createdAt: habit.createdAt,
    completedDates: updatedDates,
    streakCount: !isAlreadyDone ? habit.streakCount + 1 : (habit.streakCount > 0 ? habit.streakCount - 1 : 0),
  );

  ref.read(habitsProvider.notifier).updateHabit(updatedHabit);
}

 Widget _buildEmptyState(String filter) {
  String assetPath;
  String message;
  String subMessage;

  // Logic chọn ảnh và chữ dựa trên Tab (Filter) đang đứng
  switch (filter) {
    case 'Sức khỏe':
      assetPath = 'assets/images/health.png';
      message = 'Chưa có mục tiêu sức khỏe';
      subMessage = 'Hãy bắt đầu uống nước hoặc ngủ sớm nhé!';
      break;
    case 'Học tập':
      assetPath = 'assets/images/study.png';
      message = 'Hôm nay học gì nhỉ?';
      subMessage = 'Thêm một thói quen đọc sách hoặc học ngoại ngữ đi.';
      break;
    case 'Thể dục':
      assetPath = 'assets/images/fitness.png';
      message = 'Đã đến lúc vận động rồi!';
      subMessage = 'Một vài bài tập nhỏ mỗi ngày sẽ giúp bạn khỏe mạnh hơn.';
      break;
    case 'Công việc':
      assetPath = 'assets/images/work.png';
      message = 'Nâng cao hiệu suất làm việc';
      subMessage = 'Bạn có thói quen làm việc nào cần duy trì không?';
      break;
    case 'Tất cả':
      assetPath = 'assets/images/note.png';
      message = 'Bạn chưa có thói quen nào';
      subMessage = 'Nhấn nút + bên dưới để tạo thói quen đầu tiên.';
      break;
    default:
      assetPath = 'assets/images/other.png';
      message = 'Danh mục này còn trống';
      subMessage = 'Ghi lại những thói quen riêng biệt của bạn.';
  }

  return Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Hiển thị ảnh tương ứng
          Image.asset(
            assetPath,
            width: 220,
            height: 220,
            fit: BoxFit.contain,
            
          ),
          const SizedBox(height: 24),
          // Hiển thị thông điệp chính
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18, 
              fontWeight: FontWeight.bold, 
              color: Color(0xFF455A64)
            ),
          ),
          const SizedBox(height: 12),
          // Hiển thị thông điệp phụ
          Text(
            subMessage,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    ),
  );
}

  // Bottom Sheet Editor
  void _showHabitEditor(BuildContext context, {HabitModel? habitToEdit}) {
    final nameCtrl = TextEditingController(text: habitToEdit?.name);
    final descCtrl = TextEditingController(text: habitToEdit?.description);
    String category = habitToEdit?.category ?? 'Sức khỏe';
    String freq = habitToEdit?.frequencyType ?? 'daily';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 20),
              Text(habitToEdit == null ? 'Thói quen mới' : 'Chỉnh sửa thói quen', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: 'Tên thói quen (VD: Chạy bộ)', filled: true, fillColor: Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: InputDecoration(labelText: 'Danh mục', filled: true, fillColor: Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setModalState(() => category = v!),
              ),
              const SizedBox(height: 16),
              Row(
                children: ['daily', 'weekly', 'monthly'].map((f) {
                  final isSel = freq == f;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setModalState(() => freq = f),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSel ? AppColors.primary : Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(f == 'daily' ? 'Hàng ngày' : (f == 'weekly' ? 'Tuần' : 'Tháng'), textAlign: TextAlign.center, style: TextStyle(color: isSel ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () {
                    if (nameCtrl.text.isEmpty) return;
                    final h = HabitModel(
                      id: habitToEdit?.id ?? const Uuid().v4(),
                      name: nameCtrl.text,
                      description: descCtrl.text,
                      category: category,
                      frequencyType: freq,
                      createdAt: habitToEdit?.createdAt ?? DateTime.now(),
                      completedDates: habitToEdit?.completedDates ?? [],
                      streakCount: habitToEdit?.streakCount ?? 0,
                    );
                    if (habitToEdit == null) {
                      ref.read(habitsProvider.notifier).addHabit(h);
                    } else {
                      ref.read(habitsProvider.notifier).updateHabit(h);
                    }
                    Navigator.pop(context);
                  },
                  child: Text(habitToEdit == null ? 'Tạo ngay' : 'Lưu thay đổi', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}