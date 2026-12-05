import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

class AuthResponsiveContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AuthResponsiveContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: child,
          ),
        ),
      ),
    );
  }
}

class AuthBrandingHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final bool compact;

  const AuthBrandingHeader({
    super.key,
    this.title,
    this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: compact ? 64 : 78,
          height: compact ? 64 : 78,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.navyDark, AppTheme.navyPrimary, AppTheme.navyLight],
            ),
            borderRadius: BorderRadius.circular(compact ? 18 : 22),
            boxShadow: AppTheme.isDark(context)
                ? const []
                : const [
                    BoxShadow(
                      color: Color(0x220F2547),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
          ),
          child: Icon(
            Icons.apartment_rounded,
            color: AppTheme.skyLight,
            size: compact ? 34 : 42,
          ),
        ),
        SizedBox(height: compact ? 12 : 16),
        Text(
          title ?? 'Society Management App',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.headingColor(context),
            fontSize: compact ? 22 : 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle ?? AppConstants.authTagline,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.accentColor(context),
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class AuthStepProgress extends StatelessWidget {
  final List<String> stepLabels;
  final int currentStep; // 0-indexed

  const AuthStepProgress({
    super.key,
    required this.stepLabels,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final activeColor = AppTheme.skySecondary;
    final doneColor = AppTheme.success;
    final inactiveColor = AppTheme.borderColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: List.generate(stepLabels.length * 2 - 1, (idx) {
            if (idx.isOdd) {
              final leftStep = idx ~/ 2;
              final completed = leftStep < currentStep;
              return Expanded(
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: completed ? doneColor : inactiveColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }
            final stepIdx = idx ~/ 2;
            final isDone = stepIdx < currentStep;
            final isCurrent = stepIdx == currentStep;

            return Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: isDone
                    ? doneColor
                    : (isCurrent
                        ? activeColor
                        : (isDark ? AppTheme.darkElevated : Colors.white)),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDone
                      ? doneColor
                      : (isCurrent ? activeColor : inactiveColor),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: isDone
                  ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                  : Text(
                      '${stepIdx + 1}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isCurrent
                            ? Colors.white
                            : AppTheme.textSecondaryColor(context),
                      ),
                    ),
            );
          }),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Step ${currentStep + 1} of ${stepLabels.length}: ${stepLabels[currentStep]}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.headingColor(context),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class AuthLoadingButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;

  const AuthLoadingButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
    required this.label,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return ElevatedButton(
        onPressed: null,
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Colors.white,
          ),
        ),
      );
    }

    if (icon != null) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      );
    }

    return ElevatedButton(
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
