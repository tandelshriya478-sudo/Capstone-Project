import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/society_model.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'auth_status_screen.dart';
import 'auth_widgets.dart';
import 'language_selection_screen.dart';
import 'login_screen.dart';

class SocietyRegisterScreen extends StatefulWidget {
  const SocietyRegisterScreen({super.key});

  @override
  State<SocietyRegisterScreen> createState() => _SocietyRegisterScreenState();
}

class _SocietyRegisterScreenState extends State<SocietyRegisterScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  final _societyNameCtrl = TextEditingController();
  final _societyAddressCtrl = TextEditingController();
  final _buildingCountCtrl = TextEditingController();

  final _adminNameCtrl = TextEditingController();
  final _adminEmailCtrl = TextEditingController();
  final _adminPhoneCtrl = TextEditingController();
  final _designationCtrl = TextEditingController(text: 'Building Admin');
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final List<InitialCommitteeMemberDraft> _committeeMembers = [];

  int _currentStep = 0;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  SocietyModel? _createdSociety;

  static const _stepLabels = [
    'Society Details',
    'Administrator Account',
  ];

  @override
  void dispose() {
    _societyNameCtrl.dispose();
    _societyAddressCtrl.dispose();
    _buildingCountCtrl.dispose();
    _adminNameCtrl.dispose();
    _adminEmailCtrl.dispose();
    _adminPhoneCtrl.dispose();
    _designationCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _nextFromStep1() {
    if (!(_step1Key.currentState?.validate() ?? false)) return;
    setState(() => _currentStep = 1);
  }

  Future<void> _submitSocietyRegistration() async {
    if (!(_step2Key.currentState?.validate() ?? false)) return;

    final countText = _buildingCountCtrl.text.trim();
    final int? buildingCount =
        countText.isEmpty ? null : int.tryParse(countText);

    setState(() => _isSubmitting = true);
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    try {
      final result = await StateScope.read(context).registerSocietyAsync(
        societyName: _societyNameCtrl.text,
        address: _societyAddressCtrl.text,
        buildingCount: buildingCount,
        adminName: _adminNameCtrl.text,
        adminEmail: _adminEmailCtrl.text,
        adminPhone: _adminPhoneCtrl.text,
        designation: _designationCtrl.text.trim().isEmpty
            ? 'Building Admin'
            : _designationCtrl.text.trim(),
        password: _passwordCtrl.text,
        committeeMembers: _committeeMembers,
      );

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _createdSociety = result.society;
      });
    } on SocietyAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      if (e.code == SocietyAuthErrorCode.accountAlreadyExists) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AuthStatusScreen(
              type: AuthStatusType.accountAlreadyExists,
              customMessage: e.message,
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

  void _copyText(String label, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;

    if (_createdSociety != null) {
      return _buildSuccessView(context, _createdSociety!);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Register a New Society')),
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
              'Society Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Provide basic information about your housing society.',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondaryColor(context),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _societyNameCtrl,
              validator: (v) => Validators.requiredField(v, 'Society name'),
              decoration: const InputDecoration(
                labelText: 'Society Name *',
                hintText: 'e.g. Green Valley Co-op Housing Society',
                prefixIcon: Icon(Icons.apartment_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _societyAddressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Society Address (Optional)',
                hintText: 'Area, City, Pin Code',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _buildingCountCtrl,
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final n = int.tryParse(v.trim());
                if (n == null || n < 1 || n > 100) {
                  return 'Enter a valid count between 1 and 100';
                }
                return null;
              },
              decoration: const InputDecoration(
                labelText: 'Number of Buildings / Wings (Optional)',
                hintText: 'e.g. 3',
                prefixIcon: Icon(Icons.domain_rounded),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _nextFromStep1,
              child: const Text('Next: Administrator Account'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2(BuildContext context, dynamic s) {
    return Form(
      key: _step2Key,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Initial Administrator',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'This account becomes the authorized Society Administrator for ${_societyNameCtrl.text.trim()}.',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondaryColor(context),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _adminNameCtrl,
              validator: (v) =>
                  Validators.requiredField(v, 'Administrator full name'),
              decoration: const InputDecoration(
                labelText: 'Administrator Full Name *',
                hintText: 'e.g. Priya Deshmukh',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _adminEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => Validators.email(v, s),
              decoration: InputDecoration(
                labelText: '${s.tr('email_address')} *',
                hintText: 'e.g. admin@greenvalley.in',
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _adminPhoneCtrl,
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
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _currentStep = 0),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AuthLoadingButton(
                    isLoading: _isSubmitting,
                    onPressed: _submitSocietyRegistration,
                    icon: Icons.apartment_rounded,
                    label: 'Register Society',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context, SocietyModel society) {
    final shareMessage =
        'Join ${society.name} on Society Management App using Society ID: ${society.id}';
    final committeeShare =
        'Join ${society.name} Committee using Society ID: ${society.id} and Invitation Code: ${society.committeeInviteCode}';

    return Scaffold(
      appBar: AppBar(title: const Text('Society Created')),
      body: AuthResponsiveContainer(
        child: AppCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.softSuccessColor(context),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    size: 40,
                    color: AppTheme.success,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${society.name} Registered!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.headingColor(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Share the Society ID with residents and keep the Committee Invitation Code for authorized committee members.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondaryColor(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              _codeTile(
                context: context,
                title: 'Society ID (For Residents & Committee)',
                code: society.id,
                onCopy: () => _copyText('Society ID', society.id),
                onShare: () => _copyText('Resident invite message', shareMessage),
              ),
              const SizedBox(height: 12),
              _codeTile(
                context: context,
                title: 'Committee Invitation Code (Secure)',
                code: society.committeeInviteCode,
                onCopy: () => _copyText(
                  'Committee Invitation Code',
                  society.committeeInviteCode,
                ),
                onShare: () =>
                    _copyText('Committee invite message', committeeShare),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const LanguageSelectionScreen(),
                    ),
                    (route) => false,
                  );
                },
                child: const Text('Continue to Committee Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _codeTile({
    required BuildContext context,
    required String title,
    required String code,
    required VoidCallback onCopy,
    required VoidCallback onShare,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.softSkyColor(context).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.skySecondary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  code,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.headingColor(context),
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy',
                onPressed: onCopy,
                icon: Icon(Icons.copy_rounded,
                    color: AppTheme.accentColor(context)),
              ),
              IconButton(
                tooltip: 'Copy Invite Text',
                onPressed: onShare,
                icon: Icon(Icons.share_rounded,
                    color: AppTheme.accentColor(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
