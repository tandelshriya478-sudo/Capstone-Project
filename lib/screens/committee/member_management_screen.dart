import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/user_model.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class MemberManagementScreen extends StatefulWidget {
  final int initialTab;
  const MemberManagementScreen({super.key, this.initialTab = 0});

  @override
  State<MemberManagementScreen> createState() => _MemberManagementScreenState();
}

class _MemberManagementScreenState extends State<MemberManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  ApprovalStatus? _statusFilter = ApprovalStatus.pending;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    if (!state.isCommittee) {
      return Scaffold(
        appBar: AppBar(title: const Text('Access Denied')),
        body: const EmptyStateView(
          icon: Icons.lock_outline_rounded,
          title: 'Committee Access Required',
          subtitle: 'Only authorized committee members can manage members.',
        ),
      );
    }

    final society = state.currentSociety;
    final residents = state.societyResidents;
    final filteredResidents = _statusFilter == null
        ? residents
        : residents.where((r) => r.approvalStatus == _statusFilter).toList();
    final committeeMembers = state.societyCommitteeMembers;
    final committeeApplicants = state.societyCommitteeApplicants;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Residents & Committee Access'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.skyLight,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'Residents (${state.pendingResidentsCount} Pending)'),
            Tab(
              text: committeeApplicants.isNotEmpty
                  ? 'Committee (${committeeApplicants.length} Pending)'
                  : 'Committee (${committeeMembers.length})',
            ),
          ],
        ),
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (ctx, _) {
          if (_tabController.index == 1 && state.isBuildingAdmin) {
            return FloatingActionButton.extended(
              onPressed: () => _showAddCommitteeSheet(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Add Committee'),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Resident Verification
          Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _filterChip('Pending', ApprovalStatus.pending),
                    const SizedBox(width: 8),
                    _filterChip('Approved', ApprovalStatus.approved),
                    const SizedBox(width: 8),
                    _filterChip('Rejected', ApprovalStatus.rejected),
                    const SizedBox(width: 8),
                    _filterChip('All', null),
                  ],
                ),
              ),
              Expanded(
                child: filteredResidents.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.people_outline_rounded,
                        title: 'No Resident Requests',
                        subtitle:
                            'No resident accounts match the selected approval filter.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: filteredResidents.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) => _residentCard(
                          context,
                          filteredResidents[idx],
                          canVerify: state.canVerifyResidents,
                        ),
                      ),
              ),
            ],
          ),

          // Tab 2: Committee Access Management
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              if (society != null) ...[
                AppCard(
                  color: AppTheme.softSkyColor(context).withValues(alpha: 0.55),
                  borderColor: AppTheme.skyLight.withValues(alpha: 0.6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.apartment_rounded,
                              color: AppTheme.accentColor(context)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  society.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.headingColor(context),
                                  ),
                                ),
                                Text(
                                  'Society ID: ${society.id}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.skySecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy Society ID',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: society.id));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Society ID copied to clipboard'),
                                ),
                              );
                            },
                            icon: Icon(Icons.copy_rounded,
                                color: AppTheme.accentColor(context)),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        children: [
                          Icon(Icons.vpn_key_outlined,
                              size: 18, color: AppTheme.accentColor(context)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Committee Invitation Code',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textSecondaryColor(context),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  society.committeeInviteCode,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.headingColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy Invitation Code',
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: society.committeeInviteCode),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Committee Invitation Code copied'),
                                ),
                              );
                            },
                            icon: Icon(Icons.copy_rounded,
                                size: 20, color: AppTheme.accentColor(context)),
                          ),
                          if (state.canManageCommittee)
                            IconButton(
                              tooltip: 'Regenerate Code',
                              onPressed: () {
                                StateScope.read(context)
                                    .regenerateCommitteeInviteCode();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Committee Invitation Code updated'),
                                  ),
                                );
                              },
                              icon: Icon(Icons.refresh_rounded,
                                  size: 20,
                                  color: AppTheme.accentColor(context)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (!state.isBuildingAdmin)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    color: AppTheme.softWarningColor(context),
                    child: Text(
                      'Only the Building Admin can approve, add, or modify committee member access.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimaryColor(context),
                      ),
                    ),
                  ),
                ),
              if (committeeApplicants.isNotEmpty) ...[
                Text(
                  'Pending Committee Requests (${committeeApplicants.length})',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                const SizedBox(height: 8),
                ...committeeApplicants.map(
                  (applicant) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _committeeApplicantCard(
                      context,
                      applicant,
                      canManage: state.canManageCommittee,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                'Active Committee Members (${committeeMembers.length})',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.headingColor(context),
                ),
              ),
              const SizedBox(height: 8),
              ...committeeMembers.map(
                (member) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _committeeCard(
                    context,
                    member,
                    canManage: state.isBuildingAdmin,
                    isSelf: member.id == state.currentUser?.id,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, ApprovalStatus? status) {
    return ChoiceChip(
      label: Text(label),
      selected: _statusFilter == status,
      onSelected: (_) => setState(() => _statusFilter = status),
    );
  }

  Widget _residentCard(
    BuildContext context,
    UserModel resident, {
    required bool canVerify,
  }) {
    final (Color textCol, Color bgCol) = switch (resident.approvalStatus) {
      ApprovalStatus.pending =>
        (AppTheme.warning, AppTheme.softWarningColor(context)),
      ApprovalStatus.approved =>
        (AppTheme.success, AppTheme.softSuccessColor(context)),
      ApprovalStatus.rejected =>
        (AppTheme.danger, AppTheme.softDangerColor(context)),
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.softSkyColor(context),
                foregroundColor: AppTheme.accentColor(context),
                child: Text(
                  resident.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resident.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    Text(
                      'Flat ${resident.flatNumber}${resident.wing != 'N/A' ? ' • ${resident.wing}' : ''}${resident.ownershipStatus != null ? ' • ${resident.ownershipStatus!.label}' : ''}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: resident.approvalStatus.label,
                textColor: textCol,
                bgColor: bgCol,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${resident.email} • ${resident.phone}',
            style: TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          if (canVerify && resident.approvalStatus == ApprovalStatus.pending) ...[
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.danger,
                    side: const BorderSide(color: AppTheme.danger),
                  ),
                  onPressed: () =>
                      _handleReview(context, resident, approve: false),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.success,
                  ),
                  onPressed: () =>
                      _handleReview(context, resident, approve: true),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Approve'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _handleReview(
    BuildContext context,
    UserModel resident, {
    required bool approve,
  }) {
    try {
      StateScope.read(context).reviewResidentRegistration(
        userId: resident.id,
        approve: approve,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? '${resident.name} approved for ${resident.flatNumber}'
                : '${resident.name} registration rejected',
          ),
        ),
      );
    } on SocietyAccessException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Widget _committeeApplicantCard(
    BuildContext context,
    UserModel applicant, {
    required bool canManage,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.softWarningColor(context),
                foregroundColor: AppTheme.warning,
                child: Text(
                  applicant.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      applicant.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    Text(
                      'Requested: ${applicant.requestedPosition ?? 'Committee Member'} • Flat ${applicant.flatNumber}',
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
                label: 'Pending Verification',
                textColor: AppTheme.warning,
                bgColor: AppTheme.softWarningColor(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${applicant.email} • ${applicant.phone}',
            style: TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          if (canManage) ...[
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.danger,
                    side: const BorderSide(color: AppTheme.danger),
                  ),
                  onPressed: () {
                    StateScope.read(context).reviewCommitteeApplicant(
                      userId: applicant.id,
                      approve: false,
                    );
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.success,
                  ),
                  onPressed: () =>
                      _showApproveCommitteeApplicantDialog(context, applicant),
                  icon: const Icon(Icons.verified_user_rounded, size: 18),
                  label: const Text('Approve & Assign'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showApproveCommitteeApplicantDialog(
    BuildContext context,
    UserModel applicant,
  ) {
    String selectedPosition = applicant.requestedPosition ?? 'Committee Member';
    bool canVerify = true;
    bool canManage = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Approve ${applicant.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedPosition,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Assigned Committee Role',
                ),
                items: CommitteePosition.values
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.label,
                        child: Text(p.label),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlg(() => selectedPosition = v);
                },
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Can verify residents'),
                value: canVerify,
                onChanged: (v) => setDlg(() => canVerify = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Can manage committee'),
                value: canManage,
                onChanged: (v) => setDlg(() => canManage = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                StateScope.read(context).reviewCommitteeApplicant(
                  userId: applicant.id,
                  approve: true,
                  assignedDesignation: selectedPosition,
                  canVerifyResidents: canVerify,
                  canManageCommittee: canManage,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${applicant.name} approved as $selectedPosition',
                    ),
                  ),
                );
              },
              child: const Text('Approve'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _committeeCard(
    BuildContext context,
    UserModel member, {
    required bool canManage,
    required bool isSelf,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.navyPrimary,
                foregroundColor: Colors.white,
                child: Text(
                  member.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSelf ? '${member.name} (You)' : member.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    Text(
                      member.designation ?? 'Committee Member',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.skySecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (member.isSocietyAdmin)
                const StatusBadge(
                  label: 'Building Admin',
                  textColor: AppTheme.navyPrimary,
                  bgColor: AppTheme.skySoft,
                )
              else
                StatusBadge(
                  label: member.approvalStatus.label,
                  textColor: switch (member.approvalStatus) {
                    ApprovalStatus.pending => AppTheme.warning,
                    ApprovalStatus.approved => AppTheme.success,
                    ApprovalStatus.rejected => AppTheme.danger,
                  },
                  bgColor: switch (member.approvalStatus) {
                    ApprovalStatus.pending => AppTheme.warningSoft,
                    ApprovalStatus.approved => AppTheme.successSoft,
                    ApprovalStatus.rejected => AppTheme.dangerSoft,
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${member.email} • ${member.phone}',
            style: TextStyle(
              fontSize: 12.5,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (member.canVerifyResidents)
                StatusBadge(
                  label: 'Verify Residents',
                  textColor: AppTheme.success,
                  bgColor: AppTheme.softSuccessColor(context),
                ),
              if (member.canManageCommittee)
                StatusBadge(
                  label: 'Manage Committee',
                  textColor: AppTheme.headingColor(context),
                  bgColor: AppTheme.softSkyColor(context),
                ),
            ],
          ),
          if (canManage &&
              !isSelf &&
              member.approvalStatus == ApprovalStatus.pending) ...[
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.danger,
                    side: const BorderSide(color: AppTheme.danger),
                  ),
                  onPressed: () =>
                      _handleCommitteeReview(context, member, approve: false),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.success,
                  ),
                  onPressed: () =>
                      _handleCommitteeReview(context, member, approve: true),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Approve'),
                ),
              ],
            ),
          ] else if (canManage &&
              !isSelf &&
              member.approvalStatus == ApprovalStatus.approved) ...[
            const Divider(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _showEditPermissionsDialog(context, member),
                icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                label: const Text('Edit Permissions'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _handleCommitteeReview(
    BuildContext context,
    UserModel member, {
    required bool approve,
  }) {
    try {
      StateScope.read(context).reviewCommitteeMember(
        memberId: member.id,
        approve: approve,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? '${member.name} approved as ${member.designation ?? 'Committee Member'}'
                : '${member.name} committee request rejected',
          ),
        ),
      );
    } on SocietyAccessException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  void _showEditPermissionsDialog(BuildContext context, UserModel member) {
    bool canVerify = member.canVerifyResidents;
    bool canManage = member.canManageCommittee;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Permissions: ${member.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Verify Residents'),
                subtitle: const Text('Approve or reject resident requests'),
                value: canVerify,
                onChanged: (v) => setDlg(() => canVerify = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Manage Committee'),
                subtitle: const Text('Add & manage committee members'),
                value: canManage,
                onChanged: (v) => setDlg(() => canManage = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  StateScope.read(context).updateCommitteePermissions(
                    memberId: member.id,
                    canVerifyResidents: canVerify,
                    canManageCommittee: canManage,
                  );
                  Navigator.pop(ctx);
                } on SocietyAccessException catch (e) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message)),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCommitteeSheet(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedDesignation = AppConstants.committeeDesignations.last;
    final flatCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();

    final state = StateScope.read(context);
    final approvedResidents = state.societyResidents
        .where((r) => r.approvalStatus == ApprovalStatus.approved)
        .toList();

    bool promoteExisting = false;
    UserModel? selectedResident =
        approvedResidents.isNotEmpty ? approvedResidents.first : null;
    bool canVerify = true;
    bool canManage = false;

    showModalBottomSheet<void>(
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
                    'Add Committee Member',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (approvedResidents.isNotEmpty) ...[
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('New Account')),
                        ButtonSegment(
                            value: true, label: Text('Existing Resident')),
                      ],
                      selected: {promoteExisting},
                      onSelectionChanged: (s) =>
                          setSheet(() => promoteExisting = s.first),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (promoteExisting && approvedResidents.isNotEmpty) ...[
                    DropdownButtonFormField<UserModel>(
                      initialValue: selectedResident,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select Approved Resident',
                      ),
                      items: approvedResidents
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text('${r.name} (${r.flatNumber})'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setSheet(() => selectedResident = v),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    TextFormField(
                      controller: nameCtrl,
                      validator: (v) =>
                          Validators.requiredField(v, 'Full name'),
                      decoration: const InputDecoration(labelText: 'Full Name *'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                      decoration:
                          const InputDecoration(labelText: 'Email Address *'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      validator: Validators.phone,
                      decoration:
                          const InputDecoration(labelText: 'Mobile Number *'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: flatCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Flat Number (Optional)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordCtrl,
                      obscureText: true,
                      validator: Validators.password,
                      decoration:
                          const InputDecoration(labelText: 'Initial Password *'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: selectedDesignation,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Designation *',
                    ),
                    items: AppConstants.committeeDesignations
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setSheet(() => selectedDesignation = v);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Can verify resident requests'),
                    value: canVerify,
                    onChanged: (v) => setSheet(() => canVerify = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Can manage committee members'),
                    value: canManage,
                    onChanged: (v) => setSheet(() => canManage = v),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      try {
                        if (promoteExisting && selectedResident != null) {
                          StateScope.read(context).promoteResidentToCommittee(
                            residentId: selectedResident!.id,
                            designation: selectedDesignation,
                            canVerifyResidents: canVerify,
                            canManageCommittee: canManage,
                          );
                        } else {
                          StateScope.read(context).addCommitteeMember(
                            name: nameCtrl.text,
                            email: emailCtrl.text,
                            phone: phoneCtrl.text,
                            designation: selectedDesignation,
                            flatNumber: flatCtrl.text,
                            password: passwordCtrl.text,
                            canVerifyResidents: canVerify,
                            canManageCommittee: canManage,
                          );
                        }
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Committee member added successfully'),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    },
                    child: const Text('Save Committee Member'),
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
