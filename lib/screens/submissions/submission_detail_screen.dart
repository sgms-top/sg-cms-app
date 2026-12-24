import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';

class SubmissionDetailScreen extends StatefulWidget {
  final String submissionId;
  const SubmissionDetailScreen({super.key, required this.submissionId});

  @override
  State<SubmissionDetailScreen> createState() => _SubmissionDetailScreenState();
}

class _SubmissionDetailScreenState extends State<SubmissionDetailScreen> {
  final SubmissionService _service = SubmissionService();
  final TextEditingController _noteCtrl = TextEditingController();

  SubmissionModel? _item;
  bool _loading = true;
  String? _error;

  static const _statuses = ['new', 'contacted', 'in_progress', 'resolved', 'spam'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.getSubmission(widget.submissionId);
      if (!mounted) return;
      setState(() {
        _item = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _updateStatus(String status) async {
    try {
      await _service.updateStatus(widget.submissionId, status);
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _addNote() async {
    final text = _noteCtrl.text.trim();
    if (text.isEmpty) return;
    try {
      await _service.addNote(widget.submissionId, text);
      _noteCtrl.clear();
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final user = Get.find<AuthController>().user.value;
    final canEdit = PermissionHelper.has(user, Permissions.submissionsEdit);

    return Scaffold(
      appBar: AppBar(title: Text(_item?.name ?? app.tr('submissions'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(
                  message: _error!,
                  retryLabel: app.tr('retry'),
                  onRetry: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  StatusBadge(label: _item!.status),
                                  if (canEdit)
                                    PopupMenuButton<String>(
                                      onSelected: _updateStatus,
                                      itemBuilder: (_) => _statuses
                                          .map(
                                            (s) => PopupMenuItem(
                                              value: s,
                                              child: Text(
                                                  StatusBadge.translate(s, app)),
                                            ),
                                          )
                                          .toList(),
                                      child: Chip(
                                        avatar: const Icon(Icons.edit_outlined,
                                            size: 16),
                                        label: Text(app.tr('update_status')),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (_item!.name != null)
                                _infoRow(app.tr('name'), _item!.name!),
                              if (_item!.email != null)
                                _infoRow(app.tr('email'), _item!.email!),
                              if (_item!.phone != null)
                                _infoRow(app.tr('phone'), _item!.phone!),
                              if (_item!.formName != null)
                                _infoRow(
                                    app.tr('form_label'), _item!.formName!),
                              if (_item!.serviceName != null)
                                _infoRow(app.tr('service_label'),
                                    _item!.serviceName!),
                              if (_item!.landingPageTitle != null)
                                _infoRow(app.tr('landing_page_label'),
                                    _item!.landingPageTitle!),
                              if (_item!.message != null &&
                                  _item!.message!.isNotEmpty) ...[
                                const Divider(height: 24),
                                Text(_item!.message!),
                              ],
                              if (_item!.payload.isNotEmpty) ...[
                                const Divider(height: 24),
                                ..._item!.payload.entries.map(
                                  (e) => _infoRow(
                                    e.key.replaceAll('_', ' '),
                                    LocalizedText.resolve(e.value) ?? '',
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        app.tr('internal_notes'),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _noteCtrl,
                              decoration: InputDecoration(
                                hintText: app.tr('add_note'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: _addNote,
                            icon: const Icon(Icons.send_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_item!.notes.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(app.tr('no_data')),
                          ),
                        )
                      else
                        ..._item!.notes.map(
                          (n) => Card(
                            child: ListTile(
                              title: Text(n.note),
                              subtitle: Text(
                                '${n.authorName ?? ''} • ${AppDateUtils.formatDateTime(n.createdAt)}',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
