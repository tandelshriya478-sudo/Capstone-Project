import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../shared/accounts_screen.dart';
import '../shared/announcements_screen.dart';
import '../shared/documents_screen.dart';
import '../shared/domestic_workers_screen.dart';
import '../shared/parking_screen.dart';
import '../shared/properties_screen.dart';
import '../shared/staff_screen.dart';

class CommitteeOperationsScreen extends StatelessWidget {
  const CommitteeOperationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final pendingWorkers =
        state.domesticWorkers.where((w) => !w.isVerified).length;
    final pendingProperties =
        state.propertyListings.where((p) => !p.isApproved).length;

    final items = [
      _OperationItem(
        title: 'Manage Announcements',
        subtitle: 'Create, edit, pin & delete society notices',
        badge: '${state.announcements.length} Active',
        icon: Icons.campaign_rounded,
        color: AppTheme.navyPrimary,
        builder: (_) => const AnnouncementsScreen(allowManagement: true),
      ),
      _OperationItem(
        title: 'MOM, AGM & Event Docs',
        subtitle: 'Upload meeting minutes, AGM packs & letters',
        badge: '${state.documents.length} Files',
        icon: Icons.upload_file_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const DocumentsScreen(allowManagement: true),
      ),
      _OperationItem(
        title: 'Accounts & Expenses',
        subtitle: 'Add income/expenses & toggle resident dues',
        badge: '${state.transactions.length} Entries',
        icon: Icons.account_balance_wallet_rounded,
        color: AppTheme.success,
        builder: (_) => const AccountsScreen(allowManagement: true),
      ),
      _OperationItem(
        title: 'Parking Allocation',
        subtitle: 'Assign flats, add bays & manage visitor zones',
        badge: '${state.parkingSlots.length} Slots',
        icon: Icons.local_parking_rounded,
        color: AppTheme.navyLight,
        builder: (_) => const ParkingScreen(allowManagement: true),
      ),
      _OperationItem(
        title: 'Security & Society Staff',
        subtitle: 'Manage guards, technicians & shift duties',
        badge: '${state.staff.length} Staff',
        icon: Icons.security_rounded,
        color: AppTheme.warning,
        builder: (_) => const StaffScreen(allowManagement: true),
      ),
      _OperationItem(
        title: 'Domestic Worker Management',
        subtitle: 'Approve QR passes & monitor gate logs',
        badge: pendingWorkers > 0 ? '$pendingWorkers Pending' : 'All Verified',
        icon: Icons.badge_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const DomesticWorkersScreen(allowManagement: true),
      ),
      _OperationItem(
        title: 'Flat Selling & Rental',
        subtitle: 'Approve, close, or add property listings',
        badge: pendingProperties > 0
            ? '$pendingProperties Pending'
            : '${state.propertyListings.length} Listings',
        icon: Icons.home_work_rounded,
        color: AppTheme.navyPrimary,
        builder: (_) => const PropertiesScreen(allowManagement: true),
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
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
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
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navyPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: item.badge,
                textColor: AppTheme.navyPrimary,
                bgColor: AppTheme.skySoft,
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
