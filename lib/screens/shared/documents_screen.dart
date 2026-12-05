import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/document_model.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../resident/ai_document_search_screen.dart';

class DocumentsScreen extends StatefulWidget {
  final DocumentType? initialFilter;
  final bool allowManagement;

  const DocumentsScreen({
    super.key,
    this.initialFilter,
    this.allowManagement = false,
  });

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  DocumentType? _selectedType;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialFilter;
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final canManage = widget.allowManagement || state.isCommittee;

    final filtered = state.documents.where((d) {
      if (_selectedType == null) return true;
      return d.type == _selectedType;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tr('mom_agm_event_docs')),
        actions: [
          IconButton(
            tooltip: s.tr('ai_doc_search'),
            icon: const Icon(Icons.manage_search_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiDocumentSearchScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showUploadModal(context, s),
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(s.tr('upload_doc')),
            )
          : null,
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: Text(s.tr('all')),
                  selected: _selectedType == null,
                  onSelected: (_) => setState(() => _selectedType = null),
                ),
                const SizedBox(width: 8),
                ...DocumentType.values.map(
                  (type) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.docTypeLabel(type)),
                      selected: _selectedType == type,
                      onSelected: (_) => setState(() => _selectedType = type),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.folder_open_rounded,
                    title: s.tr('no_documents_found'),
                    subtitle: s.tr('no_docs_category'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final doc = filtered[idx];
                      return AppCard(
                        onTap: () => showDocumentPreviewSheet(context, doc),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.softSkyColor(context),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _iconForType(doc.type),
                                color: AppTheme.accentColor(context),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      StatusBadge(
                                        label: s.docTypeLabel(doc.type),
                                        textColor: AppTheme.accentColor(context),
                                        bgColor: AppTheme.softSkyColor(context),
                                      ),
                                      const Spacer(),
                                      Text(
                                        doc.fileSize,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.textMutedColor(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    s.dummy('${doc.id}.title', doc.title),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.headingColor(context),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s.dummy('${doc.id}.sum', doc.summary),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textSecondaryColor(context),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${doc.fileName} • ${AppFormatters.shortDate(doc.uploadedAt)}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppTheme.textMutedColor(context),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (canManage)
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline,
                                              size: 20, color: AppTheme.danger),
                                          onPressed: () {
                                            StateScope.read(context)
                                                .deleteDocument(doc.id);
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    s.tr('document_removed')),
                                              ),
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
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

  IconData _iconForType(DocumentType type) {
    switch (type) {
      case DocumentType.mom:
        return Icons.description_rounded;
      case DocumentType.agm:
        return Icons.account_balance_rounded;
      case DocumentType.eventLetter:
        return Icons.celebration_rounded;
      case DocumentType.circular:
        return Icons.article_rounded;
    }
  }

  void _showUploadModal(BuildContext context, AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final summaryCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final fileCtrl = TextEditingController(text: 'MOM_Dec_2026.pdf');
    final tagsCtrl = TextEditingController(text: 'meeting, society, resolution');
    DocumentType selectedType = DocumentType.mom;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.tr('upload_society_doc'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<DocumentType>(
                    initialValue: selectedType,
                    decoration:
                        InputDecoration(labelText: s.tr('document_type')),
                    items: DocumentType.values
                        .map((t) => DropdownMenuItem(
                            value: t, child: Text(s.docTypeLabel(t))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => selectedType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('document_title'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('document_title')),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: fileCtrl,
                    validator: (v) => Validators.requiredField(
                        v, s.tr('selected_file_name'), s),
                    decoration: InputDecoration(
                      labelText: s.tr('selected_file_name'),
                      prefixIcon: const Icon(Icons.attach_file_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: summaryCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('short_summary'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('short_summary')),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contentCtrl,
                    maxLines: 3,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('document_content'), s),
                    decoration: InputDecoration(
                      labelText: s.tr('document_content'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: tagsCtrl,
                    decoration: InputDecoration(
                      labelText: s.tr('ai_search_tags'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final tags = tagsCtrl.text
                          .split(',')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList();
                      StateScope.read(context).addDocument(
                        title: titleCtrl.text,
                        type: selectedType,
                        summary: summaryCtrl.text,
                        content: contentCtrl.text,
                        fileName: fileCtrl.text,
                        tags: tags,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(s.tr('doc_uploaded_indexed')),
                        ),
                      );
                    },
                    icon: const Icon(Icons.cloud_upload_rounded),
                    label: Text(s.tr('upload_document')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void showDocumentPreviewSheet(BuildContext context, SocietyDocumentModel doc) {
  final s = StateScope.read(context).strings;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetCtx) => DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollCtrl) => SingleChildScrollView(
        controller: scrollCtrl,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: s.docTypeLabel(doc.type),
                  textColor: AppTheme.accentColor(sheetCtx),
                  bgColor: AppTheme.softSkyColor(sheetCtx),
                ),
                const Spacer(),
                Text(
                  '${doc.fileName} (${doc.fileSize})',
                  style: TextStyle(
                      fontSize: 12, color: AppTheme.textMutedColor(sheetCtx)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              s.dummy('${doc.id}.title', doc.title),
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(sheetCtx),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${s.tr('uploaded_by')} ${doc.uploadedBy} • ${AppFormatters.shortDate(doc.uploadedAt)}',
              style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondaryColor(sheetCtx)),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 14),
            Text(
              s.dummy('${doc.id}.cnt', doc.content),
              style: TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: AppTheme.textPrimaryColor(sheetCtx),
              ),
            ),
            if (doc.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: doc.tags.map((t) => Chip(label: Text('#$t'))).toList(),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text('${s.tr('sim_download')}: ${doc.fileName}')),
                );
              },
              icon: const Icon(Icons.download_rounded),
              label: Text(s.tr('download_pdf_sim')),
            ),
          ],
        ),
      ),
    ),
  );
}
