import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/complaint_model.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class ResidentComplaintsScreen extends StatefulWidget {
  final bool embedded;
  const ResidentComplaintsScreen({super.key, this.embedded = false});

  @override
  State<ResidentComplaintsScreen> createState() =>
      _ResidentComplaintsScreenState();
}

class _ResidentComplaintsScreenState extends State<ResidentComplaintsScreen> {
  bool _onlyMyFlat = true;
  ComplaintStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final userFlat = state.currentUser?.flatNumber ?? 'A-402';

    final list = state.complaints.where((c) {
      if (_onlyMyFlat && c.flatNumber != userFlat) return false;
      if (_statusFilter != null && c.status != _statusFilter) return false;
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                        value: true, label: Text('${s.tr('my_flat')} ($userFlat)')),
                    ButtonSegment(
                        value: false, label: Text(s.tr('all_society'))),
                  ],
                  selected: {_onlyMyFlat},
                  onSelectionChanged: (set) => setState(() => _onlyMyFlat = set.first),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _showNewComplaintModal(context, s),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(s.tr('raise')),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            scrollDirection: Axis.horizontal,
            children: [
              ChoiceChip(
                label: Text(s.tr('all')),
                selected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              const SizedBox(width: 8),
              ...ComplaintStatus.values.map(
                (st) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.statusLabel(st)),
                    selected: _statusFilter == st,
                    onSelected: (_) => setState(() => _statusFilter = st),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyStateView(
                  icon: Icons.check_circle_outline_rounded,
                  title: s.tr('no_complaints'),
                  subtitle: s.tr('tap_raise_sub'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final c = list[idx];
                    return AppCard(
                      onTap: () => _showTrackerSheet(context, c, s),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                c.id,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  color: AppTheme.skySecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge(
                                label: s.categoryLabel(c.category),
                                textColor: AppTheme.headingColor(context),
                                bgColor: AppTheme.elevatedColor(context),
                              ),
                              const Spacer(),
                              StatusBadge(
                                label: s.priorityLabel(c.priority),
                                textColor: AppFormatters.priorityColor(c.priority),
                                bgColor: AppFormatters.priorityBg(c.priority, context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.dummy('${c.id}.title', c.title),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.headingColor(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.dummy('${c.id}.desc', c.description),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondaryColor(context),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              StatusBadge(
                                label: s.statusLabel(c.status),
                                textColor: AppFormatters.statusColor(c.status),
                                bgColor: AppFormatters.statusBg(c.status, context),
                              ),
                              const Spacer(),
                              Text(
                                '${c.flatNumber} • ${AppFormatters.relativeTime(c.createdAt, s)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMutedColor(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showTrackerSheet(
      BuildContext context, ComplaintModel c, AppStrings s) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  c.id,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.skySecondary,
                  ),
                ),
                const SizedBox(width: 10),
                StatusBadge(
                  label: '${s.priorityLabel(c.priority)} ${s.tr('priority_suffix')}',
                  textColor: AppFormatters.priorityColor(c.priority),
                  bgColor: AppFormatters.priorityBg(c.priority, sheetCtx),
                ),
                const Spacer(),
                StatusBadge(
                  label: s.statusLabel(c.status),
                  textColor: AppFormatters.statusColor(c.status),
                  bgColor: AppFormatters.statusBg(c.status, sheetCtx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              s.dummy('${c.id}.title', c.title),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(sheetCtx),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.dummy('${c.id}.desc', c.description),
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondaryColor(sheetCtx),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.tr('resolution_progress'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.headingColor(sheetCtx),
              ),
            ),
            const SizedBox(height: 10),
            _stepTile(sheetCtx,
                s.tr('ticket_registered'), AppFormatters.shortDate(c.createdAt), true),
            _stepTile(
              sheetCtx,
              s.tr('assigned_in_progress'),
              c.assignedTo != null
                  ? s.dummy('${c.id}.assigned', c.assignedTo!)
                  : s.tr('awaiting_assignment'),
              c.status != ComplaintStatus.pending,
            ),
            _stepTile(
              sheetCtx,
              s.tr('resolved'),
              c.committeeRemark != null
                  ? s.dummy('${c.id}.remark', c.committeeRemark!)
                  : s.tr('pending_closure'),
              c.status == ComplaintStatus.resolved,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.tr('close')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepTile(
      BuildContext context, String title, String subtitle, bool done) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: done ? AppTheme.success : AppTheme.textMutedColor(context),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: done
                        ? AppTheme.headingColor(context)
                        : AppTheme.textMutedColor(context),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                      fontSize: 12, color: AppTheme.textSecondaryColor(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showNewComplaintModal(BuildContext context, AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    ComplaintCategory category = ComplaintCategory.plumbing;
    ComplaintPriority priority = ComplaintPriority.medium;
    bool aiSuggested = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.tr('register_complaint'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) => Validators.requiredField(
                        v, s.tr('complaint_subject'), s),
                    decoration: InputDecoration(
                      labelText: s.tr('complaint_subject'),
                      hintText: 'e.g. Water leakage near lift lobby',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    validator: (v) => Validators.requiredField(
                        v, s.tr('detailed_description'), s),
                    decoration: InputDecoration(
                      labelText: s.tr('detailed_description'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final pred = await StateScope.read(context)
                            .classifyComplaintRemote(
                          titleCtrl.text,
                          descCtrl.text,
                        );
                        setSheet(() {
                          category = pred.category;
                          priority = pred.priority;
                          aiSuggested = true;
                        });
                      },
                      icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                      label: Text(s.tr('ai_auto_detect')),
                    ),
                  ),
                  if (aiSuggested)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${s.tr('ai_suggested')}: ${s.categoryLabel(category)} • ${s.priorityLabel(priority)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.skySecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ComplaintCategory>(
                    initialValue: category,
                    decoration: InputDecoration(labelText: s.tr('category')),
                    items: ComplaintCategory.values
                        .map((c) => DropdownMenuItem(
                            value: c, child: Text(s.categoryLabel(c))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ComplaintPriority>(
                    initialValue: priority,
                    decoration: InputDecoration(labelText: s.tr('priority')),
                    items: ComplaintPriority.values
                        .map((p) => DropdownMenuItem(
                            value: p, child: Text(s.priorityLabel(p))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => priority = v);
                    },
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      StateScope.read(context).addComplaint(
                        title: titleCtrl.text,
                        description: descCtrl.text,
                        category: category,
                        priority: priority,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.tr('complaint_submitted'))),
                      );
                    },
                    child: Text(s.tr('submit_complaint')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
