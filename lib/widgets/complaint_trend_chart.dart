import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../services/state_scope.dart';

class MonthlyComplaintTrendChart extends StatelessWidget {
  final List<Map<String, dynamic>> monthlyData;

  const MonthlyComplaintTrendChart({super.key, required this.monthlyData});

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;
    final isDark = AppTheme.isDark(context);
    final raisedColor = isDark ? AppTheme.darkPrimary : AppTheme.primaryNavy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _legendDot(context, raisedColor, s.tr('raised')),
            const SizedBox(width: 16),
            _legendDot(context, AppTheme.accentBlue, s.tr('resolved')),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 190,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendChartPainter(monthlyData, isDark: isDark),
          ),
        ),
      ],
    );
  }

  Widget _legendDot(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration:
              BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondaryColor(context),
          ),
        ),
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  final bool isDark;
  _TrendChartPainter(this.data, {required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    const leftPad = 28.0;
    const bottomPad = 24.0;
    const topPad = 12.0;
    final chartW = size.width - leftPad - 8;
    final chartH = size.height - bottomPad - topPad;

    int maxVal = 10;
    for (final row in data) {
      maxVal = math.max(maxVal, (row['raised'] as int));
      maxVal = math.max(maxVal, (row['resolved'] as int));
    }
    final step = ((maxVal / 4).ceil() * 4).clamp(8, 100);

    final gridPaint = Paint()
      ..color = isDark
          ? AppTheme.darkBorder.withValues(alpha: 0.72)
          : AppTheme.borderLight.withValues(alpha: 0.72)
      ..strokeWidth = 1;

    final labelStyle = TextStyle(
      color: isDark ? AppTheme.darkTextMuted : AppTheme.textMuted,
      fontSize: 10.5,
    );

    for (int i = 0; i <= 4; i++) {
      final y = topPad + chartH - (chartH * i / 4);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - 4, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(text: '${(step * i / 4).round()}', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final groupWidth = chartW / data.length;
    final barWidth = (groupWidth * 0.28).clamp(8.0, 18.0);
    final raisedPaint = Paint()
      ..color = isDark ? AppTheme.darkPrimary : AppTheme.primaryNavy;
    final resolvedPaint = Paint()..color = AppTheme.accentBlue;

    for (int i = 0; i < data.length; i++) {
      final row = data[i];
      final raised = (row['raised'] as int).toDouble();
      final resolved = (row['resolved'] as int).toDouble();
      final month = row['month'] as String;

      final centerX = leftPad + groupWidth * (i + 0.5);
      final raisedH = (raised / step) * chartH;
      final resolvedH = (resolved / step) * chartH;

      final rRect1 = RRect.fromRectAndCorners(
        Rect.fromLTWH(
            centerX - barWidth - 2, topPad + chartH - raisedH, barWidth, raisedH),
        topLeft: const Radius.circular(4),
        topRight: const Radius.circular(4),
      );
      final rRect2 = RRect.fromRectAndCorners(
        Rect.fromLTWH(
            centerX + 2, topPad + chartH - resolvedH, barWidth, resolvedH),
        topLeft: const Radius.circular(4),
        topRight: const Radius.circular(4),
      );

      canvas.drawRRect(rRect1, raisedPaint);
      canvas.drawRRect(rRect2, resolvedPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: month,
          style: TextStyle(
            color: isDark ? AppTheme.darkTextSecondary : AppTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
          canvas, Offset(centerX - tp.width / 2, size.height - bottomPad + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.isDark != isDark;
}

class PriorityDistributionChart extends StatelessWidget {
  final Map<ComplaintPriority, int> counts;

  const PriorityDistributionChart({super.key, required this.counts});

  @override
  Widget build(BuildContext context) {
    final s = StateScope.of(context).strings;
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) {
      return Text(s.tr('no_complaints_yet'));
    }

    return Row(
      children: [
        SizedBox(
          width: 110,
          height: 110,
          child: CustomPaint(
            painter: _DonutPainter(counts, total),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    style: AppTheme.headingStyle(
                      context,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    s.tr('total_label'),
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textMutedColor(context)),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: ComplaintPriority.values.map((p) {
              final count = counts[p] ?? 0;
              final pct = ((count / total) * 100).round();
              final color = AppFormatters.priorityColor(p);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${s.priorityLabel(p)} ${s.tr('priority_suffix')}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimaryColor(context),
                        ),
                      ),
                    ),
                    Text(
                      '$count ($pct%)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final Map<ComplaintPriority, int> counts;
  final int total;
  _DonutPainter(this.counts, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const strokeWidth = 14.0;

    double startAngle = -math.pi / 2;
    for (final p in ComplaintPriority.values) {
      final count = counts[p] ?? 0;
      if (count == 0) continue;
      final sweep = (count / total) * 2 * math.pi;
      final paint = Paint()
        ..color = AppFormatters.priorityColor(p)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep - 0.04,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.counts != counts || oldDelegate.total != total;
}
