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

class CommitteeHomeScreen extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;

  const CommitteeHomeScreen({super.key, required this.onSwitchTab});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final user = state.currentUser;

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
                          'Committee Console',
                          style: const TextStyle(
                            color: AppTheme.skyLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user?.name ?? 'Committee Member',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${user?.designation ?? 'Committee Member'} • ${AppConstants.societyName}',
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
                    child: _heroStat('${state.totalResidents}', 'Total Residents'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _heroStat('${state.totalFlats}', 'Total Flats'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _heroStat('${state.openComplaintsCount}', 'Open Tickets'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Key Statistics Grid
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'High Priority',
                value: '${state.highPriorityOpenCount}',
                subtitle: 'Requires attention',
                icon: Icons.priority_high_rounded,
                accentColor: AppTheme.danger,
                onTap: () => onSwitchTab(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: 'Resolved Tickets',
                value: '${state.resolvedComplaintsCount}',
                subtitle: 'View trend charts',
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
                title: 'Corpus Balance',
                value: AppFormatters.currency(state.societyBalance),
                subtitle: 'Manage accounts',
                icon: Icons.account_balance_wallet_rounded,
                accentColor: AppTheme.navyPrimary,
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
                title: 'Pending Approvals',
                value: '${pendingWorkers + pendingListings}',
                subtitle: '$pendingWorkers workers • $pendingListings flats',
                icon: Icons.pending_actions_rounded,
                accentColor: AppTheme.warning,
                onTap: () => onSwitchTab(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Quick Management Actions
        SectionHeader(
          title: 'Committee Controls',
          actionLabel: 'All Tools',
          onAction: () => onSwitchTab(2),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _actionTile(
              context,
              Icons.campaign_rounded,
              'Announcements',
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
              'Upload Docs',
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
              'Parking',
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
              'Staff',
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
              'Dom. Workers',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DomesticWorkersScreen(allowManagement: true),
                ),
              ),
            ),
            _actionTile(
              context,
              Icons.home_work_rounded,
              'Properties',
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

        // Recent Active Complaints
        SectionHeader(
          title: 'Priority Complaints Queue',
          actionLabel: 'Manage All',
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
                              c.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.navyPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${c.flatNumber} • ${c.category.label} • ${c.status.label}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: c.priority.label,
                        textColor: AppFormatters.priorityColor(c.priority),
                        bgColor: AppFormatters.priorityBg(c.priority),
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
            Icon(icon, color: AppTheme.navyPrimary, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.navyPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
