import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final contacts = state.emergencyContacts;

    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Contacts')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFB91C1C), Color(0xFFDC2626)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.sos_rounded, color: Colors.white, size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Instant Society SOS Alert',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Notify Main Gate Security & Committee with your flat (${state.currentUser?.flatNumber ?? 'A-402'}).',
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFB91C1C),
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Trigger SOS Alert?'),
                        content: Text(
                          'Send an urgent distress alert from ${state.currentUser?.flatNumber ?? 'A-402'} to Main Gate Security Desk?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
                            onPressed: () {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'SOS Alert sent to Main Gate Security & Supervisors! (Demo)',
                                  ),
                                ),
                              );
                            },
                            child: const Text('Send SOS'),
                          ),
                        ],
                      ),
                    );
                  },
                  child: const Text('SOS'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: '24x7 Helplines & Escalation'),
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
                            ? AppTheme.dangerSoft
                            : AppTheme.skySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _iconForCategory(c.category),
                        color: c.category == 'Public Emergency'
                            ? AppTheme.danger
                            : AppTheme.navyPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: AppTheme.navyPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.subtitle,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          StatusBadge(
                            label: c.isAvailable24x7 ? '24x7 Active' : 'Office Hours',
                            textColor: c.isAvailable24x7
                                ? AppTheme.success
                                : AppTheme.navyPrimary,
                            bgColor: c.isAvailable24x7
                                ? AppTheme.successSoft
                                : AppTheme.skySoft,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Dialing ${c.title}: ${c.phone}')),
                        );
                      },
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: Text(c.phone.length <= 5 ? c.phone : 'Call'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.navyPrimary,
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
