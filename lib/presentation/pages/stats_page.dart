import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart'; // Thư viện biểu đồ
import '../../config/app_config.dart';
import '../providers/app_providers.dart';

class StatsPage extends ConsumerStatefulWidget {
  const StatsPage({Key? key}) : super(key: key);

  @override
  ConsumerState<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends ConsumerState<StatsPage> {
  String _timeRange = '7 ngày qua'; // Chức năng lọc thời gian

  @override
  Widget build(BuildContext context) {
    final statisticsAsync = ref.watch(statisticsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      appBar: AppBar(
        title: const Text('Báo cáo phân tích', style: TextStyle(fontWeight: FontWeight.bold)),
        flexibleSpace: AppColors.appBarGradient,
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.share_outlined), onPressed: () {}),
        ],
      ),
      body: statisticsAsync.when(
        data: (stats) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. CHỨC NĂNG LỌC
              _buildFilterSection(),
              const SizedBox(height: 20),

              // 2. THẺ TỔNG QUAN (HERO CARDS)
              _buildHeroSection(stats),
              const SizedBox(height: 24),

              // 3. BIỂU ĐỒ TỈ LỆ HOÀN THÀNH (Circular)
              _buildProgressCard(stats),
              const SizedBox(height: 24),

              // 4. BIỂU ĐỒ PHÂN BỔ DANH MỤC (Pie Chart)
              _buildCategoryChart(stats),
              const SizedBox(height: 24),
              
              // 5. DANH SÁCH CHI TIẾT
              _buildDetailList(stats),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Lỗi: $err')),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text("Tổng quan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
          child: DropdownButton<String>(
            value: _timeRange,
            underline: const SizedBox(),
            items: ['Hôm nay', '7 ngày qua', '30 ngày qua'].map((String value) {
              return DropdownMenuItem<String>(value: value, child: Text(value, style: const TextStyle(fontSize: 13)));
            }).toList(),
            onChanged: (val) => setState(() => _timeRange = val!),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroSection(dynamic stats) {
    return Row(
      children: [
        _buildGradientStatCard(
          "Hoàn thành", 
          stats.totalEventsCompleted.toString(), 
          [const Color(0xFF43E97B), const Color(0xFF38F9D7)],
          Icons.task_alt_rounded
        ),
        const SizedBox(width: 12),
        _buildGradientStatCard(
          "Đang chờ", 
          stats.totalEventsPending.toString(), 
          [const Color(0xFFFA709A), const Color(0xFFFEE140)],
          Icons.hourglass_empty_rounded
        ),
      ],
    );
  }

  Widget _buildGradientStatCard(String title, String value, List<Color> colors, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: colors[0].withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard(dynamic stats) {
  // 🔥 Khai báo List riêng biệt trước khi đưa vào Widget
  final List<PieChartSectionData> progressSections = [
    PieChartSectionData(
      value: (stats.completionRate as num).toDouble(),
      color: AppColors.primary,
      radius: 10,
      showTitle: false,
    ),
    PieChartSectionData(
      value: (100 - (stats.completionRate as num)).toDouble(),
      color: Colors.grey.shade100,
      radius: 10,
      showTitle: false,
    ),
  ];

  return Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
    child: Row(
      children: [
        SizedBox(
          width: 100, height: 100,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(PieChartData(
                sections: progressSections, // 🔥 Dùng biến đã khai báo
                startDegreeOffset: 270,
              )),
              Text(
                "${stats.completionRate.toInt()}%",
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Tỉ lệ hoàn thành", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                stats.completionRate > 70 ? "Thật tuyệt vời! Bạn đang làm rất tốt." : "Cố gắng lên! Bạn có thể làm tốt hơn nữa.",
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

  Widget _buildCategoryChart(dynamic stats) {
  if (stats.categoryStats.isEmpty) return const SizedBox();
  
  final List<Color> colors = [Colors.blue, Colors.purple, Colors.orange, Colors.red, Colors.teal];
  
  // 🔥 BƯỚC 1: Tạo một List rỗng với kiểu dữ liệu chuẩn xác
  final List<PieChartSectionData> sectionList = [];
  
  // 🔥 BƯỚC 2: Dùng vòng lặp for thay vì .map để đảm bảo kiểu dữ liệu trên Web
  final entries = stats.categoryStats.entries.toList();
  for (int i = 0; i < entries.length; i++) {
    final entry = entries[i];
    sectionList.add(
      PieChartSectionData(
        value: (entry.value as num).toDouble(),
        title: '${entry.value}',
        color: colors[i % colors.length],
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  return Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Phân bổ danh mục", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 30),
        SizedBox(
          height: 200,
          child: PieChart(PieChartData(
            sectionsSpace: 5,
            centerSpaceRadius: 40,
            sections: sectionList, // 🔥 Truyền list đã tạo ở trên vào đây
          )),
        ),
        const SizedBox(height: 20),
        // Chú thích (Legend)
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: List.generate(entries.length, (index) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 12, height: 12, decoration: BoxDecoration(color: colors[index % colors.length], shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text(entries[index].key, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            );
          }),
        )
      ],
    ),
  );
}

  Widget _buildDetailList(dynamic stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Chi tiết danh mục", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ...stats.categoryStats.entries.map((e) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.folder_open, color: AppColors.primary, size: 20)),
              const SizedBox(width: 12),
              Text(e.key, style: const TextStyle(fontWeight: FontWeight.w500)),
              const Spacer(),
              Text("${e.value} sự kiện", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ],
          ),
        )).toList(),
      ],
    );
  }
}