import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

class AuthResponsiveContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const AuthResponsiveContainer({
    super.key,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalMargin =
        width >= 600 ? AppTheme.pageMargin : AppTheme.spaceMd;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: padding ??
              EdgeInsets.symmetric(
                horizontal: horizontalMargin,
                vertical: AppTheme.spaceLg,
              ),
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
          width: compact ? 64 : 76,
          height: compact ? 64 : 76,
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(
              compact ? AppTheme.radiusCard : AppTheme.radiusLarge,
            ),
            boxShadow: AppTheme.ambientShadow(context),
          ),
          child: Icon(
            Icons.apartment_rounded,
            color: AppTheme.pureWhite,
            size: compact ? 32 : 40,
          ),
        ),
        SizedBox(height: compact ? 12 : 16),
        Text(
          title ?? 'Society Management App',
          textAlign: TextAlign.center,
          style: AppTheme.headingStyle(
            context,
            fontSize: compact ? 22 : 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle ?? AppConstants.authTagline,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.accentColor(context),
            fontSize: 14,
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
    final activeColor = AppTheme.accentBlue;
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
                child: AnimatedContainer(
                  duration: AppTheme.durationState,
                  curve: AppTheme.curveState,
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

            return AnimatedContainer(
              duration: AppTheme.durationState,
              curve: AppTheme.curveState,
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: isDone
                    ? doneColor
                    : (isCurrent
                        ? activeColor
                        : (isDark ? AppTheme.darkElevated : AppTheme.pureWhite)),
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
                  ? const Icon(Icons.check_rounded,
                      size: 16, color: AppTheme.pureWhite)
                  : Text(
                      '${stepIdx + 1}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isCurrent
                            ? AppTheme.pureWhite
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
                  fontWeight: FontWeight.w600,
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
            color: AppTheme.pureWhite,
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
