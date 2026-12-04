import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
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
    final canManage = widget.allowManagement || state.isCommittee;

    final filtered = state.documents.where((d) {
      if (_selectedType == null) return true;
      return d.type == _selectedType;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('MOM, AGM & Event Docs'),
        actions: [
          IconButton(
            tooltip: 'AI Document Search',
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
              onPressed: () => _showUploadModal(context),
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Upload Doc'),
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
                  label: const Text('All'),
                  selected: _selectedType == null,
                  onSelected: (_) => setState(() => _selectedType = null),
                ),
                const SizedBox(width: 8),
                ...DocumentType.values.map(
                  (type) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(type.label),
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
                ? const EmptyStateView(
                    icon: Icons.folder_open_rounded,
                    title: 'No Documents Found',
                    subtitle: 'No MOM, AGM, or Event letters in this category.',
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
                                color: AppTheme.skySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _iconForType(doc.type),
                                color: AppTheme.navyPrimary,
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
                                        label: doc.type.label,
                                        textColor: AppTheme.navyPrimary,
                                        bgColor: AppTheme.skySoft,
                                      ),
                                      const Spacer(),
                                      Text(
                                        doc.fileSize,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    doc.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navyPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    doc.summary,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${doc.fileName} • ${AppFormatters.shortDate(doc.uploadedAt)}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppTheme.textMuted,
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
                                              const SnackBar(
                                                content: Text('Document removed'),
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

  void _showUploadModal(BuildContext context) {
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
                  const Text(
                    'Upload Society Document (UI)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<DocumentType>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'Document Type'),
                    items: DocumentType.values
                        .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => selectedType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) => Validators.requiredField(v, 'Title'),
                    decoration: const InputDecoration(labelText: 'Document Title'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: fileCtrl,
                    validator: (v) => Validators.requiredField(v, 'File name'),
                    decoration: const InputDecoration(
                      labelText: 'Selected PDF / File Name',
                      prefixIcon: Icon(Icons.attach_file_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: summaryCtrl,
                    validator: (v) => Validators.requiredField(v, 'Summary'),
                    decoration: const InputDecoration(labelText: 'Short Summary'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contentCtrl,
                    maxLines: 3,
                    validator: (v) => Validators.requiredField(v, 'Content'),
                    decoration: const InputDecoration(
                      labelText: 'Document Content / Key Points',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: tagsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'AI Search Tags (comma separated)',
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
                        const SnackBar(
                          content: Text('Document uploaded & indexed for AI search!'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.cloud_upload_rounded),
                    label: const Text('Upload Document'),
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
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => DraggableScrollableSheet(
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
                  label: doc.type.label,
                  textColor: AppTheme.navyPrimary,
                  bgColor: AppTheme.skySoft,
                ),
                const Spacer(),
                Text(
                  '${doc.fileName} (${doc.fileSize})',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              doc.title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.navyPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Uploaded by ${doc.uploadedBy} on ${AppFormatters.shortDate(doc.uploadedAt)}',
              style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 14),
            Text(
              doc.content,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: AppTheme.textPrimary,
              ),
            ),
            if (doc.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: doc.tags
                    .map((t) => Chip(label: Text('#$t')))
                    .toList(),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Simulated download: ${doc.fileName}')),
                );
              },
              icon: const Icon(Icons.download_rounded),
              label: const Text('Download PDF (Simulated)'),
            ),
          ],
        ),
      ),
    ),
  );
}
