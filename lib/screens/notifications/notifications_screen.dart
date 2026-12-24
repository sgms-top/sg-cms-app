import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/widgets/widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final ctrl = Get.put(NotificationsController());
    final cs = Theme.of(context).colorScheme;

    return Obx(
      () => Scaffold(
        appBar: AppBar(
          title: Text(app.tr('notifications')),
          actions: [
            TextButton(
              onPressed: ctrl.markAllRead,
              child: Text(app.tr('mark_all_read')),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  FilterChip(
                    label: Text(app.tr('unread_only')),
                    selected: ctrl.unreadOnly.value,
                    onSelected: ctrl.toggleUnreadOnly,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ctrl.isLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : ctrl.error.value != null
                      ? ErrorView(
                          message: ctrl.error.value!,
                          retryLabel: app.tr('retry'),
                          onRetry: ctrl.load,
                        )
                      : ctrl.items.isEmpty
                          ? EmptyState(
                              icon: Icons.notifications_none_rounded,
                              message: app.tr('no_data'),
                            )
                          : RefreshIndicator(
                              onRefresh: ctrl.load,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: ctrl.items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final n = ctrl.items[i];
                                  return Card(
                                    color: n.isRead
                                        ? null
                                        : cs.primaryContainer
                                            .withValues(alpha: 0.25),
                                    child: ListTile(
                                      leading: Icon(
                                        n.isRead
                                            ? Icons.notifications_none_rounded
                                            : Icons
                                                .notifications_active_rounded,
                                        color:
                                            n.isRead ? cs.outline : cs.primary,
                                      ),
                                      title: Text(
                                        n.title,
                                        style: TextStyle(
                                          fontWeight: n.isRead
                                              ? FontWeight.normal
                                              : FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (n.body.isNotEmpty) Text(n.body),
                                          const SizedBox(height: 4),
                                          Text(
                                            AppDateUtils.formatDateTime(
                                                n.createdAt),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                      onTap: n.isRead
                                          ? null
                                          : () => ctrl.markAsRead(n.id),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
