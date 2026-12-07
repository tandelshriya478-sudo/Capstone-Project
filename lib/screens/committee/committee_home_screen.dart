import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../shared/accounts_screen.dart';
import '../shared/announcements_screen.dart';
import '../shared/documents_screen.dart';
import '../shared/domestic_workers_screen.dart';
import '../shared/parking_screen.dart';
import '../shared/properties_screen.dart';
import '../shared/staff_screen.dart';
import 'member_management_screen.dart';

class CommitteeHomeScreen extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;

  const CommitteeHomeScreen({super.key, required this.onSwitchTab});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final user = state.currentUser;

    final pendingResidents = state.pendingResidentsCount;
    final pendingCommittee = state.pendingCommitteeApprovalsCount;
    final pendingTotal = pendingResidents + pendingCommittee;
    final pendingWorkers =
        state.domesticWorkers.where((w) => !w.isVerified).length;
    final pendingListings =
        state.propertyListings.where((p) => !p.isApproved).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.tr('committee_console'),
                          style: const TextStyle(
                            color: AppTheme.darkPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user?.name ?? s.tr('committee_member'),
                          style: const TextStyle(
                            fontFamily: AppTheme.fontHeading,
                            color: AppTheme.pureWhite,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${state.isBuildingAdmin ? 'Building Admin' : (user?.designation ?? s.tr('committee_member'))} • ${state.currentSociety?.name ?? s.tr('society_name')} (${state.currentSociety?.id ?? AppConstants.defaultSocietyId})',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.pureWhite.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AppTheme.pureWhite,
                      size: 28,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _heroStat(
                        '${state.totalResidents}', s.tr('total_residents')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _heroStat('${state.totalFlats}', s.tr('total_flats')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _heroStat(
                        '${state.openComplaintsCount}', s.tr('open_tickets')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: s.tr('high_priority'),
                value: '${state.highPriorityOpenCount}',
                subtitle: s.tr('requires_attention'),
                icon: Icons.priority_high_rounded,
                accentColor: AppTheme.danger,
                onTap: () => onSwitchTab(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: s.tr('resolved_tickets'),
                value: '${state.resolvedComplaintsCount}',
                subtitle: s.tr('view_trend_charts'),
                icon: Icons.analytics_rounded,
                accentColor: AppTheme.success,
                onTap: () => onSwitchTab(3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: s.tr('corpus_balance'),
                value: AppFormatters.currency(state.societyBalance),
                subtitle: s.tr('manage_accounts'),
                icon: Icons.account_balance_wallet_rounded,
                accentColor: AppTheme.accentColor(context),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AccountsScreen(allowManagement: true),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: s.tr('pending_approvals'),
                value: '${pendingTotal + pendingWorkers + pendingListings}',
                subtitle:
                    '$pendingResidents residents • $pendingCommittee committee • $pendingWorkers ${s.tr('dom_workers')}',
                icon: Icons.pending_actions_rounded,
                accentColor: AppTheme.warning,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MemberManagementScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: 'Dashboard Overview',
          actionLabel: state.isBuildingAdmin ? 'Building Admin' : 'Committee',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _overviewMetricTile(
              context,
              label: 'Total Residents',
              value: '${state.totalResidentsCount}',
              color: AppTheme.accentColor(context),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 1),
                ),
              ),
            ),
            _overviewMetricTile(
              context,
              label: 'Approved Residents',
              value: '${state.approvedResidentsCount}',
              color: AppTheme.success,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 1),
                ),
              ),
            ),
            _overviewMetricTile(
              context,
              label: 'Pending Resident Requests',
              value: '${state.pendingResidentsCount}',
              color: AppTheme.warning,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 0),
                ),
              ),
            ),
            _overviewMetricTile(
              context,
              label: 'Total Committee Members',
              value: '${state.totalCommitteeMembersCount}',
              color: AppTheme.skySecondary,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 2),
                ),
              ),
            ),
            _overviewMetricTile(
              context,
              label: 'Pending Committee Approvals',
              value: '${state.pendingCommitteeApprovalsCount}',
              color: AppTheme.danger,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 3),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: s.tr('committee_controls'),
          actionLabel: s.tr('all_tools'),
          onAction: () => onSwitchTab(2),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _actionTile(
              context,
              Icons.how_to_reg_rounded,
              'Resident Approval Requests',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 0),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.groups_rounded,
              'Resident Management',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 1),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.admin_panel_settings_rounded,
              'Committee Management',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 2),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.verified_user_outlined,
              'Committee Approval Requests',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(initialTab: 3),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.domain_rounded,
              'Building Details',
              () => _showBuildingDetailsDialog(context),
            ),
            _actionTile(
              context,
              Icons.settings_outlined,
              'Settings',
              () => onSwitchTab(4),
            ),
            _actionTile(
              context,
              Icons.campaign_rounded,
              s.tr('announcements'),
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AnnouncementsScreen(allowManagement: true),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.upload_file_rounded,
              s.tr('upload_docs'),
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DocumentsScreen(allowManagement: true),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.local_parking_rounded,
              s.tr('parking'),
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ParkingScreen(allowManagement: true),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.security_rounded,
              s.tr('staff'),
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const StaffScreen(allowManagement: true),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.badge_rounded,
              s.tr('dom_workers'),
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const DomesticWorkersScreen(allowManagement: true),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.home_work_rounded,
              s.tr('properties'),
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PropertiesScreen(allowManagement: true),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: s.tr('priority_complaints_queue'),
          actionLabel: s.tr('manage_all'),
          onAction: () => onSwitchTab(1),
        ),
        const SizedBox(height: 8),
        ...state.complaints
            .where((c) => c.status != ComplaintStatus.resolved)
            .take(3)
            .map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => onSwitchTab(1),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppFormatters.priorityColor(c.priority),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.dummy('${c.id}.title', c.title),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.headingColor(context),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${c.flatNumber} • ${s.categoryLabel(c.category)} • ${s.statusLabel(c.status)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondaryColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: s.priorityLabel(c.priority),
                        textColor: AppFormatters.priorityColor(c.priority),
                        bgColor: AppFormatters.priorityBg(c.priority, context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _heroStat(String val, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            val,
            style: const TextStyle(
              fontFamily: AppTheme.fontHeading,
              color: AppTheme.pureWhite,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _actionTile(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final width = (MediaQuery.of(context).size.width - 52) / 3;
    return SizedBox(
      width: width.clamp(95.0, 180.0),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.accentColor(context), size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.headingColor(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _overviewMetricTile(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    final screenW = MediaQuery.of(context).size.width;
    final cols = screenW >= 960 ? 5 : (screenW >= 600 ? 3 : 2);
    final width = (screenW - 32 - (cols - 1) * 10) / cols;
    return SizedBox(
      width: width.clamp(120.0, 260.0),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: AppTheme.fontHeading,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondaryColor(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBuildingDetailsDialog(BuildContext context) {
    final state = StateScope.of(context);
    final society = state.currentSociety;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Building Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildingInfoRow(ctx, 'Building Name', society?.name ?? '-'),
            _buildingInfoRow(ctx, 'Society ID', society?.id ?? '-'),
            _buildingInfoRow(
              ctx,
              'Address',
              (society?.address != null && society!.address!.isNotEmpty)
                  ? society.address!
                  : 'Not specified',
            ),
            _buildingInfoRow(
              ctx,
              'Wings',
              (society != null && society.wings.isNotEmpty)
                  ? society.wings.join(', ')
                  : 'Main Building',
            ),
            _buildingInfoRow(
              ctx,
              'Residents',
              '${state.approvedResidentsCount} approved / ${state.totalResidentsCount} total',
            ),
            _buildingInfoRow(
              ctx,
              'Committee',
              '${state.totalCommitteeMembersCount} members',
            ),
            if (state.isBuildingAdmin &&
                society != null &&
                society.committeeInviteCode.isNotEmpty)
              _buildingInfoRow(
                ctx,
                'Committee Invite Code',
                society.committeeInviteCode,
              ),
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

  Widget _buildingInfoRow(BuildContext context, String label, String value) {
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
}
