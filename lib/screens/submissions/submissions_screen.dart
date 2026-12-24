import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/widgets/widgets.dart';
import 'submission_detail_screen.dart';

class SubmissionsScreen extends StatefulWidget {
  final bool embedded;
  final int initialTab;
  const SubmissionsScreen({
    super.key,
    this.embedded = false,
    this.initialTab = 0,
  });

  @override
  State<SubmissionsScreen> createState() => _SubmissionsScreenState();
}

class _SubmissionsScreenState extends State<SubmissionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();

    return Obx(() {
      final tabBar = TabBar(
        controller: _tabCtrl,
        tabs: [
          Tab(text: app.tr('submissions')),
          Tab(text: app.tr('inquiries')),
        ],
      );

      final view = TabBarView(
        controller: _tabCtrl,
        children: const [
          _SubmissionsListTab(isInquiry: false),
          _SubmissionsListTab(isInquiry: true),
        ],
      );

      if (widget.embedded) {
        return Column(
          children: [
            Material(
              color: Theme.of(context).appBarTheme.backgroundColor,
              child: tabBar,
            ),
            Expanded(child: view),
          ],
        );
      }

      return Scaffold(
        appBar: AppBar(
          title: Text(app.tr('inbox')),
          bottom: tabBar,
        ),
        body: view,
      );
    });
  }
}

class _SubmissionsListTab extends StatelessWidget {
  final bool isInquiry;
  const _SubmissionsListTab({required this.isInquiry});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final tag = isInquiry ? 'inquiries' : 'submissions';
    final ctrl = Get.isRegistered<SubmissionsController>(tag: tag)
        ? Get.find<SubmissionsController>(tag: tag)
        : Get.put(SubmissionsController(isInquiry: isInquiry), tag: tag);

    return Obx(
      () => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrl.searchCtrl,
                    decoration: InputDecoration(
                      hintText: app.tr('search'),
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                    onSubmitted: (_) => ctrl.load(),
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  onSelected: ctrl.setStatusFilter,
                  itemBuilder: (_) => [
                    PopupMenuItem(value: '', child: Text(app.tr('all'))),
                    ...SubmissionsController.statuses.map(
                      (s) => PopupMenuItem(
                        value: s,
                        child: Text(StatusBadge.translate(s, app)),
                      ),
                    ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.filter_list_rounded, size: 16),
                    label: Text(
                      ctrl.statusFilter.value != null
                          ? StatusBadge.translate(ctrl.statusFilter.value!, app)
                          : app.tr('status'),
                    ),
                  ),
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
                            icon: Icons.inbox_outlined,
                            message: app.tr('no_data'),
                          )
                        : RefreshIndicator(
                            onRefresh: ctrl.load,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: ctrl.items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final item = ctrl.items[i];
                                return Card(
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(14),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.name ??
                                                item.email ??
                                                item.formName ??
                                                '#${item.id}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        StatusBadge(label: item.status),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (item.subject != null &&
                                            item.subject!.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(item.subject!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis),
                                        ],
                                        if (item.message != null &&
                                            item.message!.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(item.message!,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis),
                                        ],
                                        const SizedBox(height: 6),
                                        Text(
                                          [
                                            item.formName,
                                            AppDateUtils.formatDateTime(
                                                item.createdAt),
                                          ]
                                              .where((e) =>
                                                  e != null && e.isNotEmpty)
                                              .join(' • '),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                    onTap: () async {
                                      await Get.to(
                                        () => SubmissionDetailScreen(
                                            submissionId: item.id),
                                      );
                                      ctrl.load(silent: true);
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
