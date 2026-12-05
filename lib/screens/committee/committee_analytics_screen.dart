import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/dummy_data.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/complaint_trend_chart.dart';

class CommitteeAnalyticsScreen extends StatelessWidget {
  const CommitteeAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final byCategory = state.complaintCountByCategory;
    final byPriority = state.complaintCountByPriority;
    final total = state.complaints.length;
    final resolutionRate =
        total == 0 ? 0 : ((state.resolvedComplaintsCount / total) * 100).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: s.tr('total_tickets'),
                value: '$total',
                subtitle: s.tr('active_historical'),
                icon: Icons.assessment_rounded,
                accentColor: AppTheme.accentColor(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: s.tr('resolution_rate'),
                value: '$resolutionRate%',
                subtitle: '${state.resolvedComplaintsCount} ${s.tr('resolved_suffix')}',
                icon: Icons.trending_up_rounded,
                accentColor: AppTheme.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.tr('monthly_trend_title'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.headingColor(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.tr('monthly_trend_sub'),
                style: TextStyle(
                    fontSize: 12.5, color: AppTheme.textSecondaryColor(context)),
              ),
              const SizedBox(height: 16),
              const MonthlyComplaintTrendChart(
                monthlyData: DummyData.monthlyComplaintTrends,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.tr('priority_breakdown'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.headingColor(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.tr('priority_breakdown_sub'),
                style: TextStyle(
                    fontSize: 12.5, color: AppTheme.textSecondaryColor(context)),
              ),
              const SizedBox(height: 16),
              PriorityDistributionChart(counts: byPriority),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.tr('complaints_by_category'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.headingColor(context),
                ),
              ),
              const SizedBox(height: 12),
              ...ComplaintCategory.values.map((cat) {
                final count = byCategory[cat] ?? 0;
                final ratio = total == 0 ? 0.0 : (count / total);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.categoryLabel(cat),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimaryColor(context),
                            ),
                          ),
                          Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.headingColor(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          backgroundColor: AppTheme.elevatedColor(context),
                          color: AppTheme.skySecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          color: AppTheme.softSkyColor(context).withValues(alpha: 0.55),
          borderColor: AppTheme.skyLight.withValues(alpha: 0.6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.auto_awesome_rounded,
                  color: AppTheme.accentColor(context)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tr('ai_insight_title'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.tr('ai_insight_body'),
                      style: TextStyle(
                        fontSize: 12.8,
                        color: AppTheme.textSecondaryColor(context),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
