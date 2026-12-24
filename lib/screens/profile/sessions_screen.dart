import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/widgets/widgets.dart';

class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final ctrl = Get.put(SessionsController());

    return Obx(
      () => Scaffold(
        appBar: AppBar(title: Text(app.tr('active_sessions'))),
        body: ctrl.isLoading.value
            ? const Center(child: CircularProgressIndicator())
            : ctrl.error.value != null
                ? ErrorView(
                    message: ctrl.error.value!,
                    retryLabel: app.tr('retry'),
                    onRetry: ctrl.load,
                  )
                : ctrl.sessions.isEmpty
                    ? EmptyState(
                        icon: Icons.devices_rounded,
                        message: app.tr('no_data'),
                      )
                    : RefreshIndicator(
                        onRefresh: ctrl.load,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: ctrl.sessions.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final s = ctrl.sessions[i];
                            final subtitleParts = <String>[
                              if (s.ipAddress != null &&
                                  s.ipAddress!.isNotEmpty)
                                s.ipAddress!,
                              if (s.lastUsedAt != null &&
                                  s.lastUsedAt!.isNotEmpty)
                                AppDateUtils.formatDateTime(s.lastUsedAt)
                              else if (s.createdAt != null &&
                                  s.createdAt!.isNotEmpty)
                                AppDateUtils.formatDateTime(s.createdAt),
                            ];

                            return Card(
                              child: ListTile(
                                leading: Icon(
                                  s.isMobile
                                      ? Icons.smartphone_rounded
                                      : Icons.laptop_mac_rounded,
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        s.type.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: subtitleParts.isNotEmpty
                                    ? Text(subtitleParts.join(' • '))
                                    : null,
                                trailing: s.isCurrent
                                    ? Chip(
                                        label: Text(app.tr('current_device')))
                                    : TextButton(
                                        onPressed: () async {
                                          final confirm =
                                              await showDialog<bool>(
                                            context: context,
                                            builder: (dialogCtx) => AlertDialog(
                                              title: Text(app.tr('revoke')),
                                              content: Text(
                                                  app.tr('delete_confirm')),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          dialogCtx, false),
                                                  child: Text(app.tr('cancel')),
                                                ),
                                                FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          dialogCtx, true),
                                                  child: Text(app.tr('revoke')),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirm != true) return;
                                          await ctrl.revokeSession(s.id);
                                        },
                                        child: Text(
                                          app.tr('revoke'),
                                          style: const TextStyle(
                                              color: Colors.red),
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}
