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
import '../shared/emergency_contacts_screen.dart';
import '../shared/parking_screen.dart';
import '../shared/properties_screen.dart';
import '../shared/staff_screen.dart';
import 'ai_document_search_screen.dart';

class ResidentHomeScreen extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;

  const ResidentHomeScreen({super.key, required this.onSwitchTab});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final user = state.currentUser;
    final pendingDue = state.currentResidentPendingAmount;
    final myFlat = user?.flatNumber ?? 'A-402';
    final myOpenComplaints = state.complaints
        .where((c) => c.flatNumber == myFlat && c.status != ComplaintStatus.resolved)
        .length;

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
                          '${s.hello}, ${user?.name.split(' ').first ?? s.tr('role_resident')}',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontHeading,
                            color: AppTheme.pureWhite,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$myFlat • ${state.currentSociety?.name ?? s.tr('society_name')}${user?.residentCode != null && user!.residentCode!.isNotEmpty ? ' • ${user.residentCode!}' : ''}',
                          style: const TextStyle(
                            color: AppTheme.darkPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      foregroundColor: Colors.white,
                    ),
                    tooltip: s.tr('emergency_contacts'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const EmergencyContactsScreen()),
                      );
                    },
                    icon: const Icon(Icons.sos_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.pureWhite.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pendingDue > 0
                                ? s.tr('maintenance_due')
                                : s.tr('maintenance_status'),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            pendingDue > 0
                                ? AppFormatters.currency(pendingDue)
                                : s.tr('all_clear'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AccountsScreen()),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.skySecondary,
                      ),
                      child: Text(
                        pendingDue > 0 ? s.tr('pay_now') : s.tr('view_ledger'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: s.tr('my_open_tickets'),
                value: '$myOpenComplaints',
                subtitle: s.tr('tap_track_raise'),
                icon: Icons.support_agent_rounded,
                accentColor: AppTheme.warning,
                onTap: () => onSwitchTab(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: s.tr('ai_doc_search'),
                value: '${state.documents.length} ${s.tr('docs_suffix')}',
                subtitle: s.tr('mom_agm_letters'),
                icon: Icons.manage_search_rounded,
                accentColor: AppTheme.skySecondary,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const AiDocumentSearchScreen()),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: s.quickAccessTitle,
          actionLabel: s.tr('view_all'),
          onAction: () => onSwitchTab(3),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 92,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _quickChip(
                context,
                Icons.description_rounded,
                s.tr('mom_agm'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DocumentsScreen()),
                ),
              ),
              _quickChip(
                context,
                Icons.local_parking_rounded,
                s.tr('parking'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ParkingScreen()),
                ),
              ),
              _quickChip(
                context,
                Icons.home_work_rounded,
                s.tr('buy_rent'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PropertiesScreen()),
                ),
              ),
              _quickChip(
                context,
                Icons.badge_rounded,
                s.tr('dom_staff'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DomesticWorkersScreen()),
                ),
              ),
              _quickChip(
                context,
                Icons.security_rounded,
                s.tr('guards'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StaffScreen()),
                ),
              ),
              _quickChip(
                context,
                Icons.smart_toy_rounded,
                s.tr('ai_chat'),
                () => onSwitchTab(2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: s.announcementsTitle,
          actionLabel: s.tr('see_all'),
          onAction: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AnnouncementsScreen()),
            );
          },
        ),
        const SizedBox(height: 8),
        ...state.announcements.take(2).map(
              (ann) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const AnnouncementsScreen()),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusBadge(
                            label: s.term(ann.category),
                            textColor: AppTheme.accentColor(context),
                            bgColor: AppTheme.softSkyColor(context),
                          ),
                          const Spacer(),
                          Text(
                            AppFormatters.relativeTime(ann.createdAt, s),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textMutedColor(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.dummy('${ann.id}.title', ann.title),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: AppTheme.headingColor(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.dummy('${ann.id}.msg', ann.message),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.8,
                          color: AppTheme.textSecondaryColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        const SizedBox(height: 8),
        if (user != null) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.badge_outlined,
                        size: 18, color: AppTheme.accentColor(context)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.tr('member_details'),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.headingColor(context),
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: user.approvalStatus.label,
                      textColor: AppTheme.successTextColor(context),
                      bgColor: AppTheme.softSuccessColor(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${user.name} • Flat ${user.flatNumber}${user.wing != 'N/A' && user.wing.isNotEmpty ? ' (${user.wing})' : ''}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${state.currentSociety?.name ?? s.tr('society_name')} • ${user.phone} • ${user.email}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        AppCard(
          color: AppTheme.softSkyColor(context).withValues(alpha: 0.55),
          borderColor: AppTheme.accentColor(context).withValues(alpha: 0.35),
          onTap: () => onSwitchTab(2),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryNavy,
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
                child: const Icon(Icons.smart_toy_rounded,
                    color: AppTheme.pureWhite, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tr('ask_ai_title'),
                      style: AppTheme.headingStyle(
                        context,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.tr('ask_ai_sub'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: AppTheme.accentColor(context)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quickChip(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 82,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppTheme.accentColor(context), size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimaryColor(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
