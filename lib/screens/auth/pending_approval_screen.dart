import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/society_model.dart';
import '../../models/user_model.dart';
import '../../widgets/common_widgets.dart';
import 'login_screen.dart';

class PendingApprovalScreen extends StatelessWidget {
  final UserModel user;
  final SocietyModel society;
  final bool justRegistered;

  const PendingApprovalScreen({
    super.key,
    required this.user,
    required this.society,
    this.justRegistered = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verification Pending')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: AppTheme.warningSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.hourglass_top_rounded,
                        size: 40,
                        color: AppTheme.warning,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    justRegistered
                        ? 'Registration Submitted'
                        : (user.role == UserRole.committee
                            ? 'Pending Building Admin Approval'
                            : 'Pending Committee Approval'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    user.role == UserRole.committee
                        ? 'Your committee membership request is awaiting approval by your Building Admin. You will be able to access the Committee Dashboard once approved.'
                        : 'Your resident account is awaiting verification by your society committee administrator. You will be able to access the resident dashboard once approved.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.scaffoldBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _detailRow(
                          user.role == UserRole.committee
                              ? 'Committee Applicant'
                              : 'Resident',
                          user.name,
                        ),
                        if (user.designation != null &&
                            user.designation!.isNotEmpty)
                          _detailRow('Designation', user.designation!),
                        if (user.residentCode != null &&
                            user.residentCode!.isNotEmpty)
                          _detailRow('Resident Code', user.residentCode!),
                        _detailRow('Society', society.name),
                        _detailRow('Society ID', society.id),
                        _detailRow(
                          'Flat / Wing',
                          user.wing != 'N/A' && user.wing.isNotEmpty
                              ? '${user.flatNumber} (${user.wing})'
                              : user.flatNumber,
                        ),
                        _detailRow('Status', user.approvalStatus.label),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                    child: const Text('Back to Sign In'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.navyPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
