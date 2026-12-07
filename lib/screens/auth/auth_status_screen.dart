import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../models/society_model.dart';
import '../../models/user_model.dart';
import '../../widgets/common_widgets.dart';
import 'auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'society_register_screen.dart';

enum AuthStatusType {
  registrationSubmitted,
  pendingApproval,
  registrationApproved,
  registrationRejected,
  invalidSocietyId,
  invalidInvitationCode,
  accountAlreadyExists,
}

class AuthStatusScreen extends StatelessWidget {
  final AuthStatusType type;
  final UserModel? user;
  final SocietyModel? society;
  final bool isCommitteeApplicant;
  final String? customMessage;

  const AuthStatusScreen({
    super.key,
    required this.type,
    this.user,
    this.society,
    this.isCommitteeApplicant = false,
    this.customMessage,
  });

  @override
  Widget build(BuildContext context) {
    final config = _configFor(context);

    return Scaffold(
      appBar: AppBar(title: Text(config.appBarTitle)),
      body: AuthResponsiveContainer(
        child: AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: config.softBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    config.icon,
                    size: 42,
                    color: config.accentColor,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: StatusBadge(
                  label: config.badgeLabel,
                  textColor: config.accentColor,
                  bgColor: config.softBg,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                config.title,
                textAlign: TextAlign.center,
                style: AppTheme.headingStyle(
                  context,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                customMessage ?? config.description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppTheme.textSecondaryColor(context),
                  height: 1.45,
                ),
              ),
              if (user != null || society != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.elevatedColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (user != null)
                        _detailRow(
                          context,
                          isCommitteeApplicant ? 'Applicant' : 'Resident',
                          user!.name,
                        ),
                      if (user?.residentCode != null &&
                          user!.residentCode!.isNotEmpty)
                        _detailRow(
                          context,
                          'Resident Code',
                          user!.residentCode!,
                        ),
                      if (society != null) ...[
                        _detailRow(context, 'Building', society!.name),
                        _detailRow(context, 'Society ID', society!.id),
                      ],
                      if (user != null && user!.flatNumber.isNotEmpty)
                        _detailRow(
                          context,
                          'Flat / Wing',
                          user!.wing != 'N/A' && user!.wing.isNotEmpty
                              ? '${user!.flatNumber} (${user!.wing})'
                              : user!.flatNumber,
                        ),
                      if (user != null && user!.phone.isNotEmpty)
                        _detailRow(
                          context,
                          'Contact',
                          '${user!.phone} • ${user!.email}',
                        ),
                      if (user?.ownershipStatus != null)
                        _detailRow(
                          context,
                          'Ownership',
                          user!.ownershipStatus!.label,
                        ),
                      if (user?.requestedPosition != null)
                        _detailRow(
                          context,
                          'Position',
                          user!.requestedPosition!,
                        ),
                      if (user?.residentCode != null &&
                          user!.residentCode!.isNotEmpty)
                        _detailRow(
                          context,
                          'Resident Code',
                          user!.residentCode!,
                        ),
                      if (user != null)
                        _detailRow(
                          context,
                          'Status',
                          isCommitteeApplicant && !user!.isApproved
                              ? 'Pending Verification'
                              : user!.approvalStatus.label,
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () => config.onPrimary(context),
                child: Text(config.primaryLabel),
              ),
              if (config.secondaryLabel != null &&
                  config.onSecondary != null) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => config.onSecondary!(context),
                  child: Text(config.secondaryLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondaryColor(context),
                fontWeight: FontWeight.w600,
              ),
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
                      color: AppTheme.headingColor(context),
                      fontWeight: FontWeight.w600,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  _StatusVisualConfig _configFor(BuildContext context) {
    switch (type) {
      case AuthStatusType.registrationSubmitted:
        return _StatusVisualConfig(
          appBarTitle: 'Registration Submitted',
          title: 'Registration Submitted',
          badgeLabel: isCommitteeApplicant
              ? 'Pending Verification'
              : 'Pending Approval',
          description: isCommitteeApplicant
              ? 'Your committee registration request has been submitted. An authorized society administrator will verify your request and assign your role.'
              : 'Your resident registration has been submitted. Once approved by your society committee, you can sign in to the Resident Dashboard.',
          icon: Icons.check_circle_outline_rounded,
          accentColor: AppTheme.successTextColor(context),
          softBg: AppTheme.softSuccessColor(context),
          primaryLabel: 'Back to Sign In',
          onPrimary: (ctx) => _goToLogin(ctx),
        );

      case AuthStatusType.pendingApproval:
        return _StatusVisualConfig(
          appBarTitle: isCommitteeApplicant
              ? 'Pending Verification'
              : 'Pending Approval',
          title: isCommitteeApplicant
              ? 'Pending Verification'
              : 'Pending Committee Approval',
          badgeLabel: isCommitteeApplicant
              ? 'Pending Verification'
              : 'Pending Approval',
          description: isCommitteeApplicant
              ? 'Your committee request is awaiting verification by your authorized society administrator before accessing the Committee Dashboard.'
              : 'Your resident account is awaiting verification by your society committee administrator before accessing the Resident Dashboard.',
          icon: Icons.hourglass_top_rounded,
          accentColor: AppTheme.warningTextColor(context),
          softBg: AppTheme.softWarningColor(context),
          primaryLabel: 'Back to Sign In',
          onPrimary: (ctx) => _goToLogin(ctx),
        );

      case AuthStatusType.registrationApproved:
        return _StatusVisualConfig(
          appBarTitle: 'Registration Approved',
          title: 'Registration Approved',
          badgeLabel: 'Approved',
          description:
              'Your account has been approved by your society administrator. Sign in with your registered email or mobile number to access your dashboard.',
          icon: Icons.verified_rounded,
          accentColor: AppTheme.successTextColor(context),
          softBg: AppTheme.softSuccessColor(context),
          primaryLabel: 'Sign In Now',
          onPrimary: (ctx) => _goToLogin(ctx),
        );

      case AuthStatusType.registrationRejected:
        return _StatusVisualConfig(
          appBarTitle: 'Registration Rejected',
          title: 'Registration Rejected',
          badgeLabel: 'Rejected',
          description:
              'Your registration request was declined by the society committee administrator. Please contact your society office or register with another Society ID.',
          icon: Icons.cancel_outlined,
          accentColor: AppTheme.dangerTextColor(context),
          softBg: AppTheme.softDangerColor(context),
          primaryLabel: 'Back to Sign In',
          onPrimary: (ctx) => _goToLogin(ctx),
          secondaryLabel: 'Register as Resident',
          onSecondary: (ctx) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(builder: (_) => const RegisterScreen()),
          ),
        );

      case AuthStatusType.invalidSocietyId:
        return _StatusVisualConfig(
          appBarTitle: 'Invalid Society ID',
          title: 'Invalid Society ID',
          badgeLabel: 'Society Not Found',
          description:
              'No registered housing society matches the Society ID you entered. Please confirm the code with your society administrator or register a new society.',
          icon: Icons.domain_disabled_rounded,
          accentColor: AppTheme.dangerTextColor(context),
          softBg: AppTheme.softDangerColor(context),
          primaryLabel: 'Try Another Society ID',
          onPrimary: (ctx) => Navigator.of(ctx).pop(),
          secondaryLabel: 'Register a New Society',
          onSecondary: (ctx) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(builder: (_) => const SocietyRegisterScreen()),
          ),
        );

      case AuthStatusType.invalidInvitationCode:
        return _StatusVisualConfig(
          appBarTitle: 'Invalid Invitation Code',
          title: 'Invalid Invitation Code',
          badgeLabel: 'Verification Failed',
          description:
              'The Committee Invitation Code is invalid for this society. Please request a valid invitation code from your authorized society administrator.',
          icon: Icons.vpn_key_off_rounded,
          accentColor: AppTheme.dangerTextColor(context),
          softBg: AppTheme.softDangerColor(context),
          primaryLabel: 'Re-enter Invitation Code',
          onPrimary: (ctx) => Navigator.of(ctx).pop(),
          secondaryLabel: 'Back to Sign In',
          onSecondary: (ctx) => _goToLogin(ctx),
        );

      case AuthStatusType.accountAlreadyExists:
        return _StatusVisualConfig(
          appBarTitle: 'Account Already Exists',
          title: 'Account Already Exists',
          badgeLabel: 'Duplicate Account',
          description:
              'An account with this email address or mobile number is already registered in the system. Sign in or reset your password instead.',
          icon: Icons.person_search_rounded,
          accentColor: AppTheme.warningTextColor(context),
          softBg: AppTheme.softWarningColor(context),
          primaryLabel: 'Go to Sign In',
          onPrimary: (ctx) => _goToLogin(ctx),
          secondaryLabel: 'Forgot Password',
          onSecondary: (ctx) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
          ),
        );
    }
  }

  void _goToLogin(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}

class _StatusVisualConfig {
  final String appBarTitle;
  final String title;
  final String badgeLabel;
  final String description;
  final IconData icon;
  final Color accentColor;
  final Color softBg;
  final String primaryLabel;
  final void Function(BuildContext) onPrimary;
  final String? secondaryLabel;
  final void Function(BuildContext)? onSecondary;

  const _StatusVisualConfig({
    required this.appBarTitle,
    required this.title,
    required this.badgeLabel,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.softBg,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });
}
