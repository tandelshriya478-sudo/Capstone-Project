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

  static const _sampleKeys = [
    'sample_ev',
    'sample_solar',
    'sample_cctv',
    'sample_fire',
    'sample_pass',
    'sample_fest',
  ];

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final results = AiService.searchDocuments(_query, state.documents);

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('ai_search_title'))),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppTheme.cardColor(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _queryCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: s.tr('ai_search_hint'),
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
                    itemCount: _sampleKeys.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final q = s.tr(_sampleKeys[i]);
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
                ? EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: s.tr('no_semantic_matches'),
                    subtitle: s.tr('try_keywords'),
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
                                  label: s.docTypeLabel(match.document.type),
                                  textColor: AppTheme.accentColor(context),
                                  bgColor: AppTheme.softSkyColor(context),
                                ),
                                const Spacer(),
                                if (_query.trim().isNotEmpty)
                                  StatusBadge(
                                    label: '$pct% ${s.tr('ai_match')}',
                                    textColor: AppTheme.success,
                                    bgColor: AppTheme.softSuccessColor(context),
                                    icon: Icons.auto_awesome_rounded,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.dummy('${match.document.id}.title',
                                  match.document.title),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.headingColor(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.elevatedColor(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _query.trim().isEmpty
                                    ? s.dummy('${match.document.id}.sum',
                                        match.matchedSnippet)
                                    : match.matchedSnippet,
                                style: TextStyle(
                                  fontSize: 12.8,
                                  color: AppTheme.textSecondaryColor(context),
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
                                        bgColor: AppTheme.softInfoColor(context),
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
