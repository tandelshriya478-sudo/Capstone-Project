import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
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
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Priorities')),
                    ...ComplaintPriority.values.map(
                      (p) => DropdownMenuItem(value: p, child: Text(p.label)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _priorityFilter = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<ComplaintStatus?>(
                  initialValue: _statusFilter,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Statuses')),
                    ...ComplaintStatus.values.map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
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
              ? const EmptyStateView(
                  icon: Icons.task_alt_rounded,
                  title: 'No Matching Complaints',
                  subtitle: 'Adjust the priority or status filter to view tickets.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final c = list[idx];
                    return AppCard(
                      onTap: () => _showManageComplaintSheet(context, c),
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
                                label: c.category.label,
                                textColor: AppTheme.navyPrimary,
                                bgColor: AppTheme.scaffoldBg,
                              ),
                              const Spacer(),
                              StatusBadge(
                                label: c.priority.label,
                                textColor: AppFormatters.priorityColor(c.priority),
                                bgColor: AppFormatters.priorityBg(c.priority),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            c.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navyPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            c.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              StatusBadge(
                                label: c.status.label,
                                textColor: AppFormatters.statusColor(c.status),
                                bgColor: AppFormatters.statusBg(c.status),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.assignedTo != null
                                      ? 'Assigned: ${c.assignedTo}'
                                      : 'Unassigned • Tap to manage',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(Icons.edit_note_rounded,
                                  color: AppTheme.navyPrimary),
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

  void _showManageComplaintSheet(BuildContext context, ComplaintModel c) {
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
                  'Manage ${c.id} (${c.flatNumber})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navyPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  c.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ComplaintStatus>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Ticket Status'),
                  items: ComplaintStatus.values
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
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
                        decoration: const InputDecoration(labelText: 'Priority'),
                        items: ComplaintPriority.values
                            .map((p) =>
                                DropdownMenuItem(value: p, child: Text(p.label)))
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
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: ComplaintCategory.values
                            .map((cat) =>
                                DropdownMenuItem(value: cat, child: Text(cat.label)))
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
                  decoration: const InputDecoration(
                    labelText: 'Assign Staff / Vendor',
                    hintText: 'e.g. Suresh Yadav (Plumber)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: remarkCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Committee Remark / Resolution Note',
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
                      SnackBar(content: Text('Updated ${c.id}')),
                    );
                  },
                  child: const Text('Save Ticket Update'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
