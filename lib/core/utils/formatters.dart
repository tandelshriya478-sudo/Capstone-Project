import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import '../localization/app_strings.dart';
import '../theme/app_theme.dart';

class AppFormatters {
  AppFormatters._();

  static String currency(double amount) {
    final intVal = amount.round();
    final str = intVal.abs().toString();
    if (str.length <= 3) {
      return '${intVal < 0 ? '-' : ''}Rs. $str';
    }
    // Indian numbering format (e.g. 5,92,000)
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{2})+$)'),
      (m) => '${m[1]},',
    );
    return '${intVal < 0 ? '-' : ''}Rs. $formattedRest,$lastThree';
  }

  static String shortDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  static String relativeTime(DateTime dt, [AppStrings? s]) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return s?.tr('just_now') ?? 'Just now';
    if (diff.inMinutes < 60) {
      final suffix = s != null ? s.dummy('time_m', 'm ago') : 'm ago';
      return '${diff.inMinutes} $suffix';
    }
    if (diff.inHours < 24) {
      final suffix = s != null ? s.dummy('time_h', 'h ago') : 'h ago';
      return '${diff.inHours} $suffix';
    }
    if (diff.inDays < 7) {
      final suffix = s != null ? s.dummy('time_d', 'd ago') : 'd ago';
      return '${diff.inDays} $suffix';
    }
    return shortDate(dt);
  }

  static Color priorityColor(ComplaintPriority priority, [BuildContext? context]) {
    final dark = context != null && AppTheme.isDark(context);
    switch (priority) {
      case ComplaintPriority.high:
        return dark ? AppTheme.darkDangerText : AppTheme.danger;
      case ComplaintPriority.medium:
        return dark ? AppTheme.darkWarningText : AppTheme.warning;
      case ComplaintPriority.low:
        return dark ? AppTheme.darkSuccessText : AppTheme.success;
    }
  }

  static Color priorityBg(ComplaintPriority priority, [BuildContext? context]) {
    final dark = context != null && AppTheme.isDark(context);
    switch (priority) {
      case ComplaintPriority.high:
        return dark ? AppTheme.darkDangerSoft : AppTheme.dangerSoft;
      case ComplaintPriority.medium:
        return dark ? AppTheme.darkWarningSoft : AppTheme.warningSoft;
      case ComplaintPriority.low:
        return dark ? AppTheme.darkSuccessSoft : AppTheme.successSoft;
    }
  }

  static Color statusColor(ComplaintStatus status, [BuildContext? context]) {
    final dark = context != null && AppTheme.isDark(context);
    switch (status) {
      case ComplaintStatus.pending:
        return dark ? AppTheme.darkWarningText : AppTheme.warning;
      case ComplaintStatus.inProgress:
        return dark ? AppTheme.darkPrimary : AppTheme.accentBlue;
      case ComplaintStatus.resolved:
        return dark ? AppTheme.darkSuccessText : AppTheme.success;
    }
  }

  static Color statusBg(ComplaintStatus status, [BuildContext? context]) {
    final dark = context != null && AppTheme.isDark(context);
    switch (status) {
      case ComplaintStatus.pending:
        return dark ? AppTheme.darkWarningSoft : AppTheme.warningSoft;
      case ComplaintStatus.inProgress:
        return dark ? AppTheme.darkSkySoft : AppTheme.skySoft;
      case ComplaintStatus.resolved:
        return dark ? AppTheme.darkSuccessSoft : AppTheme.successSoft;
    }
  }
}

class Validators {
  Validators._();

  static String? requiredField(String? value,
      [String fieldName = 'This field', AppStrings? strings]) {
    if (value == null || value.trim().isEmpty) {
      final suffix = strings?.tr('required_suffix') ?? 'is required';
      return '$fieldName $suffix';
    }
    return null;
  }

  static String? email(String? value, [AppStrings? strings]) {
    if (value == null || value.trim().isEmpty) {
      return strings?.tr('email_required') ?? 'Email address is required';
    }
    final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!regex.hasMatch(value.trim())) {
      return strings?.tr('invalid_email') ?? 'Enter a valid email address';
    }
    return null;
  }

  static String? emailOrPhone(String? value, [AppStrings? strings]) {
    if (value == null || value.trim().isEmpty) {
      return 'Email or mobile number is required';
    }
    final trimmed = value.trim();
    if (trimmed.contains('@')) {
      final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
      if (!regex.hasMatch(trimmed)) {
        return strings?.tr('invalid_email') ?? 'Enter a valid email address';
      }
      return null;
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      return 'Enter a valid email or 10-digit mobile number';
    }
    return null;
  }

  static String? password(String? value, [AppStrings? strings]) {
    if (value == null || value.isEmpty) {
      return strings?.tr('password_required') ?? 'Password is required';
    }
    if (value.length < 6) {
      return strings?.tr('min_password') ??
          'Password must be at least 6 characters';
    }
    return null;
  }

  static String? phone(String? value, [AppStrings? strings]) {
    if (value == null || value.trim().isEmpty) {
      return strings?.tr('phone_required') ?? 'Phone number is required';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      return strings?.tr('invalid_phone') ??
          'Enter a valid 10-digit phone number';
    }
    return null;
  }

  static String? positiveNumber(String? value,
      [String label = 'Amount', AppStrings? strings]) {
    if (value == null || value.trim().isEmpty) {
      final suffix = strings?.tr('required_suffix') ?? 'is required';
      return '$label $suffix';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      final prefix = strings?.tr('invalid_positive') ?? 'Enter a valid positive';
      return '$prefix $label';
    }
    return null;
  }
}
