import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'help_support_screen.dart';

class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final contacts = state.emergencyContacts;

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('emergency_contacts'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.danger,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            ),
            child: Row(
              children: [
                const Icon(Icons.sos_rounded, color: Colors.white, size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.tr('instant_sos'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${s.tr('sos_sub')} (${state.currentUser?.flatNumber ?? 'A-402'}).',
                        style:
                            const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.pureWhite,
                    foregroundColor: AppTheme.danger,
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text(s.tr('trigger_sos')),
                        content: Text(
                          '${s.tr('trigger_sos_body')} ${state.currentUser?.flatNumber ?? 'A-402'}',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(s.tr('cancel')),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.danger),
                            onPressed: () {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.tr('sos_sent'))),
                              );
                            },
                            child: Text(s.tr('send_sos')),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Text(s.tr('sos_btn')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => HelpSupportScreen(allowManagement: state.isCommittee),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppTheme.softSkyColor(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.support_agent_rounded,
                    color: AppTheme.accentColor(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Help, Support & Voice Desk',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: AppTheme.headingColor(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Submit support issues or send a society voice message',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondaryColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(title: s.tr('helplines_escalation')),
          const SizedBox(height: 10),
          ...contacts.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: c.category == 'Public Emergency'
                            ? AppTheme.softDangerColor(context)
                            : AppTheme.softSkyColor(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _iconForCategory(c.category),
                        color: c.category == 'Public Emergency'
                            ? AppTheme.dangerTextColor(context)
                            : AppTheme.accentColor(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.dummy('${c.id}.title', c.title),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: AppTheme.headingColor(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.dummy('${c.id}.sub', c.subtitle),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSecondaryColor(context),
                            ),
                          ),
                          const SizedBox(height: 5),
                          StatusBadge(
                            label: c.isAvailable24x7
                                ? s.tr('active_24x7')
                                : s.tr('office_hours'),
                            textColor: c.isAvailable24x7
                                ? AppTheme.successTextColor(context)
                                : AppTheme.accentColor(context),
                            bgColor: c.isAvailable24x7
                                ? AppTheme.softSuccessColor(context)
                                : AppTheme.softSkyColor(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  '${s.tr('dialing_prefix')} ${c.title}: ${c.phone}')),
                        );
                      },
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: Text(c.phone.length <= 5 ? c.phone : s.tr('call')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.isDark(context)
                            ? AppTheme.skySecondary
                            : AppTheme.navyPrimary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'Public Emergency':
        return Icons.local_police_rounded;
      case 'Medical':
        return Icons.local_hospital_rounded;
      case 'Utility':
        return Icons.elevator_rounded;
      default:
        return Icons.support_agent_rounded;
    }
  }
}
