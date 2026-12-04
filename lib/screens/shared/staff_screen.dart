import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class StaffScreen extends StatefulWidget {
  final bool allowManagement;
  const StaffScreen({super.key, this.allowManagement = false});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  StaffRole? _roleFilter;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final canManage = widget.allowManagement || state.isCommittee;

    final staffList = state.staff.where((s) {
      if (_roleFilter == null) return true;
      return s.role == _roleFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Security & Society Staff')),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAddStaffModal(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Add Staff'),
            )
          : null,
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: const Text('All Staff'),
                  selected: _roleFilter == null,
                  onSelected: (_) => setState(() => _roleFilter = null),
                ),
                const SizedBox(width: 8),
                ...StaffRole.values.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(r.label),
                      selected: _roleFilter == r,
                      onSelected: (_) => setState(() => _roleFilter = r),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: staffList.isEmpty
                ? const EmptyStateView(
                    icon: Icons.badge_outlined,
                    title: 'No Staff Listed',
                    subtitle: 'No staff members match this filter.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: staffList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final member = staffList[idx];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppTheme.navyPrimary,
                                  foregroundColor: Colors.white,
                                  child: Text(
                                    member.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        member.name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.navyPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${member.role.label} • ${member.employeeCode}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.skySecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(
                                  label: member.isOnDuty ? 'On Duty' : 'Off Duty',
                                  textColor: member.isOnDuty
                                      ? AppTheme.success
                                      : AppTheme.textMuted,
                                  bgColor: member.isOnDuty
                                      ? AppTheme.successSoft
                                      : AppTheme.borderLight,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Zone: ${member.gateOrZone}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Shift: ${member.shift}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Calling ${member.name} (${member.phone})...',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.call_rounded, size: 16),
                                  label: Text(member.phone),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 7),
                                  ),
                                ),
                                const Spacer(),
                                if (canManage) ...[
                                  TextButton(
                                    onPressed: () => StateScope.read(context)
                                        .toggleStaffDuty(member.id),
                                    child: Text(
                                      member.isOnDuty ? 'Mark Off' : 'Mark On Duty',
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppTheme.danger),
                                    onPressed: () => StateScope.read(context)
                                        .removeStaffMember(member.id),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showAddStaffModal(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final shiftCtrl = TextEditingController(text: 'Day (07:00 AM - 07:00 PM)');
    final zoneCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    StaffRole role = StaffRole.securityGuard;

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
                    'Add Security Guard / Staff',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    validator: (v) => Validators.requiredField(v, 'Name'),
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<StaffRole>(
                    initialValue: role,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: StaffRole.values
                        .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => role = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: zoneCtrl,
                    validator: (v) => Validators.requiredField(v, 'Gate / Zone'),
                    decoration: const InputDecoration(
                      labelText: 'Assigned Gate / Zone',
                      hintText: 'e.g. Main Gate or Wing B Lobby',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: shiftCtrl,
                    validator: (v) => Validators.requiredField(v, 'Shift'),
                    decoration: const InputDecoration(labelText: 'Shift Timing'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                    decoration: const InputDecoration(labelText: 'Phone Number'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      StateScope.read(context).addStaffMember(
                        name: nameCtrl.text,
                        role: role,
                        shift: shiftCtrl.text,
                        gateOrZone: zoneCtrl.text,
                        phone: phoneCtrl.text,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Staff member added!')),
                      );
                    },
                    child: const Text('Save Staff Member'),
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
