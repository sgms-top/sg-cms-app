import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;

  const StatusBadge({super.key, required this.label, this.color});

  static Color colorForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'done':
      case 'resolved':
      case 'published':
      case 'approved':
        return const Color(0xFF10B981);
      case 'scheduled':
      case 'awaiting_review':
      case 'awaiting-review':
        return const Color(0xFF8B5CF6);
      case 'revision':
        return const Color(0xFFF97316);
      case 'in_progress':
      case 'in-progress':
      case 'in_review':
      case 'in-review':
      case 'review':
      case 'contacted':
      case 'visible':
        return const Color(0xFF2563EB);
      case 'urgent':
      case 'high':
      case 'rejected':
      case 'cancelled':
      case 'spam':
        return const Color(0xFFEF4444);
      case 'medium':
      case 'pending':
      case 'new':
        return const Color(0xFFF59E0B);
      case 'draft':
      default:
        return const Color(0xFF64748B);
    }
  }

  static String translate(String raw, AppController app) {
    final key = raw.toLowerCase().replaceAll('-', '_');
    final statusKey = 'status_$key';
    final statusTr = app.tr(statusKey);
    if (statusTr != statusKey) return statusTr;

    final prioKey = 'priority_$key';
    final prioTr = app.tr(prioKey);
    if (prioTr != prioKey) return prioTr;

    return raw.replaceAll('_', ' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final c = color ?? colorForStatus(label);
    return Obx(
      () => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: c.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              translate(label, app),
              style: TextStyle(
                color: c,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
