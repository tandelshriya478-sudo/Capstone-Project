import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/society_model.dart';
import '../../models/user_model.dart';
import '../../services/society_backend.dart';
import '../../services/society_state.dart';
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
  ApprovalStatus? _residentFilter;
  ApprovalStatus? _committeeFilter;
  String _residentSearch = '';
  final Set<String> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _statusLabel(ApprovalStatus status) {
    switch (status) {
      case ApprovalStatus.pending:
        return 'Pending';
      case ApprovalStatus.approved:
        return 'Approved';
      case ApprovalStatus.rejected:
        return 'Rejected';
    }
  }

  (Color, Color) _statusColors(BuildContext context, ApprovalStatus status) {
    switch (status) {
      case ApprovalStatus.pending:
        return (AppTheme.warningTextColor(context), AppTheme.softWarningColor(context));
      case ApprovalStatus.approved:
        return (AppTheme.successTextColor(context), AppTheme.softSuccessColor(context));
      case ApprovalStatus.rejected:
        return (AppTheme.dangerTextColor(context), AppTheme.softDangerColor(context));
    }
  }

  Widget _memberAvatar(
    BuildContext context,
    UserModel user, {
    Color? bgColor,
    Color? fgColor,
  }) {
    final hasPhoto = user.photoUrl != null && user.photoUrl!.trim().isNotEmpty;
    final initial = user.name.trim().isEmpty
        ? 'U'
        : user.name.trim().substring(0, 1).toUpperCase();
    return CircleAvatar(
      radius: 20,
      backgroundColor: bgColor ?? AppTheme.softSkyColor(context),
      foregroundColor: fgColor ?? AppTheme.accentColor(context),
      backgroundImage: hasPhoto ? NetworkImage(user.photoUrl!.trim()) : null,
      child: hasPhoto
          ? null
          : Text(initial, style: const TextStyle(fontWeight: FontWeight.w800)),
    );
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
    final pendingResidents =
        residents.where((r) => r.approvalStatus == ApprovalStatus.pending).toList();
    final filteredResidents = residents.where((r) {
      if (_residentFilter != null && r.approvalStatus != _residentFilter) {
        return false;
      }
      if (_residentSearch.trim().isEmpty) return true;
      final q = _residentSearch.trim().toLowerCase();
      return r.name.toLowerCase().contains(q) ||
          r.flatNumber.toLowerCase().contains(q) ||
          (r.residentCode ?? '').toLowerCase().contains(q) ||
          r.phone.toLowerCase().contains(q);
    }).toList();

    final committeeMembers = state.societyCommitteeMembers;
    final filteredCommittee = _committeeFilter == null
        ? committeeMembers
        : committeeMembers
            .where((m) => m.approvalStatus == _committeeFilter)
            .toList();
    final pendingCommitteeMembers =
        committeeMembers.where((m) => m.isPending).toList();
    final pendingApplicants =
        state.societyCommitteeApplicants.where((a) => a.isPending).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Residents & Committee Access'),
        actions: [
          if (state.isRemoteSession)
            IconButton(
              tooltip: 'Refresh Directory',
              onPressed: state.isLoadingMembers
                  ? null
                  : () => StateScope.read(context).refreshMembersAsync(),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.skyLight,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'Resident Requests (${pendingResidents.length})'),
            Tab(text: 'Residents (${residents.length})'),
            Tab(text: 'Committee (${committeeMembers.length})'),
            Tab(
              text:
                  'Committee Requests (${pendingCommitteeMembers.length + pendingApplicants.length})',
            ),
          ],
        ),
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (ctx, _) {
          if (_tabController.index == 2 && state.isBuildingAdmin) {
        
            return FloatingActionButton.extended(
              onPressed: () => _showAddCommitteeSheet(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Add Committee'),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      body: Column(
        children: [
          if (state.isLoadingMembers) const LinearProgressIndicator(),
          if (state.memberSyncError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: AppAlertBanner(
                message: state.memberSyncError!,
                variant: AppAlertVariant.error,
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildResidentRequestsTab(
                  context,
                  state,
                  society,
                  pendingResidents,
                ),
                _buildResidentDirectoryTab(
                  context,
                  state,
                  society,
                  filteredResidents,
                ),
                _buildCommitteeManagementTab(
                  context,
                  state,
                  society,
                  filteredCommittee,
                ),
                _buildCommitteeRequestsTab(
                  context,
                  state,
                  pendingCommitteeMembers,
                  pendingApplicants,
                ),
              ],

            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResidentRequestsTab(
    BuildContext context,
    SocietyState state,
    SocietyModel? society,
    List<UserModel> pendingResidents,
  ) {
    return RefreshIndicator(
      onRefresh: () => state.refreshMembersAsync(),
      child: pendingResidents.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 80),
                EmptyStateView(
                  icon: Icons.mark_email_read_outlined,
                  title: 'No Pending Resident Requests',
                  subtitle:
                      'All resident verification requests for this building have been processed.',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: pendingResidents.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) => _residentRequestCard(
                context,
                pendingResidents[idx],
                society: society,
                canVerify: state.canVerifyResidents || state.isBuildingAdmin,
              ),
            ),
    );
  }

  Widget _buildResidentDirectoryTab(
    BuildContext context,
    SocietyState state,
    SocietyModel? society,
    List<UserModel> filteredResidents,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => _residentSearch = v),
            decoration: const InputDecoration(
              hintText: 'Search by name, Resident Code, flat, or mobile...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 50,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            scrollDirection: Axis.horizontal,
            children: [
              _residentFilterChip('All', null),
              const SizedBox(width: 8),
              _residentFilterChip('Approved', ApprovalStatus.approved),
              const SizedBox(width: 8),
              _residentFilterChip('Pending', ApprovalStatus.pending),
              const SizedBox(width: 8),
              _residentFilterChip('Rejected', ApprovalStatus.rejected),
            ],
          ),
        ),
        Expanded(
          child: filteredResidents.isEmpty
              ? const EmptyStateView(
                  icon: Icons.people_outline_rounded,
                  title: 'No Matching Residents',
                  subtitle:
                      'Try clearing the search query or choosing another status filter.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: filteredResidents.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) => _residentRequestCard(
                    context,
                    filteredResidents[idx],
                    society: society,
                    canVerify:
                        state.canVerifyResidents || state.isBuildingAdmin,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildCommitteeManagementTab(
    BuildContext context,
    SocietyState state,
    SocietyModel? society,
    List<UserModel> filteredCommittee,
  ) {
    return RefreshIndicator(
      onRefresh: () => state.refreshMembersAsync(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          if (society != null) ...[
            _societyCodeCard(context, state, society),
            const SizedBox(height: 14),
          ],
          if (!state.isBuildingAdmin)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppAlertBanner(
                message:
                    'View-only committee directory. Only the Building Admin can approve committee requests, edit designations, or manage committee access.',
                variant: AppAlertVariant.info,
              ),
            ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _committeeFilterChip('All', null),
                const SizedBox(width: 8),
                _committeeFilterChip('Approved', ApprovalStatus.approved),
                const SizedBox(width: 8),
                _committeeFilterChip('Pending', ApprovalStatus.pending),
                const SizedBox(width: 8),
                _committeeFilterChip('Rejected', ApprovalStatus.rejected),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filteredCommittee.isEmpty)
            const EmptyStateView(
              icon: Icons.groups_outlined,
              title: 'No Committee Members',
              subtitle: 'No committee members match the selected filter.',
            )
          else
            LayoutBuilder(
              builder: (ctx, constraints) {
                if (constraints.maxWidth >= 820) {
                  return _committeeDesktopTable(
                    context,
                    state,
                    filteredCommittee,
                  );
                }
                return Column(
                  children: filteredCommittee
                      .map(
                        (member) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _committeeCard(
                            context,
                            state,
                            member,
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCommitteeRequestsTab(
    BuildContext context,
    SocietyState state,
    List<UserModel> pendingMembers,
    List<UserModel> pendingApplicants,
  ) {
    final hasAny = pendingMembers.isNotEmpty || pendingApplicants.isNotEmpty;
    return RefreshIndicator(
      onRefresh: () => state.refreshMembersAsync(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (!state.isBuildingAdmin)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: AppAlertBanner(
                message:
                    'Only the Building Admin can approve or reject committee member requests.',
                variant: AppAlertVariant.warning,
              ),
            ),
          if (!hasAny)
            const Padding(
              padding: EdgeInsets.only(top: 64),
              child: EmptyStateView(
                icon: Icons.verified_user_outlined,
                title: 'No Pending Committee Requests',
                subtitle:
                    'All committee member and invite requests have been processed.',
              ),
            ),
          if (pendingMembers.isNotEmpty) ...[
            Text(
              'Committee Approval Requests (${pendingMembers.length})',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(context),
              ),
            ),
            const SizedBox(height: 8),
            ...pendingMembers.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _committeeCard(context, state, m),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (pendingApplicants.isNotEmpty) ...[
            Text(
              'Invite Code Committee Applicants (${pendingApplicants.length})',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(context),
              ),
            ),
            const SizedBox(height: 8),
            ...pendingApplicants.map(
              (applicant) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _committeeApplicantCard(
                  context,
                  applicant,
                  canManage: state.isBuildingAdmin,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _societyCodeCard(
    BuildContext context,
    SocietyState state,
    SocietyModel society,
  ) {
    return AppCard(
      color: AppTheme.softSkyColor(context).withValues(alpha: 0.55),
      borderColor: AppTheme.skyLight.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.apartment_rounded, color: AppTheme.accentColor(context)),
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
                      style: AppTheme.monoStyle(
                        context,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.accentColor(context),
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
          if (state.isBuildingAdmin &&
              society.committeeInviteCode.isNotEmpty) ...[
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
                        style: AppTheme.monoStyle(
                          context,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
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
                        content: Text('Committee Invitation Code copied'),
                      ),
                    );
                  },
                  icon: Icon(Icons.copy_rounded,
                      size: 20, color: AppTheme.accentColor(context)),
                ),
                IconButton(
                  tooltip: 'Regenerate Code',
                  onPressed: () {
                    StateScope.read(context).regenerateCommitteeInviteCode();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Committee Invitation Code updated'),
                      ),
                    );
                  },
                  icon: Icon(Icons.refresh_rounded,
                      size: 20, color: AppTheme.accentColor(context)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _residentFilterChip(String label, ApprovalStatus? status) {
    return ChoiceChip(
      label: Text(label),
      selected: _residentFilter == status,
      onSelected: (_) => setState(() => _residentFilter = status),
    );
  }

  Widget _committeeFilterChip(String label, ApprovalStatus? status) {
    return ChoiceChip(
      label: Text(label),
      selected: _committeeFilter == status,
      onSelected: (_) => setState(() => _committeeFilter = status),
    );
  }

  Widget _residentRequestCard(
    BuildContext context,
    UserModel resident, {
    required SocietyModel? society,
    required bool canVerify,
  }) {
    final (textCol, bgCol) = _statusColors(context, resident.approvalStatus);
    final isBusy = _processingIds.contains(resident.id);
    final requestDate = resident.createdAt != null
        ? AppFormatters.shortDate(resident.createdAt!)
        : 'Recent';

    return AppCard(
      onTap: () => _showMemberDetailsDialog(context, resident, society),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _memberAvatar(context, resident),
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
                      'Flat ${resident.flatNumber}${resident.wing != 'N/A' && resident.wing.isNotEmpty ? ' • ${resident.wing}' : ''} • ${society?.name ?? resident.societyId}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: _statusLabel(resident.approvalStatus),
                textColor: textCol,
                bgColor: bgCol,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              if (resident.residentCode != null &&
                  resident.residentCode!.isNotEmpty)
                _metaChip(context, Icons.qr_code_rounded,
                    'Code: ${resident.residentCode!}'),
              _metaChip(context, Icons.phone_outlined, resident.phone),
              _metaChip(
                  context, Icons.calendar_today_outlined, 'Requested: $requestDate'),
            ],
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
                  onPressed: isBusy
                      ? null
                      : () => _confirmAndReviewResident(
                            context,
                            resident,
                            approve: false,
                          ),
                  icon: isBusy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.success,
                  ),
                  onPressed: isBusy
                      ? null
                      : () => _confirmAndReviewResident(
                            context,
                            resident,
                            approve: true,
                          ),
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

  Widget _metaChip(BuildContext context, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.textMutedColor(context)),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondaryColor(context),
          ),
        ),
      ],
    );
  }

  Widget _committeeDesktopTable(
    BuildContext context,
    SocietyState state,
    List<UserModel> members,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Member')),
            DataColumn(label: Text('Designation')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('Contact')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: members.map((member) {
            final (textCol, bgCol) =
                _statusColors(context, member.approvalStatus);
            final isSelf = member.id == state.currentUser?.id;
            final isAdmin = member.isSocietyAdmin ||
                member.id == state.currentSociety?.buildingAdminId;
            return DataRow(
              cells: [
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _memberAvatar(
                        context,
                        member,
                        bgColor: AppTheme.navyPrimary,
                        fgColor: Colors.white,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        isSelf ? '${member.name} (You)' : member.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  onTap: () => _showMemberDetailsDialog(
                    context,
                    member,
                    state.currentSociety,
                  ),
                ),
                DataCell(Text(member.designation ?? 'Committee Member')),
                DataCell(Text(member.email)),
                DataCell(Text(member.phone)),
                DataCell(
                  StatusBadge(
                    label: _statusLabel(member.approvalStatus),
                    textColor: textCol,
                    bgColor: bgCol,
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'View Details',
                        icon: const Icon(Icons.visibility_outlined, size: 19),
                        onPressed: () => _showMemberDetailsDialog(
                          context,
                          member,
                          state.currentSociety,
                        ),
                      ),
                      if (state.isBuildingAdmin &&
                          !isSelf &&
                          !isAdmin &&
                          member.isPending) ...[
                        IconButton(
                          tooltip: 'Approve',
                          icon: const Icon(Icons.check_circle_outline,
                              color: AppTheme.success),
                          onPressed: () => _confirmAndReviewCommitteeMember(
                            context,
                            member,
                            approve: true,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Reject',
                          icon: const Icon(Icons.cancel_outlined,
                              color: AppTheme.danger),
                          onPressed: () => _confirmAndReviewCommitteeMember(
                            context,
                            member,
                            approve: false,
                          ),
                        ),
                      ],
                      if (state.isBuildingAdmin &&
                          !isSelf &&
                          !isAdmin &&
                          member.isApproved) ...[
                        IconButton(
                          tooltip: 'Change Designation',
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          onPressed: () =>
                              _showChangeDesignationDialog(context, member),
                        ),
                        IconButton(
                          tooltip: 'Edit Permissions',
                          icon: const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 19,
                          ),
                          onPressed: () =>
                              _showEditPermissionsDialog(context, member),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _committeeCard(
    BuildContext context,
    SocietyState state,
    UserModel member,
  ) {
    final (textCol, bgCol) = _statusColors(context, member.approvalStatus);
    final canManage = state.isBuildingAdmin;
    final isSelf = member.id == state.currentUser?.id;
    final isAdmin = member.isSocietyAdmin ||
        member.id == state.currentSociety?.buildingAdminId;
    final isBusy = _processingIds.contains(member.id);

    return AppCard(
      onTap: () => _showMemberDetailsDialog(context, member, state.currentSociety),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _memberAvatar(
                context,
                member,
                bgColor: AppTheme.navyPrimary,
                fgColor: Colors.white,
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusBadge(
                    label: _statusLabel(member.approvalStatus),
                    textColor: textCol,
                    bgColor: bgCol,
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 4),
                    StatusBadge(
                      label: 'Building Admin',
                      textColor: AppTheme.headingColor(context),
                      bgColor: AppTheme.softSkyColor(context),
                    ),
                  ],
                ],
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
                  textColor: AppTheme.successTextColor(context),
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
          if (canManage && !isSelf && !isAdmin && member.isPending) ...[
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.danger,
                    side: const BorderSide(color: AppTheme.danger),
                  ),
                  onPressed: isBusy
                      ? null
                      : () => _confirmAndReviewCommitteeMember(
                            context,
                            member,
                            approve: false,
                          ),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.success,
                  ),
                  onPressed: isBusy
                      ? null
                      : () => _confirmAndReviewCommitteeMember(
                            context,
                            member,
                            approve: true,
                          ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Approve'),
                ),
              ],
            ),
          ],
          if (canManage && !isSelf && !isAdmin && member.isApproved) ...[
            const Divider(height: 18),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () =>
                      _showChangeDesignationDialog(context, member),
                  icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                  label: const Text('Change Designation'),
                ),
                TextButton.icon(
                  onPressed: () => _showEditPermissionsDialog(context, member),
                  icon: const Icon(Icons.admin_panel_settings_outlined,
                      size: 18),
                  label: const Text('Permissions'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmAndReviewResident(
    BuildContext context,
    UserModel resident, {
    required bool approve,
  }) async {
    final confirmed = await _showConfirmDialog(
      context,
      title: approve ? 'Approve Resident Request' : 'Reject Resident Request',
      message: approve
          ? 'Approve ${resident.name} (Flat ${resident.flatNumber}) to access the Resident Dashboard?'
          : 'Reject resident request from ${resident.name} (Flat ${resident.flatNumber})?',
      confirmLabel: approve ? 'Approve' : 'Reject',
      confirmColor: approve ? AppTheme.success : AppTheme.danger,
    );
    if (!confirmed || !context.mounted) return;

    setState(() => _processingIds.add(resident.id));
    try {
      await StateScope.read(context).reviewResidentRegistrationAsync(
        userId: resident.id,
        approve: approve,
      );
      if (!context.mounted) return;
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
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(resident.id));
      }
    }
  }

  Future<void> _confirmAndReviewCommitteeMember(
    BuildContext context,
    UserModel member, {
    required bool approve,
  }) async {
    final confirmed = await _showConfirmDialog(
      context,
      title: approve
          ? 'Approve Committee Member'
          : 'Reject Committee Member Request',
      message: approve
          ? 'Approve ${member.name} (${member.designation ?? 'Committee Member'}) to access the Committee Dashboard?'
          : 'Reject committee request from ${member.name}?',
      confirmLabel: approve ? 'Approve' : 'Reject',
      confirmColor: approve ? AppTheme.success : AppTheme.danger,
    );
    if (!confirmed || !context.mounted) return;

    setState(() => _processingIds.add(member.id));
    try {
      await StateScope.read(context).reviewCommitteeMemberAsync(
        memberId: member.id,
        approve: approve,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? '${member.name} approved as ${member.designation ?? 'Committee Member'}'
                : '${member.name} request rejected',
          ),
        ),
      );
    } on SocietyAccessException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(member.id));
      }
    }
  }

  Future<bool> _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: confirmColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showMemberDetailsDialog(
    BuildContext context,
    UserModel member,
    SocietyModel? society,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            _memberAvatar(context, member),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                member.name,
                style: const TextStyle(fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailLine('Role',
                member.isSocietyAdmin ? 'Building Admin' : member.role.label),
            if (member.designation != null)
              _detailLine('Designation', member.designation!),
            _detailLine('Building', society?.name ?? member.societyId),
            _detailLine('Flat / Wing', '${member.flatNumber} • ${member.wing}'),
            if (member.residentCode != null && member.residentCode!.isNotEmpty)
              _detailLine('Resident Code', member.residentCode!),
            _detailLine('Email', member.email),
            _detailLine('Contact Number', member.phone),
            _detailLine('Approval Status', _statusLabel(member.approvalStatus)),
            if (member.createdAt != null)
              _detailLine(
                  'Request Date', AppFormatters.shortDate(member.createdAt!)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textPrimaryColor(context),
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  void _showChangeDesignationDialog(BuildContext context, UserModel member) {
    String selected = AppConstants.committeeDesignations.contains(member.designation)
        ? member.designation!
        : AppConstants.committeeDesignations.last;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Change Designation: ${member.name}'),
          content: DropdownButtonFormField<String>(
            initialValue: selected,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Committee Designation',
            ),
            items: AppConstants.committeeDesignations
                .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                .toList(),
            onChanged: (v) {
              if (v != null) setDlg(() => selected = v);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await StateScope.read(context)
                      .updateCommitteeDesignationAsync(
                    memberId: member.id,
                    designation: selected,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${member.name} updated to $selected',
                      ),
                    ),
                  );
                } on SocietyAccessException catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message)),
                  );
                }
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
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
              _memberAvatar(
                context,
                applicant,
                bgColor: AppTheme.softWarningColor(context),
                fgColor: AppTheme.warning,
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
                label: 'Pending',
                textColor: AppTheme.warningTextColor(context),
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
                  onPressed: () async {
                    final confirmed = await _showConfirmDialog(
                      context,
                      title: 'Reject Committee Request',
                      message:
                          'Reject committee request from ${applicant.name}?',
                      confirmLabel: 'Reject',
                      confirmColor: AppTheme.danger,
                    );
                    if (!confirmed || !context.mounted) return;
                    await StateScope.read(context).reviewCommitteeApplicantAsync(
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
    String selectedPosition = AppConstants.committeeDesignations
            .contains(applicant.requestedPosition)
        ? applicant.requestedPosition!
        : 'Committee Member';
    bool canVerify = true;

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
                  labelText: 'Assigned Committee Designation',
                ),
                items: AppConstants.committeeDesignations
                    .map(
                      (p) => DropdownMenuItem(
                        value: p,
                        child: Text(p),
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await StateScope.read(context).reviewCommitteeApplicantAsync(
                  userId: applicant.id,
                  approve: true,
                  assignedDesignation: selectedPosition,
                  canVerifyResidents: canVerify,
                  canManageCommittee: false,
                );
                if (!context.mounted) return;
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


  void _showEditPermissionsDialog(BuildContext context, UserModel member) {
    bool canVerify = member.canVerifyResidents;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Permissions: ${member.name}'),
          content: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Verify Residents'),
            subtitle: const Text('Approve or reject resident requests'),
            value: canVerify,
            onChanged: (v) => setDlg(() => canVerify = v),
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
                    canManageCommittee: false,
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


    final flatCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String selectedDesignation = AppConstants.committeeDesignations.last;

    final state = StateScope.read(context);
    final approvedResidents = state.societyResidents
        .where((r) => r.approvalStatus == ApprovalStatus.approved)
        .toList();

    bool promoteExisting = false;
    UserModel? selectedResident =
        approvedResidents.isNotEmpty ? approvedResidents.first : null;
    bool canVerify = true;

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
                        labelText: 'Flat Number or Resident Code (Optional)',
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

                      labelText: 'Committee Designation *'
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
                            canManageCommittee: false,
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
                            canManageCommittee: false,
                          );
                        }
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Committee member added successfully'),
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
