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
                title: 'Total Tickets',
                value: '$total',
                subtitle: 'Active + Historical',
                icon: Icons.assessment_rounded,
                accentColor: AppTheme.navyPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: 'Resolution Rate',
                value: '$resolutionRate%',
                subtitle: '${state.resolvedComplaintsCount} resolved',
                icon: Icons.trending_up_rounded,
                accentColor: AppTheme.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Monthly Trend Chart
        const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Monthly Complaint Trend (6 Months)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navyPrimary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Comparison of raised vs. resolved complaints (Jul - Dec)',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              SizedBox(height: 16),
              MonthlyComplaintTrendChart(
                monthlyData: DummyData.monthlyComplaintTrends,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Priority Distribution Donut Chart
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Priority Breakdown',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navyPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Distribution across Low, Medium, and High severity tickets',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              PriorityDistributionChart(counts: byPriority),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Category Distribution Bars
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Complaints by Category',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navyPrimary,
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
                            cat.label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '$count',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navyPrimary,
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
                          backgroundColor: AppTheme.scaffoldBg,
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

        // AI Insights Banner
        AppCard(
          color: AppTheme.skySoft.withValues(alpha: 0.55),
          borderColor: AppTheme.skyLight.withValues(alpha: 0.6),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.auto_awesome_rounded, color: AppTheme.navyPrimary),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI/ML Trend Insight (Preview)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navyPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Plumbing & Lift issues account for the highest High-Priority tickets. Monthly complaint volume dropped 37% from August peak following preventive AMC actions.',
                      style: TextStyle(
                        fontSize: 12.8,
                        color: AppTheme.textSecondary,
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
