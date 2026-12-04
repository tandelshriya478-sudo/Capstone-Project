import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../services/ai_service.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../shared/documents_screen.dart';

class AiDocumentSearchScreen extends StatefulWidget {
  const AiDocumentSearchScreen({super.key});

  @override
  State<AiDocumentSearchScreen> createState() => _AiDocumentSearchScreenState();
}

class _AiDocumentSearchScreenState extends State<AiDocumentSearchScreen> {
  final _queryCtrl = TextEditingController();
  String _query = '';

  static const _sampleQueries = [
    'EV charging tariff',
    'solar rooftop',
    'CCTV basement',
    'fire lift safety',
    'domestic gate pass',
    'winter cultural fest',
  ];

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final results = AiService.searchDocuments(_query, state.documents);

    return Scaffold(
      appBar: AppBar(title: const Text('AI Document Search')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _queryCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Ask or search MOM, AGM, Event Letters...',
                    prefixIcon: const Icon(Icons.manage_search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _queryCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _sampleQueries.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final q = _sampleQueries[i];
                      return ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 12)),
                        onPressed: () {
                          _queryCtrl.text = q;
                          setState(() => _query = q);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? const EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'No Semantic Matches Found',
                    subtitle:
                        'Try keywords like "solar", "CCTV", "parking", "AGM", or "safety".',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final match = results[idx];
                      final pct = (match.relevanceScore * 100).round();
                      return AppCard(
                        onTap: () =>
                            showDocumentPreviewSheet(context, match.document),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusBadge(
                                  label: match.document.type.label,
                                  textColor: AppTheme.navyPrimary,
                                  bgColor: AppTheme.skySoft,
                                ),
                                const Spacer(),
                                if (_query.trim().isNotEmpty)
                                  StatusBadge(
                                    label: '$pct% AI Match',
                                    textColor: AppTheme.success,
                                    bgColor: AppTheme.successSoft,
                                    icon: Icons.auto_awesome_rounded,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              match.document.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.navyPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.scaffoldBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                match.matchedSnippet,
                                style: const TextStyle(
                                  fontSize: 12.8,
                                  color: AppTheme.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            if (match.matchedKeywords.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: match.matchedKeywords
                                    .map(
                                      (k) => StatusBadge(
                                        label: '#$k',
                                        textColor: AppTheme.skySecondary,
                                        bgColor: AppTheme.infoSoft,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
