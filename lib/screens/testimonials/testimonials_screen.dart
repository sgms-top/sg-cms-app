import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/widgets/widgets.dart';

class TestimonialsScreen extends StatelessWidget {
  const TestimonialsScreen({super.key});

  Future<void> _openEditSheet(
    BuildContext context,
    TestimonialsController ctrl,
    TestimonialModel item,
    AppController app,
    bool canEdit,
    bool canDelete,
  ) async {
    bool isVisible = item.isVisible;
    bool isLegalApproved = item.isLegalApproved;
    int rating = item.rating.clamp(1, 5);
    final sortCtrl = TextEditingController(text: '${item.sortOrder}');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  item.clientName,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                if (item.clientTitle != null && item.clientTitle!.isNotEmpty)
                  Text(
                    item.clientTitle!,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                if (item.clientEmail != null && item.clientEmail!.isNotEmpty)
                  Text(
                    '${item.clientEmail}${item.clientPhone != null ? ' • ${item.clientPhone}' : ''}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                const SizedBox(height: 10),
                Text(item.quote),
                const Divider(height: 24),
                if (canEdit) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(app.tr('legal_approved')),
                    value: isLegalApproved,
                    onChanged: (v) =>
                        setSheetState(() => isLegalApproved = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(app.tr('visible')),
                    value: isVisible,
                    onChanged: (v) => setSheetState(() => isVisible = v),
                  ),
                  Row(
                    children: [
                      Text(app.tr('rating')),
                      const Spacer(),
                      ...List.generate(
                        5,
                        (idx) => IconButton(
                          icon: Icon(
                            idx < rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: Colors.amber,
                          ),
                          onPressed: () =>
                              setSheetState(() => rating = idx + 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: sortCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        InputDecoration(labelText: app.tr('sort_order')),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await ctrl.updateTestimonial(
                        item.id,
                        isVisible: isVisible,
                        isLegalApproved: isLegalApproved,
                        rating: rating,
                        sortOrder: int.tryParse(sortCtrl.text),
                      );
                    },
                    child: Text(app.tr('save')),
                  ),
                ],
                if (canDelete) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: ctx,
                        builder: (dialogCtx) => AlertDialog(
                          title: Text(app.tr('delete')),
                          content: Text(app.tr('delete_confirm')),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogCtx, false),
                              child: Text(app.tr('cancel')),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(dialogCtx, true),
                              child: Text(app.tr('delete')),
                            ),
                          ],
                        ),
                      );
                      if (confirm != true) return;
                      if (ctx.mounted) Navigator.pop(ctx);
                      await ctrl.deleteTestimonial(item.id);
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(app.tr('delete')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final auth = Get.find<AuthController>();
    final ctrl = Get.put(TestimonialsController());

    return Obx(() {
      final user = auth.user.value;
      final canEdit = PermissionHelper.hasAny(
          user, [Permissions.testimonialsEdit, Permissions.testimonialsManage]);
      final canDelete = PermissionHelper.hasAny(user,
          [Permissions.testimonialsDelete, Permissions.testimonialsManage]);

      return Scaffold(
        appBar: AppBar(title: Text(app.tr('testimonials'))),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: ctrl.searchCtrl,
                decoration: InputDecoration(
                  hintText: app.tr('search'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onSubmitted: (_) => ctrl.load(),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  ChoiceChip(
                    label: Text(app.tr('all')),
                    selected: ctrl.filter.value == 'all',
                    onSelected: (_) => ctrl.setFilter('all'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(app.tr('needs_action')),
                    selected: ctrl.filter.value == 'needs_action',
                    onSelected: (_) => ctrl.setFilter('needs_action'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(app.tr('legal_approved')),
                    selected: ctrl.filter.value == 'approved',
                    onSelected: (_) => ctrl.setFilter('approved'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(app.tr('visible')),
                    selected: ctrl.filter.value == 'visible',
                    onSelected: (_) => ctrl.setFilter('visible'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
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
                              icon: Icons.star_outline_rounded,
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
                                  final t = ctrl.items[i];
                                  return Card(
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.all(14),
                                      title: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              t.clientName,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                          StatusBadge(
                                            label: t.isPublic
                                                ? 'published'
                                                : 'pending',
                                          ),
                                        ],
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (t.clientTitle != null &&
                                              t.clientTitle!.isNotEmpty)
                                            Text(
                                              t.clientTitle!,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          const SizedBox(height: 4),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              ...List.generate(
                                                5,
                                                (idx) => Icon(
                                                  idx < t.rating
                                                      ? Icons.star_rounded
                                                      : Icons
                                                          .star_border_rounded,
                                                  size: 16,
                                                  color: Colors.amber,
                                                ),
                                              ),
                                              if (t.isLegalApproved)
                                                const StatusBadge(
                                                  label: 'approved',
                                                  color: Color(0xFF10B981),
                                                ),
                                              if (t.isVisible)
                                                const StatusBadge(
                                                  label: 'visible',
                                                  color: Color(0xFF2563EB),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(t.quote,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                      onTap: () => _openEditSheet(
                                        context,
                                        ctrl,
                                        t,
                                        app,
                                        canEdit,
                                        canDelete,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      );
    });
  }
}
