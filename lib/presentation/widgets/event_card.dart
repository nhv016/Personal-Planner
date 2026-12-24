import 'package:flutter/material.dart';
import '../../config/app_config.dart';

class EventCard extends StatelessWidget {
  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final String id;

  const EventCard({
    Key? key,
    required this.id,
    required this.title,
    required this.startTime,
    required this.endTime,
    required this.color,
    required this.onTap,
    this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isPast = endTime.isBefore(DateTime.now());

    return Dismissible(
      key: ValueKey(id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete?.call(),
      background: Container(
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.md),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: InkWell(
        onTap: onTap, // ✅ TAP ĐẶT Ở ĐÂY
        borderRadius: BorderRadius.circular(AppRadii.md),
        
child: Opacity(
  opacity: isPast ? 0.5 : 1.0,
  child: Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      border: Border(
        left: BorderSide(color: color, width: 4),
      ),
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isPast ? Colors.grey : Colors.black,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}'
                ' - '
                '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
        ),
      ],
    ),
  ),
),
      ),
    );
  }
}
