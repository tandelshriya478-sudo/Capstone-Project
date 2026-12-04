import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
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

  static String relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return shortDate(dt);
  }

  static Color priorityColor(ComplaintPriority priority) {
    switch (priority) {
      case ComplaintPriority.high:
        return AppTheme.danger;
      case ComplaintPriority.medium:
        return AppTheme.warning;
      case ComplaintPriority.low:
        return AppTheme.success;
    }
  }

  static Color priorityBg(ComplaintPriority priority) {
    switch (priority) {
      case ComplaintPriority.high:
        return AppTheme.dangerSoft;
      case ComplaintPriority.medium:
        return AppTheme.warningSoft;
      case ComplaintPriority.low:
        return AppTheme.successSoft;
    }
  }

  static Color statusColor(ComplaintStatus status) {
    switch (status) {
      case ComplaintStatus.pending:
        return AppTheme.warning;
      case ComplaintStatus.inProgress:
        return AppTheme.skySecondary;
      case ComplaintStatus.resolved:
        return AppTheme.success;
    }
  }

  static Color statusBg(ComplaintStatus status) {
    switch (status) {
      case ComplaintStatus.pending:
        return AppTheme.warningSoft;
      case ComplaintStatus.inProgress:
        return AppTheme.skySoft;
      case ComplaintStatus.resolved:
        return AppTheme.successSoft;
    }
  }
}

class Validators {
  Validators._();

  static String? requiredField(String? value, [String fieldName = 'This field']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required';
    }
    final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      return 'Enter a valid 10-digit phone number';
    }
    return null;
  }

  static String? positiveNumber(String? value, [String label = 'Amount']) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid positive $label';
    }
    return null;
  }
}
