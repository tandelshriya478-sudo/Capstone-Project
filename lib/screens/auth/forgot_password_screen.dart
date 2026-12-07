import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _linkSent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _sendResetLink() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _linkSent = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('reset_password'))),
      body: AuthResponsiveContainer(
        child: AppCard(
          padding: const EdgeInsets.all(AppTheme.spaceLg),
          child: _linkSent
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.softSuccessColor(context),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mark_email_read_rounded,
                        size: 40,
                        color: AppTheme.successTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.tr('reset_sent_title'),
                      style: AppTheme.headingStyle(
                        context,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${s.tr('reset_sent_msg')} ${_emailCtrl.text.trim()}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(s.tr('back_to_signin')),
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.tr('forgot_title'),
                        style: AppTheme.headingStyle(
                          context,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.tr('forgot_subtitle'),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: AppTheme.textSecondaryColor(context),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => Validators.email(v, s),
                        decoration: InputDecoration(
                          labelText: s.tr('registered_email'),
                          hintText: 'e.g. aarav.sharma@azureheights.in',
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _sendResetLink,
                        child: Text(s.tr('send_reset_link')),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
