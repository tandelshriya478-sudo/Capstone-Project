import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../shared/accounts_screen.dart';
import '../shared/announcements_screen.dart';
import '../shared/documents_screen.dart';
import '../shared/domestic_workers_screen.dart';
import '../shared/help_support_screen.dart';
import '../shared/parking_screen.dart';
import '../shared/properties_screen.dart';
import '../shared/staff_screen.dart';
import 'member_management_screen.dart';

class CommitteeOperationsScreen extends StatelessWidget {
  const CommitteeOperationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final pendingResidents = state.pendingResidentsCount;
    final pendingCommittee = state.pendingCommitteeApprovalsCount;
    final pendingTotal = pendingResidents + pendingCommittee;
    final pendingWorkers =
        state.domesticWorkers.where((w) => !w.isVerified).length;
    final pendingProperties =
        state.propertyListings.where((p) => !p.isApproved).length;

    final items = [
      _OperationItem(
        title: 'Residents & Committee Access',
        subtitle:
            'Resident approval requests, resident directory & committee management',
        badge: pendingTotal > 0
            ? '$pendingTotal Pending'
            : '${state.societyResidents.length} Residents',
        icon: Icons.how_to_reg_rounded,
        color: AppTheme.warning,
        builder: (_) => const MemberManagementScreen(),
      ),
      _OperationItem(
        title: s.tr('op_announcements_title'),
        subtitle: s.tr('op_announcements_sub'),
        badge: '${state.announcements.length} ${s.tr('active_suffix')}',
        icon: Icons.campaign_rounded,
        color: AppTheme.accentColor(context),
        builder: (_) => const AnnouncementsScreen(allowManagement: true),
      ),
      _OperationItem(
        title: s.tr('op_docs_title'),
        subtitle: s.tr('op_docs_sub'),
        badge: '${state.documents.length} ${s.tr('files_suffix')}',
        icon: Icons.upload_file_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const DocumentsScreen(allowManagement: true),
      ),
      _OperationItem(
        title: s.tr('op_accounts_title'),
        subtitle: s.tr('op_accounts_sub'),
        badge: '${state.transactions.length} ${s.tr('entries_suffix')}',
        icon: Icons.account_balance_wallet_rounded,
        color: AppTheme.success,
        builder: (_) => const AccountsScreen(allowManagement: true),
      ),
      _OperationItem(
        title: s.tr('op_parking_title'),
        subtitle: s.tr('op_parking_sub'),
        badge: '${state.parkingSlots.length} ${s.tr('slots_suffix')}',
        icon: Icons.local_parking_rounded,
        color: AppTheme.isDark(context) ? AppTheme.skyLight : AppTheme.navyLight,
        builder: (_) => const ParkingScreen(allowManagement: true),
      ),
      _OperationItem(
        title: s.tr('op_staff_title'),
        subtitle: s.tr('op_staff_sub'),
        badge: '${state.staff.length} ${s.tr('staff_suffix')}',
        icon: Icons.security_rounded,
        color: AppTheme.warning,
        builder: (_) => const StaffScreen(allowManagement: true),
      ),
      _OperationItem(
        title: s.tr('op_workers_title'),
        subtitle: s.tr('op_workers_sub'),
        badge: pendingWorkers > 0
            ? '$pendingWorkers ${s.tr('pending_suffix')}'
            : s.tr('all_verified'),
        icon: Icons.badge_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const DomesticWorkersScreen(allowManagement: true),
      ),
      _OperationItem(
        title: s.tr('op_properties_title'),
        subtitle: s.tr('op_properties_sub'),
        badge: pendingProperties > 0
            ? '$pendingProperties ${s.tr('pending_suffix')}'
            : '${state.propertyListings.length} ${s.tr('listings_suffix')}',
        icon: Icons.home_work_rounded,
        color: AppTheme.accentColor(context),
        builder: (_) => const PropertiesScreen(allowManagement: true),
      ),
      _OperationItem(
        title: 'Help & Support + Voice Desk',
        subtitle: 'Manage resident support tickets and voice messages',
        badge: '${state.supportIssues.length} Tickets',
        icon: Icons.support_agent_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const HelpSupportScreen(allowManagement: true),
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        final item = items[idx];
        return AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: item.builder),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
                child: Icon(item.icon, color: item.color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: item.badge,
                textColor: AppTheme.accentColor(context),
                bgColor: AppTheme.softSkyColor(context),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OperationItem {
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color color;
  final WidgetBuilder builder;

  const _OperationItem({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.color,
    required this.builder,
  });
}
