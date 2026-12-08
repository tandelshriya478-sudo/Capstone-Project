import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../shared/accounts_screen.dart';
import '../shared/announcements_screen.dart';
import '../shared/documents_screen.dart';
import '../shared/domestic_workers_screen.dart';
import '../shared/emergency_contacts_screen.dart';
import '../shared/help_support_screen.dart';
import '../shared/parking_screen.dart';
import '../shared/properties_screen.dart';
import '../shared/staff_screen.dart';
import 'ai_document_search_screen.dart';

class ResidentServicesScreen extends StatelessWidget {
  const ResidentServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;

    final modules = [
      _ServiceItem(
        title: s.tr('srv_announcements'),
        subtitle: s.tr('srv_announcements_sub'),
        icon: Icons.campaign_rounded,
        color: AppTheme.accentColor(context),
        builder: (_) => const AnnouncementsScreen(),
      ),
      _ServiceItem(
        title: s.tr('srv_mom'),
        subtitle: s.tr('srv_mom_sub'),
        icon: Icons.description_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const DocumentsScreen(initialFilter: DocumentType.mom),
      ),
      _ServiceItem(
        title: s.tr('srv_agm'),
        subtitle: s.tr('srv_agm_sub'),
        icon: Icons.account_balance_rounded,
        color: AppTheme.isDark(context) ? AppTheme.skyLight : AppTheme.navyLight,
        builder: (_) => const DocumentsScreen(initialFilter: DocumentType.agm),
      ),
      _ServiceItem(
        title: s.tr('srv_accounts'),
        subtitle: s.tr('srv_accounts_sub'),
        icon: Icons.account_balance_wallet_rounded,
        color: AppTheme.success,
        builder: (_) => const AccountsScreen(),
      ),
      _ServiceItem(
        title: s.tr('srv_parking'),
        subtitle: s.tr('srv_parking_sub'),
        icon: Icons.local_parking_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const ParkingScreen(),
      ),
      _ServiceItem(
        title: s.tr('srv_properties'),
        subtitle: s.tr('srv_properties_sub'),
        icon: Icons.home_work_rounded,
        color: AppTheme.accentColor(context),
        builder: (_) => const PropertiesScreen(),
      ),
      _ServiceItem(
        title: s.tr('srv_staff'),
        subtitle: s.tr('srv_staff_sub'),
        icon: Icons.security_rounded,
        color: AppTheme.warning,
        builder: (_) => const StaffScreen(),
      ),
      _ServiceItem(
        title: s.tr('srv_workers'),
        subtitle: s.tr('srv_workers_sub'),
        icon: Icons.badge_rounded,
        color: AppTheme.isDark(context) ? AppTheme.skyLight : AppTheme.navyLight,
        builder: (_) => const DomesticWorkersScreen(),
      ),
      _ServiceItem(
        title: s.tr('srv_emergency'),
        subtitle: s.tr('srv_emergency_sub'),
        icon: Icons.emergency_rounded,
        color: AppTheme.danger,
        builder: (_) => const EmergencyContactsScreen(),
      ),
      _ServiceItem(
        title: 'Help & Support Desk',
        subtitle: 'Raise support tickets & send society voice messages',
        icon: Icons.support_agent_rounded,
        color: AppTheme.accentColor(context),
        builder: (_) => const HelpSupportScreen(),
      ),
      _ServiceItem(
        title: s.tr('srv_ai_search'),
        subtitle: s.tr('srv_ai_search_sub'),
        icon: Icons.manage_search_rounded,
        color: AppTheme.skySecondary,
        builder: (_) => const AiDocumentSearchScreen(),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          s.tr('all_services'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.headingColor(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.tr('all_services_sub'),
          style: TextStyle(
              fontSize: 13, color: AppTheme.textSecondaryColor(context)),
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
                          color: m.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(m.icon, color: m.color, size: 22),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.headingColor(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m.subtitle,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondaryColor(context),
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
