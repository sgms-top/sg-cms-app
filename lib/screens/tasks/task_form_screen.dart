import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';

class TaskFormScreen extends StatefulWidget {
  final TaskModel? task;
  const TaskFormScreen({super.key, this.task});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _service = TaskService();

  late final TabController _tabCtrl;

  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _hoursCtrl;
  DateTime? _dueAt;
  String? _selectedStage;
  String _priority = 'medium';
  final List<File> _files = [];

  TaskMetaModel? _meta;
  bool _loadingMeta = false;
  String _assignmentType = 'single';
  String? _selectedUserId;
  final Set<String> _selectedUserIds = {};
  final TextEditingController _groupSearchCtrl = TextEditingController();
  String _groupSearchQuery = '';
  String? _selectedRoleId;
  final List<_ExternalDraft> _externals = [];

  final TextEditingController _missionCtrl = TextEditingController();
  final List<_MissionDraft> _missions = [];

  bool _saving = false;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _isEdit ? 2 : 3, vsync: this);
    _tabCtrl.addListener(() {
      if (_tabCtrl.indexIsChanging) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
      if (mounted) setState(() {});
    });

    _titleCtrl = TextEditingController(text: widget.task?.title ?? '');
    _descCtrl = TextEditingController(text: widget.task?.description ?? '');
    _hoursCtrl = TextEditingController(
      text: widget.task?.estimatedHours != null
          ? '${widget.task!.estimatedHours}'
          : '',
    );

    if (widget.task != null) {
      const manual = ['in_review', 'revision', 'completed'];
      _selectedStage = manual.contains(widget.task!.displayStage)
          ? widget.task!.displayStage
          : null;
      _priority = ['low', 'medium', 'high'].contains(widget.task!.priority)
          ? widget.task!.priority
          : 'medium';
      if (widget.task!.dueAt != null) {
        _dueAt = DateTime.tryParse(widget.task!.dueAt!);
      }
      for (final m in widget.task!.subtasks) {
        _missions.add(_MissionDraft.fromModel(m));
      }
    }

    _loadMeta();
  }

  Future<void> _loadMeta() async {
    setState(() => _loadingMeta = true);
    try {
      final meta = await _service.getMeta();
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _loadingMeta = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMeta = false);
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _hoursCtrl.dispose();
    _groupSearchCtrl.dispose();
    _missionCtrl.dispose();
    for (final e in _externals) {
      e.dispose();
    }
    for (final m in _missions) {
      m.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt ?? now),
    );
    setState(() {
      _dueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 23,
        time?.minute ?? 59,
      );
    });
  }

  Future<void> _pickFiles() async {
    final res = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (res == null) return;
    final picked = res.files
        .where((f) => f.path != null)
        .map((f) => File(f.path!))
        .toList();
    setState(() {
      for (final f in picked) {
        if (_files.length < 10) _files.add(f);
      }
    });
  }

  void _addExternalRow() {
    setState(() => _externals.add(_ExternalDraft()));
  }

  void _removeExternalRow(int idx) {
    setState(() {
      _externals[idx].dispose();
      _externals.removeAt(idx);
    });
  }

  void _addMission() {
    final text = _missionCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _missions.add(_MissionDraft(title: text));
      _missionCtrl.clear();
    });
  }

  void _removeMission(int idx) {
    setState(() {
      _missions[idx].dispose();
      _missions.removeAt(idx);
    });
  }

  void _addSubItemInline(int missionIdx) {
    final draft = _missions[missionIdx];
    final text = draft.subInputCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      draft.items.add(_SubItemDraft(text: text));
      draft.subInputCtrl.clear();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      _tabCtrl.animateTo(0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Get.find<AppController>().tr('required_field')),
        ),
      );
      return;
    }

    final validExternals = _externals
        .where((e) => e.nameCtrl.text.trim().isNotEmpty)
        .map((e) => {
              'name': e.nameCtrl.text.trim(),
              if (e.emailCtrl.text.trim().isNotEmpty)
                'email': e.emailCtrl.text.trim(),
            })
        .toList();

    if (!_isEdit && _assignmentType == 'external' && validExternals.isEmpty) {
      _tabCtrl.animateTo(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Get.find<AppController>().tr('external_required_msg')),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final hours = double.tryParse(_hoursCtrl.text.trim());
      final dueIso = _dueAt?.toIso8601String();

      final missionModels = _missions
          .where((m) => m.titleCtrl.text.trim().isNotEmpty)
          .map((m) => m.toModel())
          .toList();

      if (_isEdit) {
        await _service.updateTask(
          widget.task!.id,
          title: title,
          description: _descCtrl.text.trim(),
          stage: widget.task!.canChangeStageManually ? _selectedStage : null,
          priority: _priority,
          dueAt: dueIso,
          estimatedHours: hours,
          subtasks: missionModels,
        );
      } else {
        await _service.createTask(
          title: title,
          description: _descCtrl.text.trim(),
          dueAt: dueIso,
          estimatedHours: hours,
          priority: _priority,
          assignmentType: _assignmentType,
          userId: _selectedUserId,
          userIds: _selectedUserIds.toList(),
          roleId: _selectedRoleId,
          externals: validExternals,
          subtasks: missionModels,
          files: _files,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _sectionLabel(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;
    final lastTab = _tabCtrl.length - 1;
    final currentTab = _tabCtrl.index;
    final primaryBtnColor = isDark ? const Color(0xFF3B82F6) : brand.primary;

    final steps = _isEdit
        ? [
            (Icons.description_outlined, app.tr('tab_basic_details')),
            (Icons.checklist_rounded, app.tr('missions')),
          ]
        : [
            (Icons.description_outlined, app.tr('tab_basic_details')),
            (Icons.group_outlined, app.tr('team')),
            (Icons.checklist_rounded, app.tr('missions')),
          ];

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: brand.heroGradient,
              boxShadow: [
                BoxShadow(
                  color: brand.primary.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRect(
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: CustomPaint(
                      painter: BrandOverlayPainter(opacityScale: 0.72),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 16, 16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  _isEdit
                                      ? app.tr('edit')
                                      : app.tr('assign_new_task'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${currentTab + 1} / ${_tabCtrl.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 8),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Row(
                                children: List.generate(steps.length, (i) {
                                  final active = i == currentTab;
                                  final (icon, label) = steps[i];
                                  return Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _tabCtrl.animateTo(i),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        curve: Curves.easeOutCubic,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 9, horizontal: 6),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? Colors.white
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              icon,
                                              size: 15,
                                              color: active
                                                  ? const Color(0xFF0F172A)
                                                  : Colors.white
                                                      .withValues(alpha: 0.82),
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: active
                                                      ? FontWeight.w800
                                                      : FontWeight.w600,
                                                  color: active
                                                      ? const Color(0xFF0F172A)
                                                      : Colors.white.withValues(
                                                          alpha: 0.85),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: Form(
              key: _formKey,
              child: TabBarView(
                controller: _tabCtrl,
                children: _isEdit
                    ? [
                        _buildBasicTab(app, isDark),
                        _buildMissionsTab(app, isDark, primaryBtnColor),
                      ]
                    : [
                        _buildBasicTab(app, isDark),
                        _buildTeamTab(app, isDark, primaryBtnColor),
                        _buildMissionsTab(app, isDark, primaryBtnColor),
                      ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.07),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                if (currentTab > 0)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _saving
                        ? null
                        : () => _tabCtrl.animateTo(currentTab - 1),
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: Text(app.tr('previous')),
                  )
                else
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: Text(
                      app.tr('cancel'),
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const Spacer(),
                if (currentTab < lastTab)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryBtnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _saving
                        ? null
                        : () => _tabCtrl.animateTo(currentTab + 1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          app.tr('next'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded, size: 17),
                      ],
                    ),
                  )
                else
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryBtnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _saving ? null : _submit,
                    icon: _saving
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      _isEdit ? app.tr('save') : app.tr('assign_task'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBasicTab(AppController app, bool isDark) {
    final cs = Theme.of(context).colorScheme;
    final priorities = _meta?.priorities ?? const ['low', 'medium', 'high'];
    final manualStages =
        _meta?.manualStages ?? const ['in_review', 'revision', 'completed'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel(
                  context,
                  icon: Icons.edit_note_rounded,
                  title: app.tr('tab_basic_details'),
                  color: const Color(0xFF38BDF8),
                ),
                const SizedBox(height: 16),
                _fieldLabel(context, '${app.tr('title')} *'),
                TextFormField(
                  controller: _titleCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: app.tr('title'),
                    prefixIcon: const Icon(Icons.title_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 16),
                _fieldLabel(context, app.tr('description')),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: app.tr('description'),
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel(
                  context,
                  icon: Icons.tune_rounded,
                  title: app.tr('priority'),
                  color: const Color(0xFFF59E0B),
                ),
                const SizedBox(height: 14),
                Row(
                  children: List.generate(priorities.length, (i) {
                    final p = priorities[i];
                    final selected = _priority == p;
                    final pColor = StatusBadge.colorForStatus(p);
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: i == priorities.length - 1 ? 0 : 8,
                        ),
                        child: GestureDetector(
                          onTap: () => setState(() => _priority = p),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: selected
                                  ? pColor.withValues(alpha: 0.16)
                                  : cs.onSurface
                                      .withValues(alpha: isDark ? 0.05 : 0.04),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: selected
                                    ? pColor
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: pColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  StatusBadge.translate(p, app),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected
                                        ? pColor
                                        : cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel(context, app.tr('estimated_hours')),
                          TextFormField(
                            controller: _hoursCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              prefixIcon:
                                  Icon(Icons.schedule_rounded, size: 19),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel(context, app.tr('due_date')),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: _pickDeadline,
                            child: Container(
                              height: 52,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .inputDecorationTheme
                                    .fillColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: cs.outline.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 17,
                                    color: _dueAt != null
                                        ? const Color(0xFF38BDF8)
                                        : cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _dueAt != null
                                          ? DateFormat('yyyy-MM-dd HH:mm')
                                              .format(_dueAt!)
                                          : '—',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: _dueAt != null
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _dueAt != null
                                            ? cs.onSurface
                                            : cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  if (_dueAt != null)
                                    GestureDetector(
                                      onTap: () =>
                                          setState(() => _dueAt = null),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 17,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_isEdit && widget.task!.canChangeStageManually) ...[
                  const SizedBox(height: 16),
                  _fieldLabel(context, app.tr('stage')),
                  DropdownButtonFormField<String>(
                    initialValue: manualStages.contains(_selectedStage)
                        ? _selectedStage
                        : null,
                    decoration: InputDecoration(
                      hintText: StatusBadge.translate(
                        widget.task!.displayStage,
                        app,
                      ),
                    ),
                    items: manualStages
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(StatusBadge.translate(s, app)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      setState(() => _selectedStage = v);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),

        if (!_isEdit) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel(
                    context,
                    icon: Icons.attach_file_rounded,
                    title: '${app.tr('attachments')} (${_files.length}/10)',
                    color: const Color(0xFF8B5CF6),
                    trailing: TextButton.icon(
                      onPressed: _files.length >= 10 ? null : _pickFiles,
                      icon: const Icon(Icons.upload_file_rounded, size: 17),
                      label: Text(
                        app.tr('pick_file'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (_files.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...List.generate(_files.length, (i) {
                      final f = _files[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: cs.onSurface
                              .withValues(alpha: isDark ? 0.05 : 0.04),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.insert_drive_file_outlined,
                              size: 19,
                              color: Color(0xFF8B5CF6),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                f.path.split('/').last,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => setState(() => _files.removeAt(i)),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTeamTab(
      AppController app, bool isDark, Color primaryBtnColor) {
    final cs = Theme.of(context).colorScheme;
    final users = _meta?.users ?? [];
    final roles = _meta?.roles ?? [];

    final types = [
      ('single', Icons.person_outline_rounded, app.tr('assign_single')),
      ('group', Icons.groups_outlined, app.tr('assign_group')),
      ('role', Icons.badge_outlined, app.tr('assign_role')),
      ('external', Icons.public_rounded, app.tr('assign_external')),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        if (_loadingMeta)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(),
          ),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel(
                  context,
                  icon: Icons.assignment_ind_outlined,
                  title: app.tr('assign_to'),
                  color: const Color(0xFF38BDF8),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 3.1,
                  children: types.map((t) {
                    final (val, icon, label) = t;
                    final selected = _assignmentType == val;
                    return GestureDetector(
                      onTap: () => setState(() => _assignmentType = val),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? primaryBtnColor.withValues(alpha: 0.16)
                              : cs.onSurface
                                  .withValues(alpha: isDark ? 0.05 : 0.04),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: selected
                                ? primaryBtnColor
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icon,
                              size: 16,
                              color: selected
                                  ? primaryBtnColor
                                  : cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: selected
                                      ? primaryBtnColor
                                      : cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                if (_assignmentType == 'single') ...[
                  _fieldLabel(context, app.tr('single_employee')),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedUserId,
                    decoration: InputDecoration(
                      hintText: app.tr('single_employee'),
                      prefixIcon:
                          const Icon(Icons.person_outline_rounded, size: 20),
                    ),
                    items: users
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.id,
                            child: Text(u.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedUserId = v),
                  ),
                ],

                if (_assignmentType == 'group') ...[
                  _fieldLabel(
                    context,
                    '${app.tr('select_employees')} (${_selectedUserIds.length})',
                  ),
                  TextField(
                    controller: _groupSearchCtrl,
                    onChanged: (v) =>
                        setState(() => _groupSearchQuery = v.trim()),
                    decoration: InputDecoration(
                      hintText: app.tr('search_employees'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _groupSearchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _groupSearchCtrl.clear();
                                setState(() => _groupSearchQuery = '');
                              },
                            )
                          : null,
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Builder(
                    builder: (_) {
                      final q = _groupSearchQuery.toLowerCase();
                      final filtered = q.isEmpty
                          ? users
                          : users.where((u) {
                              final nameMatch =
                                  u.name.toLowerCase().contains(q);
                              final emailMatch = (u.email ?? '')
                                  .toLowerCase()
                                  .contains(q);
                              return nameMatch || emailMatch;
                            }).toList();

                      if (filtered.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            app.tr('no_data'),
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                        );
                      }

                      return Column(
                        children: filtered.map((u) {
                          final checked = _selectedUserIds.contains(u.id);
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: checked,
                            title: Text(
                              u.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: u.email != null
                                ? Text(
                                    u.email!,
                                    style: const TextStyle(fontSize: 12),
                                  )
                                : null,
                            onChanged: (v) {
                              setState(() {
                                if (v == true) {
                                  _selectedUserIds.add(u.id);
                                } else {
                                  _selectedUserIds.remove(u.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],

                if (_assignmentType == 'role') ...[
                  _fieldLabel(context, app.tr('entire_role')),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedRoleId,
                    decoration: InputDecoration(
                      hintText: app.tr('entire_role'),
                      prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                    ),
                    items: roles
                        .map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(r.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedRoleId = v),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel(
                  context,
                  icon: Icons.public_rounded,
                  title: '${app.tr('externals')} (${_externals.length})',
                  color: const Color(0xFF14B8A6),
                  trailing: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _addExternalRow,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(
                      app.tr('add_external_person'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_externals.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Center(
                      child: Text(
                        app.tr('no_externals'),
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  ...List.generate(_externals.length, (i) {
                    final ext = _externals[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.onSurface
                            .withValues(alpha: isDark ? 0.05 : 0.03),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: ext.nameCtrl,
                                  decoration: InputDecoration(
                                    labelText: '${app.tr('name')} *',
                                    prefixIcon: const Icon(
                                        Icons.person_outline_rounded,
                                        size: 19),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Color(0xFFEF4444),
                                ),
                                onPressed: () => _removeExternalRow(i),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: ext.emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: app.tr('email'),
                              prefixIcon: const Icon(
                                  Icons.alternate_email_rounded,
                                  size: 19),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMissionsTab(
      AppController app, bool isDark, Color primaryBtnColor) {
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _missionCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: app.tr('mission_heading_hint'),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                    ),
                    onSubmitted: (_) => _addMission(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryBtnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _addMission,
                    child: Text(
                      app.tr('add_mission'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        if (_missions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
              child: Column(
                children: [
                  Icon(
                    Icons.checklist_rounded,
                    size: 40,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    app.tr('no_data'),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderStart: (_) => FocusScope.of(context).unfocus(),
            itemCount: _missions.length,
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final item = _missions.removeAt(oldIndex);
                _missions.insert(newIndex, item);
              });
            },
            itemBuilder: (context, i) {
              final m = _missions[i];
              return Card(
                key: ValueKey(m.id),
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: Icon(
                                Icons.drag_indicator_rounded,
                                size: 20,
                                color: cs.onSurfaceVariant
                                    .withValues(alpha: 0.65),
                              ),
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: cs.onSurface
                                  .withValues(alpha: isDark ? 0.10 : 0.07),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: m.titleCtrl,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 19,
                              color: Color(0xFFEF4444),
                            ),
                            onPressed: () => _removeMission(i),
                          ),
                        ],
                      ),

                      if (m.items.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 26),
                          child: Material(
                            color: Colors.transparent,
                            child: ReorderableListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              buildDefaultDragHandles: false,
                              onReorderStart: (_) =>
                                  FocusScope.of(context).unfocus(),
                              itemCount: m.items.length,
                              onReorderItem: (oldIdx, newIdx) {
                                setState(() {
                                  final sub = m.items.removeAt(oldIdx);
                                  m.items.insert(newIdx, sub);
                                });
                              },
                              itemBuilder: (context, j) {
                                final sub = m.items[j];
                                return Container(
                                  key: ValueKey('sub_${m.id}_${sub.id}'),
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: cs.onSurface.withValues(
                                        alpha: isDark ? 0.05 : 0.04),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      ReorderableDragStartListener(
                                        index: j,
                                        child: Padding(
                                          padding:
                                              const EdgeInsetsDirectional.only(
                                                  end: 4),
                                          child: Icon(
                                            Icons.drag_indicator_rounded,
                                            size: 17,
                                            color: cs.onSurfaceVariant
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: Checkbox(
                                          visualDensity: VisualDensity.compact,
                                          value: sub.done,
                                          onChanged: (v) => setState(
                                              () => sub.done = v ?? false),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          sub.text,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            decoration: sub.done
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => setState(
                                            () => m.items.removeAt(j)),
                                        child: const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.close_rounded,
                                            size: 16,
                                            color: Color(0xFFEF4444),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 26),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: m.subInputCtrl,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _addSubItemInline(i),
                                style: const TextStyle(fontSize: 13),
                                decoration: InputDecoration(
                                  hintText: app.tr('substep_hint'),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: cs.onSurface
                                  .withValues(alpha: isDark ? 0.10 : 0.07),
                              borderRadius: BorderRadius.circular(8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => _addSubItemInline(i),
                                child: SizedBox(
                                  width: 38,
                                  height: 38,
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 20,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _SubItemDraft {
  static int _counter = 0;
  final int id;
  String text;
  bool done;

  _SubItemDraft({required this.text, this.done = false}) : id = ++_counter;

  TaskMissionItem toModel() => TaskMissionItem(text: text, done: done);
}

class _MissionDraft {
  static int _counter = 0;
  final int id;
  final TextEditingController titleCtrl;
  final TextEditingController subInputCtrl;
  bool done;
  final List<_SubItemDraft> items;

  _MissionDraft({
    required String title,
    this.done = false,
    List<_SubItemDraft>? items,
  })  : id = ++_counter,
        titleCtrl = TextEditingController(text: title),
        subInputCtrl = TextEditingController(),
        items = items ?? [];

  factory _MissionDraft.fromModel(TaskMissionModel m) {
    return _MissionDraft(
      title: m.text,
      done: m.done,
      items: m.items
          .map((e) => _SubItemDraft(text: e.text, done: e.done))
          .toList(),
    );
  }

  TaskMissionModel toModel() {
    return TaskMissionModel(
      text: titleCtrl.text.trim(),
      done: done,
      items: items.map((e) => e.toModel()).toList(),
    );
  }

  void dispose() {
    titleCtrl.dispose();
    subInputCtrl.dispose();
  }
}

class _ExternalDraft {
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();

  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
  }
}
