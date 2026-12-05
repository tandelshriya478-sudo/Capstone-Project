import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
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
    final s = state.strings;
    final canManage = widget.allowManagement || state.isCommittee;

    final staffList = state.staff.where((st) {
      if (_roleFilter == null) return true;
      return st.role == _roleFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('security_society_staff'))),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAddStaffModal(context, s),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(s.tr('add_staff')),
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
                  label: Text(s.tr('all_staff')),
                  selected: _roleFilter == null,
                  onSelected: (_) => setState(() => _roleFilter = null),
                ),
                const SizedBox(width: 8),
                ...StaffRole.values.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.staffRoleLabel(r)),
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
                ? EmptyStateView(
                    icon: Icons.badge_outlined,
                    title: s.tr('no_staff_listed'),
                    subtitle: s.tr('no_staff_match'),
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
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.headingColor(context),
                                        ),
                                      ),
                                      Text(
                                        '${s.staffRoleLabel(member.role)} • ${member.employeeCode}',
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
                                  label: member.isOnDuty
                                      ? s.tr('on_duty')
                                      : s.tr('off_duty'),
                                  textColor: member.isOnDuty
                                      ? AppTheme.success
                                      : AppTheme.textMutedColor(context),
                                  bgColor: member.isOnDuty
                                      ? AppTheme.softSuccessColor(context)
                                      : AppTheme.borderColor(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${s.tr('zone_prefix')}: ${s.dummy('zone_${member.id}', member.gateOrZone)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textPrimaryColor(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${s.tr('shift_prefix')}: ${s.term(member.shift)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondaryColor(context),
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
                                          '${s.tr('calling_prefix')} ${member.name} (${member.phone})...',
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
                                      member.isOnDuty
                                          ? s.tr('mark_off')
                                          : s.tr('mark_on_duty'),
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

  void _showAddStaffModal(BuildContext context, AppStrings s) {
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
                  Text(
                    s.tr('add_security_staff'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('full_name'), s),
                    decoration: InputDecoration(labelText: s.tr('full_name')),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<StaffRole>(
                    initialValue: role,
                    decoration: InputDecoration(labelText: s.tr('role')),
                    items: StaffRole.values
                        .map((r) => DropdownMenuItem(
                            value: r, child: Text(s.staffRoleLabel(r))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => role = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: zoneCtrl,
                    validator: (v) => Validators.requiredField(
                        v, s.tr('assigned_gate_zone'), s),
                    decoration: InputDecoration(
                      labelText: s.tr('assigned_gate_zone'),
                      hintText: 'e.g. Main Gate or Wing B Lobby',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: shiftCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('shift_timing'), s),
                    decoration: InputDecoration(labelText: s.tr('shift_timing')),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    validator: (v) => Validators.phone(v, s),
                    decoration:
                        InputDecoration(labelText: s.tr('mobile_number')),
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
                        SnackBar(content: Text(s.tr('staff_added'))),
                      );
                    },
                    child: Text(s.tr('save_staff_member')),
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
