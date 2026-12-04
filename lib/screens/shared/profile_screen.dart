import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../auth/language_selection_screen.dart';
import '../auth/welcome_screen.dart';
import '../committee/committee_shell.dart';
import '../resident/resident_shell.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final user = state.currentUser;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.navyDark, AppTheme.navyPrimary],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppTheme.skySecondary,
                foregroundColor: Colors.white,
                child: Text(
                  (user?.name ?? 'U').substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? s.tr('society_member'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${user?.flatNumber ?? ''} • ${user?.wing ?? ''} • ${user != null ? s.roleLabel(user.role) : ''}',
                      style:
                          const TextStyle(color: AppTheme.skyLight, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.email ?? '',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.tr('member_details'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.navyPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _infoRow(Icons.apartment_rounded, s.tr('society'),
                  s.tr('society_name')),
              _infoRow(Icons.badge_outlined, s.tr('registration_no'),
                  AppConstants.societyRegNo),
              _infoRow(
                  Icons.phone_outlined, s.tr('phone'), user?.phone ?? '-'),
              if (user?.designation != null)
                _infoRow(Icons.verified_user_outlined, s.tr('designation'),
                    user!.designation!),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.skySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  color: AppTheme.navyPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tr('preferred_language'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${state.selectedLanguage.nativeName} (${state.selectedLanguage.englishName})',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navyPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const LanguageSelectionScreen(isSettingsMode: true),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.zero,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: Text(s.tr('change')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          color: AppTheme.skySoft.withValues(alpha: 0.45),
          borderColor: AppTheme.skyLight.withValues(alpha: 0.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.swap_horiz_rounded,
                      color: AppTheme.navyPrimary),
                  const SizedBox(width: 8),
                  Text(
                    s.tr('demo_role_switcher'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                s.tr('role_switcher_sub'),
                style:
                    const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: state.isCommittee
                          ? () {
                              state.switchRolePreview(UserRole.resident);
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                    builder: (_) => const ResidentShell()),
                                (r) => false,
                              );
                            }
                          : null,
                      child: Text(s.tr('resident_view')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: !state.isCommittee
                          ? () {
                              state.switchRolePreview(UserRole.committee);
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                    builder: (_) => const CommitteeShell()),
                                (r) => false,
                              );
                            }
                          : null,
                      child: Text(s.tr('committee_view')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.integration_instructions_outlined,
                      color: AppTheme.navyPrimary),
                  const SizedBox(width: 8),
                  Text(
                    s.tr('arch_ready_title'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                s.tr('arch_ready_body'),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
          onPressed: () {
            state.logout();
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              (r) => false,
            );
          },
          icon: const Icon(Icons.logout_rounded),
          label: Text(s.tr('sign_out')),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.skySecondary),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.navyPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
