import 'package:flutter/material.dart';
import '../../config/app_config.dart';

// --- WIDGET CHỌN MÀU ---
class EventColorPicker extends StatefulWidget {
  final Color selectedColor;
  final Function(Color) onColorSelected;

  const EventColorPicker({
    super.key,
    required this.selectedColor,
    required this.onColorSelected,
  });

  @override
  State<EventColorPicker> createState() => _EventColorPickerState();
}

class _EventColorPickerState extends State<EventColorPicker> {
  final ScrollController _scrollController = ScrollController();
  final double _itemWidth = 56.0; // 44px + 12px padding
  bool _hasInitialScrolled = false;

  void _scrollToIndex(int index, double viewportWidth, {bool animate = true}) {
    if (!_scrollController.hasClients || index < 0) return;

    // Công thức tính để đưa item vào giữa: (vị trí item + nửa item) - (nửa màn hình)
    double targetOffset = (index * _itemWidth + (_itemWidth / 2)) - (viewportWidth / 2);
    targetOffset = targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent);

    if (animate) {
      _scrollController.animateTo(targetOffset,
          duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic);
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final viewportWidth = constraints.maxWidth;

      // Tự động cuộn lần đầu khi mở
      if (!_hasInitialScrolled) {
        _hasInitialScrolled = true;
        int index = AppColors.eventColors.indexOf(widget.selectedColor);
        if (index != -1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToIndex(index, viewportWidth, animate: false);
          });
        }
      }

      return SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: AppColors.eventColors.asMap().entries.map((entry) {
            int index = entry.key;
            Color color = entry.value;
            bool isSelected = widget.selectedColor == color;

            return GestureDetector(
              onTap: () {
                widget.onColorSelected(color);
                _scrollToIndex(index, viewportWidth);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? const Color.fromARGB(255, 99, 26, 117) : Colors.transparent,
                      width: 3.5,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    });
  }
}
// --- WIDGET CHỌN NỀN ---
class EventBackgroundPicker extends StatefulWidget {
  final String? selectedBackground;
  final Function(String?) onBackgroundSelected;

  const EventBackgroundPicker({
    super.key,
    required this.selectedBackground,
    required this.onBackgroundSelected,
  });

  @override
  State<EventBackgroundPicker> createState() => _EventBackgroundPickerState();
}

class _EventBackgroundPickerState extends State<EventBackgroundPicker> {
  final ScrollController _scrollController = ScrollController();
  final double _itemWidth = 56.0;
  bool _hasInitialScrolled = false;

  void _scrollToIndex(int index, double viewportWidth, {bool animate = true}) {
    if (!_scrollController.hasClients) return;
    double targetOffset = (index * _itemWidth + (_itemWidth / 2)) - (viewportWidth / 2);
    targetOffset = targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent);

    if (animate) {
      _scrollController.animateTo(targetOffset,
          duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic);
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final viewportWidth = constraints.maxWidth;

      // Tính toán index để cuộn ban đầu
      if (!_hasInitialScrolled) {
        _hasInitialScrolled = true;
        int index = 0; // Mặc định là ô "None"
        if (widget.selectedBackground != null) {
          index = AppColors.backgroundImages.indexWhere((img) => img.id == widget.selectedBackground) + 1;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToIndex(index, viewportWidth, animate: false);
        });
      }

      return SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Ô None (X)
            _buildItem(
              isSelected: widget.selectedBackground == null,
              onTap: () {
                widget.onBackgroundSelected(null);
                _scrollToIndex(0, viewportWidth);
              },
              child: const Center(child: Text('X', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey))),
            ),
            // Danh sách ảnh
            ...AppColors.backgroundImages.asMap().entries.map((entry) {
              int index = entry.key + 1; // +1 vì có ô None ở đầu
              final bg = entry.value;
              bool isSelected = widget.selectedBackground == bg.id;

              return _buildItem(
                isSelected: isSelected,
                onTap: () {
                  widget.onBackgroundSelected(bg.id);
                  _scrollToIndex(index, viewportWidth);
                },
                child: Image.asset(bg.path, fit: BoxFit.cover),
              );
            }),
          ],
        ),
      );
    });
  }

  Widget _buildItem({required bool isSelected, required VoidCallback onTap, required Widget child}) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              border: Border.all(color: isSelected ? const Color.fromARGB(255, 99, 26, 117) : Colors.grey[300]!, width: 3.5),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// --- WIDGET 3: THANH ĐỘ MỜ (OPACITY SLIDER) ---
class EventOpacitySlider extends StatelessWidget {
  final double opacity;
  final String label;
  final double labelWidth;
  final double fontSize;
  final ValueChanged<double> onChanged;

  const EventOpacitySlider({
    super.key,
    required this.opacity,
    required this.label,
    required this.onChanged,
    this.labelWidth = 100, // Giá trị mặc định cho EventDetail
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: labelWidth,
          child: Text(label, style: TextStyle(fontSize: fontSize)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Slider(
            value: opacity,
            min: 0.0,
            max: 1.0,
            divisions: 10,
            label: '${(opacity * 100).round()}%',
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 45,
          child: Text(
            '${(opacity * 100).round()}%',
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}