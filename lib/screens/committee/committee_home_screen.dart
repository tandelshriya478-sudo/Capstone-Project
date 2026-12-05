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

    final pendingResidents =
        state.pendingResidentsCount + state.pendingCommitteeCount;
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
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.navyDark, AppTheme.navyPrimary, AppTheme.navyLight],
            ),
            borderRadius: BorderRadius.circular(20),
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
                            color: AppTheme.skyLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user?.name ?? s.tr('committee_member'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${user?.designation ?? s.tr('committee_member')} • ${state.currentSociety?.name ?? s.tr('society_name')} (${state.currentSociety?.id ?? AppConstants.defaultSocietyId})',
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
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AppTheme.skyLight,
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
                value: '${pendingResidents + pendingWorkers + pendingListings}',
                subtitle:
                    '$pendingResidents residents • $pendingWorkers ${s.tr('dom_workers')} • $pendingListings ${s.tr('properties')}',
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
              'Residents',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MemberManagementScreen(),
                ),
              ),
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
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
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
}
