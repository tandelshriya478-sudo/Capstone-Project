import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/society_backend.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../committee/committee_shell.dart';
import 'login_screen.dart';

class SocietyRegisterScreen extends StatefulWidget {
  const SocietyRegisterScreen({super.key});

  @override
  State<SocietyRegisterScreen> createState() => _SocietyRegisterScreenState();
}

class _SocietyRegisterScreenState extends State<SocietyRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Society basic info
  final _societyNameCtrl = TextEditingController();
  final _societyAddressCtrl = TextEditingController();
  final _buildingCountCtrl = TextEditingController();

  // Initial committee administrator info
  final _adminNameCtrl = TextEditingController();
  final _adminEmailCtrl = TextEditingController();
  final _adminPhoneCtrl = TextEditingController();
  final _designationCtrl = TextEditingController(text: 'Building Admin');
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final List<InitialCommitteeMemberDraft> _committeeMembers = [];

  bool _obscurePassword = true;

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

  Future<void> _submitSocietyRegistration() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final countText = _buildingCountCtrl.text.trim();
    final int? buildingCount =
        countText.isEmpty ? null : int.tryParse(countText);

    try {
      final result = await StateScope.read(context).registerSocietyAsync(
        societyName: _societyNameCtrl.text,
        address: _societyAddressCtrl.text,
        buildingCount: buildingCount,
        adminName: _adminNameCtrl.text,
        adminEmail: _adminEmailCtrl.text,
        adminPhone: _adminPhoneCtrl.text,
        designation: _designationCtrl.text,
        password: _passwordCtrl.text,
        committeeMembers: _committeeMembers,
      );

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Society Registered'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${result.society.name} has been registered successfully.',
                style: const TextStyle(fontSize: 13.5),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.skySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.skySecondary.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Generated Society ID',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            result.society.id,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navyPrimary,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy Society ID',
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: result.society.id),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Society ID copied to clipboard'),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: AppTheme.navyPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (result.committeeMembers.isNotEmpty) ...[
                Text(
                  '${result.committeeMembers.length} committee member(s) added with Pending Approval status. You can approve them in Residents & Committee Access.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const Text(
                'Share this Society ID with residents so they can register under your society.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const CommitteeShell()),
                  (route) => false,
                );
              },
              child: const Text('Go to Committee Dashboard'),
            ),
          ],
        ),
      );
    } on SocietyAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register Society')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create Your Society Workspace',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navyPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Register your society and create the initial Committee Administrator account.',
                  style: TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 18),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Society Information',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navyPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _societyNameCtrl,
                        validator: (v) =>
                            Validators.requiredField(v, 'Society name'),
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
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Initial Committee Administrator',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navyPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _adminNameCtrl,
                        validator: (v) =>
                            Validators.requiredField(v, 'Administrator name'),
                        decoration: const InputDecoration(
                          labelText: 'Full Name *',
                          hintText: 'e.g. Priya Deshmukh',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _adminEmailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.email,
                        decoration: const InputDecoration(
                          labelText: 'Email Address *',
                          hintText: 'e.g. admin@greenvalley.in',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _adminPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        validator: Validators.phone,
                        decoration: const InputDecoration(
                          labelText: 'Mobile Number *',
                          hintText: '+91 98200 12345',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _designationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Designation (Optional)',
                          hintText: 'e.g. Secretary / Chairman',
                          prefixIcon: Icon(Icons.verified_user_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        validator: Validators.password,
                        decoration: InputDecoration(
                          labelText: 'Password *',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(
                                  () => _obscurePassword = !_obscurePassword);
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
                        obscureText: _obscurePassword,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Please confirm your password';
                          }
                          if (v != _passwordCtrl.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                        decoration: const InputDecoration(
                          labelText: 'Confirm Password *',
                          prefixIcon: Icon(Icons.lock_reset_rounded),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add Committee Members (Optional)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.navyPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Added members start with Pending Approval status until you approve them.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _showAddCommitteeMemberDialog,
                            icon: const Icon(Icons.person_add_alt_1_rounded,
                                size: 18),
                            label: const Text('Add Member'),
                          ),
                        ],
                      ),
                      if (_committeeMembers.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ..._committeeMembers.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final member = entry.value;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.scaffoldBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.borderLight),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${member.name} • ${member.designation}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                          color: AppTheme.navyPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${member.email} • ${member.phone} (Pending Approval)',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove',
                                  onPressed: () => setState(
                                    () => _committeeMembers.removeAt(idx),
                                  ),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18, color: AppTheme.danger),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _submitSocietyRegistration,
                        child: const Text('Register Society & Create Admin'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Already registered? ',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                      child: const Text(
                        'Sign In',
                        style: TextStyle(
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
        ),
      ),
    );
  }

  Future<void> _showAddCommitteeMemberDialog() async {
    final dlgKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final flatCtrl = TextEditingController();
    final pwdCtrl = TextEditingController();
    String selectedDesignation = AppConstants.committeeDesignations.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Committee Member'),
          content: SingleChildScrollView(
            child: Form(
              key: dlgKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, 'Member name'),
                    decoration: const InputDecoration(labelText: 'Full Name *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDesignation,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Designation *'),
                    items: AppConstants.committeeDesignations
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setDlg(() => selectedDesignation = v);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                    decoration:
                        const InputDecoration(labelText: 'Email Address *'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                    decoration:
                        const InputDecoration(labelText: 'Mobile Number *'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: flatCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Flat Number (Optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pwdCtrl,
                    obscureText: true,
                    validator: Validators.password,
                    decoration: const InputDecoration(labelText: 'Password *'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!(dlgKey.currentState?.validate() ?? false)) return;
                setState(() {
                  _committeeMembers.add(
                    InitialCommitteeMemberDraft(
                      name: nameCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                      designation: selectedDesignation,
                      flatNumber: flatCtrl.text.trim().isEmpty
                          ? null
                          : flatCtrl.text.trim(),
                      password: pwdCtrl.text,
                    ),
                  );
                });
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
