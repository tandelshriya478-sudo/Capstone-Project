import 'package:material_ui/material_ui.dart';
import '../../models/society_model.dart';
import '../../models/user_model.dart';
import 'auth_status_screen.dart';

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
    return AuthStatusScreen(
      type: justRegistered
          ? AuthStatusType.registrationSubmitted
          : AuthStatusType.pendingApproval,
      user: user,
      society: society,
      isCommitteeApplicant: user.isCommitteeApplicant,
    );
  }
}
