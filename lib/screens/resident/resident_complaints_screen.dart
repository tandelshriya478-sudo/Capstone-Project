import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/complaint_model.dart';
import '../../services/ai_service.dart';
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
    final userFlat = state.currentUser?.flatNumber ?? 'A-402';

    final list = state.complaints.where((c) {
      if (_onlyMyFlat && c.flatNumber != userFlat) return false;
      if (_statusFilter != null && c.status != _statusFilter) return false;
      return true;
    }).toList();

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: true, label: Text('My Flat ($userFlat)')),
                    const ButtonSegment(value: false, label: Text('All Society')),
                  ],
                  selected: {_onlyMyFlat},
                  onSelectionChanged: (s) => setState(() => _onlyMyFlat = s.first),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _showNewComplaintModal(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Raise'),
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
                label: const Text('All'),
                selected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              const SizedBox(width: 8),
              ...ComplaintStatus.values.map(
                (st) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(st.label),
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
              ? const EmptyStateView(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'No Complaints Found',
                  subtitle: 'Tap "Raise" to register a new complaint.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final c = list[idx];
                    return AppCard(
                      onTap: () => _showTrackerSheet(context, c),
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
                              const Spacer(),
                              Text(
                                '${c.flatNumber} • ${AppFormatters.relativeTime(c.createdAt)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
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

    if (widget.embedded) return content;
    return content;
  }

  void _showTrackerSheet(BuildContext context, ComplaintModel c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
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
                  label: '${c.priority.label} Priority',
                  textColor: AppFormatters.priorityColor(c.priority),
                  bgColor: AppFormatters.priorityBg(c.priority),
                ),
                const Spacer(),
                StatusBadge(
                  label: c.status.label,
                  textColor: AppFormatters.statusColor(c.status),
                  bgColor: AppFormatters.statusBg(c.status),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              c.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.navyPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              c.description,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Resolution Progress',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.navyPrimary,
              ),
            ),
            const SizedBox(height: 10),
            _stepTile('Ticket Registered', AppFormatters.shortDate(c.createdAt), true),
            _stepTile(
              'Assigned & In Progress',
              c.assignedTo ?? 'Awaiting Committee Assignment',
              c.status != ComplaintStatus.pending,
            ),
            _stepTile(
              'Resolved',
              c.committeeRemark ?? 'Pending final closure',
              c.status == ComplaintStatus.resolved,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepTile(String title, String subtitle, bool done) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: done ? AppTheme.success : AppTheme.textMuted,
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
                    color: done ? AppTheme.navyPrimary : AppTheme.textMuted,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showNewComplaintModal(BuildContext context) {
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
                  const Text(
                    'Register New Complaint',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) => Validators.requiredField(v, 'Subject'),
                    decoration: const InputDecoration(
                      labelText: 'Complaint Subject',
                      hintText: 'e.g. Water leakage near lift lobby',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    validator: (v) => Validators.requiredField(v, 'Description'),
                    decoration: const InputDecoration(
                      labelText: 'Detailed Description',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final pred = AiService.predictComplaintMetadata(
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
                      label: const Text('AI Auto-Detect Category & Priority'),
                    ),
                  ),
                  if (aiSuggested)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'AI Suggested: ${category.label} • ${priority.label} Priority',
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
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: ComplaintCategory.values
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ComplaintPriority>(
                    initialValue: priority,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: ComplaintPriority.values
                        .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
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
                        const SnackBar(
                          content: Text('Complaint registered & ticket created!'),
                        ),
                      );
                    },
                    child: const Text('Submit Complaint'),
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
