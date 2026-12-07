import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../auth/language_selection_screen.dart';
import '../auth/welcome_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final user = state.currentUser;
    final society = state.currentSociety;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppTheme.accentBlue,
                foregroundColor: AppTheme.pureWhite,
                child: Text(
                  (user?.name ?? 'U').substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontHeading,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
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
                        fontFamily: AppTheme.fontHeading,
                        color: AppTheme.pureWhite,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${user?.flatNumber ?? ''} • ${user?.wing ?? ''} • ${user != null ? s.roleLabel(user.role) : ''}',
                      style: const TextStyle(
                          color: AppTheme.darkPrimary, fontSize: 13),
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
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.headingColor(context),
                ),
              ),
              const SizedBox(height: 10),
              _infoRow(
                context,
                Icons.apartment_rounded,
                s.tr('society'),
                society?.name ?? s.tr('society_name'),
              ),
              _infoRow(
                context,
                Icons.badge_outlined,
                'Society ID',
                society?.id ?? AppConstants.defaultSocietyId,
              ),
              if (user?.residentCode != null && user!.residentCode!.isNotEmpty)
                _infoRow(
                  context,
                  Icons.qr_code_rounded,
                  'Resident Code',
                  user.residentCode!,
                ),
              _infoRow(
                context,
                Icons.phone_outlined,
                'Contact',
                '${user?.phone ?? '-'} • ${user?.email ?? '-'}',
              ),
              _infoRow(
                context,
                Icons.verified_outlined,
                'Status',
                user?.approvalStatus.label ?? '-',
              ),
              if (user?.designation != null)
                _infoRow(context, Icons.verified_user_outlined, s.tr('designation'),
                    user!.designation!),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.softSkyColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.translate_rounded,
                  color: AppTheme.accentColor(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tr('preferred_language'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${state.selectedLanguage.nativeName} (${state.selectedLanguage.englishName})',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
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
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.softSkyColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  state.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: AppTheme.accentColor(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tr('dark_mode'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.tr('dark_mode_sub'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: state.isDarkMode,
                onChanged: state.setDarkMode,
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
                  Icon(Icons.domain_rounded,
                      size: 18, color: AppTheme.accentColor(context)),
                  const SizedBox(width: 8),
                  Text(
                    'Building Details',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.headingColor(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _infoRow(
                context,
                Icons.apartment_rounded,
                'Building Name',
                society?.name ?? s.tr('society_name'),
              ),
              if (society?.address != null && society!.address!.isNotEmpty)
                _infoRow(
                  context,
                  Icons.location_on_outlined,
                  'Address',
                  society.address!,
                ),
              _infoRow(
                context,
                Icons.layers_outlined,
                'Wings',
                society != null && society.wings.isNotEmpty
                    ? society.wings.join(', ')
                    : 'Main Building',
              ),
              if (state.isBuildingAdmin)
                _infoRow(
                  context,
                  Icons.admin_panel_settings_outlined,
                  'Role',
                  'Building Admin',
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
                  Icon(Icons.integration_instructions_outlined,
                      color: AppTheme.accentColor(context)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.tr('arch_ready_title'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '• Role-based authentication & society-isolated data access\n'
                '• Firebase Auth, Firestore, Storage & FCM hooks\n'
                '• Python, Scikit-learn & NLTK AI endpoints',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondaryColor(context),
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

  Widget _infoRow(
      BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.skySecondary),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: label == 'Society ID'
                  ? AppTheme.monoStyle(
                      context,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    )
                  : TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.headingColor(context),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
