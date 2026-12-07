import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/society_model.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'auth_status_screen.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

class CommitteeRegisterScreen extends StatefulWidget {
  const CommitteeRegisterScreen({super.key});

  @override
  State<CommitteeRegisterScreen> createState() =>
      _CommitteeRegisterScreenState();
}

class _CommitteeRegisterScreenState extends State<CommitteeRegisterScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  final _societyIdCtrl = TextEditingController();
  final _inviteCodeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _flatCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  int _currentStep = 0;
  SocietyModel? _verifiedSociety;
  CommitteePosition _selectedPosition = CommitteePosition.member;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  static const _stepLabels = [
    'Society Verification',
    'Personal Details',
    'Committee Position',
    'Review & Submit',
  ];

  @override
  void dispose() {
    _societyIdCtrl.dispose();
    _inviteCodeCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _flatCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifySocietyAndCode() async {
    if (!(_step1Key.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      final society =
          await StateScope.read(context).verifySocietyAndInviteCodeAsync(
        societyId: _societyIdCtrl.text,
        inviteCode: _inviteCodeCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _verifiedSociety = society;
        _isLoading = false;
        _currentStep = 1;
      });
    } on SocietyAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final statusType = e.code == SocietyAuthErrorCode.invalidSocietyId
          ? AuthStatusType.invalidSocietyId
          : AuthStatusType.invalidInvitationCode;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AuthStatusScreen(
            type: statusType,
            customMessage: e.message,
          ),
        ),
      );
    }
  }

  void _nextFromStep2() {
    if (!(_step2Key.currentState?.validate() ?? false)) return;
    setState(() => _currentStep = 2);
  }

  Future<void> _submitCommitteeRequest() async {
    final society = _verifiedSociety;
    if (society == null) return;

    setState(() => _isLoading = true);
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    try {
      final result =
          await StateScope.read(context).registerCommitteeApplicantAsync(
        societyId: society.id,
        inviteCode: _inviteCodeCtrl.text,
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        flatNumber: _flatCtrl.text,
        requestedPosition: _selectedPosition,
        password: _passwordCtrl.text,
      );

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => AuthStatusScreen(
            type: AuthStatusType.registrationSubmitted,
            user: result.user,
            society: result.society,
            isCommitteeApplicant: true,
          ),
        ),
        (route) => false,
      );
    } on SocietyAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (e.code == SocietyAuthErrorCode.accountAlreadyExists) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AuthStatusScreen(
              type: AuthStatusType.accountAlreadyExists,
              customMessage: e.message,
            ),
          ),
        );
      } else if (e.code == SocietyAuthErrorCode.invalidInviteCode) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const AuthStatusScreen(
              type: AuthStatusType.invalidInvitationCode,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;

    return Scaffold(
      appBar: AppBar(title: const Text('Join as Committee Member')),
      body: AuthResponsiveContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthStepProgress(
              stepLabels: _stepLabels,
              currentStep: _currentStep,
            ),
            const SizedBox(height: 16),
            if (_currentStep == 0) _buildStep1(context),
            if (_currentStep == 1) _buildStep2(context, s),
            if (_currentStep == 2) _buildStep3(context),
            if (_currentStep == 3) _buildStep4(context),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${s.tr('already_registered')} ',
                  style: TextStyle(color: AppTheme.textSecondaryColor(context)),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  child: Text(
                    s.tr('sign_in'),
                    style: const TextStyle(
                      color: AppTheme.skySecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1(BuildContext context) {
    return Form(
      key: _step1Key,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Society & Invitation Verification',
              style: AppTheme.headingStyle(
                context,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Committee registration requires both a valid Society ID and the Committee Invitation Code from your society administrator.',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondaryColor(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _societyIdCtrl,
              textCapitalization: TextCapitalization.characters,
              style: AppTheme.monoStyle(context, fontSize: 16),
              validator: (v) => Validators.requiredField(v, 'Society ID'),
              decoration: const InputDecoration(
                labelText: 'Society ID *',
                hintText: 'e.g. AHCHS001 or GVCHS001',
                prefixIcon: Icon(Icons.apartment_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _inviteCodeCtrl,
              textCapitalization: TextCapitalization.characters,
              style: AppTheme.monoStyle(context, fontSize: 16),
              validator: (v) =>
                  Validators.requiredField(v, 'Committee Invitation Code'),
              decoration: const InputDecoration(
                labelText: 'Committee Invitation Code *',
                hintText: 'e.g. AZH-CMT-2026',
                prefixIcon: Icon(Icons.vpn_key_outlined),
              ),
            ),
            const SizedBox(height: 18),
            AuthLoadingButton(
              isLoading: _isLoading,
              onPressed: _verifySocietyAndCode,
              icon: Icons.verified_user_outlined,
              label: 'Verify Invitation & Continue',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2(BuildContext context, dynamic s) {
    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _verifiedBanner(context),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  validator: (v) =>
                      Validators.requiredField(v, s.tr('full_name'), s),
                  decoration: InputDecoration(
                    labelText: '${s.tr('full_name')} *',
                    hintText: 'e.g. Rajesh Kulkarni',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => Validators.email(v, s),
                  decoration: InputDecoration(
                    labelText: '${s.tr('email_address')} *',
                    hintText: 'e.g. rajesh@society.in',
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) => Validators.phone(v, s),
                  decoration: InputDecoration(
                    labelText: '${s.tr('mobile_number')} *',
                    hintText: '+91 98200 12345',
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _flatCtrl,
                  validator: (v) => Validators.requiredField(v, 'Flat Number'),
                  decoration: const InputDecoration(
                    labelText: 'Flat Number *',
                    hintText: 'e.g. B-901',
                    prefixIcon: Icon(Icons.door_front_door_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  validator: (v) => Validators.password(v, s),
                  decoration: InputDecoration(
                    labelText: '${s.tr('password')} *',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: _obscureConfirm,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return s.tr('confirm_password_required');
                    }
                    if (v != _passwordCtrl.text) {
                      return s.tr('passwords_mismatch');
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: '${s.tr('confirm_password')} *',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => _obscureConfirm = !_obscureConfirm);
                      },
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => setState(() => _currentStep = 0),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _nextFromStep2,
                        child: const Text('Next: Committee Position'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _verifiedBanner(context),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Select Committee Position',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.headingColor(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Selecting a position submits a request only. An authorized society administrator must approve and assign your final role.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondaryColor(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              ...CommitteePosition.values.map((pos) {
                final selected = _selectedPosition == pos;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: InkWell(
                    onTap: () => setState(() => _selectedPosition = pos),
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    child: AnimatedContainer(
                      duration: AppTheme.durationState,
                      curve: AppTheme.curveState,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.softSkyColor(context)
                            : AppTheme.elevatedColor(context),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusControl),
                        border: Border.all(
                          color: selected
                              ? AppTheme.accentBlue
                              : AppTheme.borderColor(context),
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _iconForPosition(pos),
                            color: selected
                                ? AppTheme.skySecondary
                                : AppTheme.textSecondaryColor(context),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pos.label,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.headingColor(context),
                                  ),
                                ),
                                Text(
                                  _descForPosition(pos),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondaryColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: selected
                                ? AppTheme.skySecondary
                                : AppTheme.textMutedColor(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => setState(() => _currentStep = 1),
                    child: const Text('Back'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => setState(() => _currentStep = 3),
                      child: const Text('Review & Submit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep4(BuildContext context) {
    final society = _verifiedSociety;
    if (society == null) return const SizedBox.shrink();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Review Committee Registration',
            style: AppTheme.headingStyle(
              context,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your account will remain in Pending Verification until approved by your society administrator.',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.elevatedColor(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Column(
              children: [
                _reviewRow(context, 'Society', '${society.name} (${society.id})'),
                _reviewRow(context, 'Full Name', _nameCtrl.text.trim()),
                _reviewRow(context, 'Email', _emailCtrl.text.trim()),
                _reviewRow(context, 'Mobile', _phoneCtrl.text.trim()),
                _reviewRow(
                    context, 'Flat Number', _flatCtrl.text.trim().toUpperCase()),
                _reviewRow(
                    context, 'Requested Role', _selectedPosition.label),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              OutlinedButton(
                onPressed:
                    _isLoading ? null : () => setState(() => _currentStep = 2),
                child: const Text('Back'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AuthLoadingButton(
                  isLoading: _isLoading,
                  onPressed: _submitCommitteeRequest,
                  icon: Icons.verified_user_rounded,
                  label: 'Submit Registration',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _verifiedBanner(BuildContext context) {
    final society = _verifiedSociety;
    if (society == null) return const SizedBox.shrink();

    return AppCard(
      color: AppTheme.softSuccessColor(context).withValues(alpha: 0.7),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, color: AppTheme.successTextColor(context)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  society.name,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                Text(
                  'Verified • Society ID: ${society.id}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.successTextColor(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 106,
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
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.headingColor(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForPosition(CommitteePosition pos) {
    switch (pos) {
      case CommitteePosition.chairman:
        return Icons.gavel_rounded;
      case CommitteePosition.viceChairman:
        return Icons.supervisor_account_rounded;
      case CommitteePosition.secretary:
        return Icons.assignment_ind_rounded;
      case CommitteePosition.treasurer:
        return Icons.account_balance_wallet_rounded;
      case CommitteePosition.member:
        return Icons.admin_panel_settings_rounded;
    }
  }

  String _descForPosition(CommitteePosition pos) {
    switch (pos) {
      case CommitteePosition.chairman:
        return 'Society chairperson & governance oversight';
      case CommitteePosition.viceChairman:
        return 'Deputy chairperson & governance coordination';
      case CommitteePosition.secretary:
        return 'Operations, notices, MOM/AGM & member verification';
      case CommitteePosition.treasurer:
        return 'Accounts, maintenance dues & expense management';
      case CommitteePosition.member:
        return 'General managing committee operations';
    }
  }
}
