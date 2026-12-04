import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../shared/accounts_screen.dart';
import '../shared/announcements_screen.dart';
import '../shared/documents_screen.dart';
import '../shared/domestic_workers_screen.dart';
import '../shared/emergency_contacts_screen.dart';
import '../shared/parking_screen.dart';
import '../shared/properties_screen.dart';
import '../shared/staff_screen.dart';
import 'ai_document_search_screen.dart';

class ResidentServicesScreen extends StatelessWidget {
  const ResidentServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final modules = [
      _ServiceItem(
        title: 'Announcements',
        subtitle: 'Society notices & updates',
        icon: Icons.campaign_rounded,
        color: AppTheme.navyPrimary,
        builder: (_) => const AnnouncementsScreen(),
      ),
      _ServiceItem(
        title: 'MOM Documents',
        subtitle: 'Minutes of Meetings',
        icon: Icons.description_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const DocumentsScreen(initialFilter: DocumentType.mom),
      ),
      _ServiceItem(
        title: 'AGM & Event Letters',
        subtitle: 'Annual reports & invites',
        icon: Icons.account_balance_rounded,
        color: AppTheme.navyLight,
        builder: (_) => const DocumentsScreen(initialFilter: DocumentType.agm),
      ),
      _ServiceItem(
        title: 'Accounts & Expenses',
        subtitle: 'Dues, receipts & ledger',
        icon: Icons.account_balance_wallet_rounded,
        color: AppTheme.success,
        builder: (_) => const AccountsScreen(),
      ),
      _ServiceItem(
        title: 'Parking Info',
        subtitle: 'Slots & visitor bays',
        icon: Icons.local_parking_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const ParkingScreen(),
      ),
      _ServiceItem(
        title: 'Flat Sale & Rent',
        subtitle: 'Verified society listings',
        icon: Icons.home_work_rounded,
        color: AppTheme.navyPrimary,
        builder: (_) => const PropertiesScreen(),
      ),
      _ServiceItem(
        title: 'Security & Staff',
        subtitle: 'Guards, plumber, shifts',
        icon: Icons.security_rounded,
        color: AppTheme.warning,
        builder: (_) => const StaffScreen(),
      ),
      _ServiceItem(
        title: 'Domestic Workers',
        subtitle: 'Register & track passes',
        icon: Icons.badge_rounded,
        color: AppTheme.navyLight,
        builder: (_) => const DomesticWorkersScreen(),
      ),
      _ServiceItem(
        title: 'Emergency Contacts',
        subtitle: 'SOS, Police, Fire, Lift',
        icon: Icons.emergency_rounded,
        color: AppTheme.danger,
        builder: (_) => const EmergencyContactsScreen(),
      ),
      _ServiceItem(
        title: 'AI Doc Search',
        subtitle: 'Smart semantic search',
        icon: Icons.manage_search_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const AiDocumentSearchScreen(),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'All Society Services',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.navyPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Access every society facility, record, and directory from one place.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossCount = constraints.maxWidth > 620 ? 3 : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: modules.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossCount,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
              ),
              itemBuilder: (_, idx) {
                final m = modules[idx];
                return AppCard(
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(builder: m.builder));
                  },
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: m.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(m.icon, color: m.color, size: 22),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navyPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m.subtitle,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _ServiceItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final WidgetBuilder builder;

  const _ServiceItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.builder,
  });
}
