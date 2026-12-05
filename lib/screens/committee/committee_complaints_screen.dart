import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/complaint_model.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class CommitteeComplaintsScreen extends StatefulWidget {
  const CommitteeComplaintsScreen({super.key});

  @override
  State<CommitteeComplaintsScreen> createState() =>
      _CommitteeComplaintsScreenState();
}

class _CommitteeComplaintsScreenState extends State<CommitteeComplaintsScreen> {
  ComplaintPriority? _priorityFilter;
  ComplaintStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;

    final list = state.complaints.where((c) {
      if (_priorityFilter != null && c.priority != _priorityFilter) return false;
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
                child: DropdownButtonFormField<ComplaintPriority?>(
                  initialValue: _priorityFilter,
                  decoration: InputDecoration(
                    labelText: s.tr('priority'),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: null, child: Text(s.tr('all_priorities'))),
                    ...ComplaintPriority.values.map(
                      (p) => DropdownMenuItem(
                          value: p, child: Text(s.priorityLabel(p))),
                    ),
                  ],
                  onChanged: (v) => setState(() => _priorityFilter = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<ComplaintStatus?>(
                  initialValue: _statusFilter,
                  decoration: InputDecoration(
                    labelText: s.tr('status'),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: null, child: Text(s.tr('all_statuses'))),
                    ...ComplaintStatus.values.map(
                      (st) => DropdownMenuItem(
                          value: st, child: Text(s.statusLabel(st))),
                    ),
                  ],
                  onChanged: (v) => setState(() => _statusFilter = v),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyStateView(
                  icon: Icons.task_alt_rounded,
                  title: s.tr('no_matching_complaints'),
                  subtitle: s.tr('adjust_filter_sub'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final c = list[idx];
                    return AppCard(
                      onTap: () => _showManageComplaintSheet(context, c, s),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${c.id} • ${c.flatNumber}',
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
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.assignedTo != null
                                      ? '${s.tr('assigned_prefix')}: ${s.dummy('${c.id}.assigned', c.assignedTo!)}'
                                      : s.tr('unassigned_tap'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMutedColor(context),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(Icons.edit_note_rounded,
                                  color: AppTheme.accentColor(context)),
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

  void _showManageComplaintSheet(
      BuildContext context, ComplaintModel c, AppStrings s) {
    final staffCtrl = TextEditingController(text: c.assignedTo ?? '');
    final remarkCtrl = TextEditingController(text: c.committeeRemark ?? '');
    ComplaintStatus status = c.status;
    ComplaintPriority priority = c.priority;
    ComplaintCategory category = c.category;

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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${s.tr('manage_ticket')} ${c.id} (${c.flatNumber})',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.headingColor(ctx),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  c.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondaryColor(ctx),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ComplaintStatus>(
                  initialValue: status,
                  decoration: InputDecoration(labelText: s.tr('ticket_status')),
                  items: ComplaintStatus.values
                      .map((st) => DropdownMenuItem(
                          value: st, child: Text(s.statusLabel(st))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => status = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<ComplaintPriority>(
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
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<ComplaintCategory>(
                        initialValue: category,
                        decoration: InputDecoration(labelText: s.tr('category')),
                        items: ComplaintCategory.values
                            .map((cat) => DropdownMenuItem(
                                value: cat, child: Text(s.categoryLabel(cat))))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheet(() => category = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: staffCtrl,
                  decoration: InputDecoration(
                    labelText: s.tr('assign_staff_vendor'),
                    hintText: 'e.g. Suresh Yadav (Plumber)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: remarkCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: s.tr('committee_remark'),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () {
                    StateScope.read(context).updateComplaint(
                      id: c.id,
                      status: status,
                      priority: priority,
                      category: category,
                      assignedTo: staffCtrl.text.trim().isEmpty
                          ? null
                          : staffCtrl.text.trim(),
                      committeeRemark: remarkCtrl.text.trim().isEmpty
                          ? null
                          : remarkCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('${s.tr('ticket_updated')} ${c.id}')),
                    );
                  },
                  child: Text(s.tr('save_ticket_update')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
