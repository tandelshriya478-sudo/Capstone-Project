import 'package:material_ui/material_ui.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/announcement_model.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

class AnnouncementsScreen extends StatefulWidget {
  final bool allowManagement;
  const AnnouncementsScreen({super.key, this.allowManagement = false});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  String _selectedCategory = 'All';
  static const _categories = ['All', 'Meeting', 'Maintenance', 'Event', 'Security'];

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final canManage = widget.allowManagement || state.isCommittee;

    final filtered = state.announcements.where((a) {
      if (_selectedCategory == 'All') return true;
      return a.category == _selectedCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.tr('society_announcements'))),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAnnouncementForm(context, s),
              icon: const Icon(Icons.add_rounded),
              label: Text(s.tr('new_notice')),
            )
          : null,
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final selected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat == 'All' ? s.tr('all') : s.term(cat)),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.campaign_outlined,
                    title: s.tr('no_announcements'),
                    subtitle: s.tr('no_notices_match'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final item = filtered[idx];
                      return AppCard(
                        onTap: () => _showDetailsSheet(context, item, s),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusBadge(
                                  label: s.term(item.category),
                                  textColor: AppTheme.accentColor(context),
                                  bgColor: AppTheme.softSkyColor(context),
                                ),
                                const SizedBox(width: 8),
                                if (item.isPinned)
                                  StatusBadge(
                                    label: s.tr('pinned'),
                                    textColor: AppTheme.warning,
                                    bgColor: AppTheme.softWarningColor(context),
                                    icon: Icons.push_pin_rounded,
                                  ),
                                const Spacer(),
                                Text(
                                  AppFormatters.relativeTime(item.createdAt, s),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMutedColor(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.dummy('${item.id}.title', item.title),
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.headingColor(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.dummy('${item.id}.msg', item.message),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppTheme.textSecondaryColor(context),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(Icons.person_outline,
                                    size: 14, color: AppTheme.textMutedColor(context)),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${s.term(item.authorName)} • ${s.term(item.audience)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMutedColor(context),
                                    ),
                                  ),
                                ),
                                if (canManage) ...[
                                  IconButton(
                                    tooltip: s.tr('edit'),
                                    icon: const Icon(Icons.edit_outlined, size: 19),
                                    color: AppTheme.skySecondary,
                                    onPressed: () => _showAnnouncementForm(
                                        context, s,
                                        existing: item),
                                  ),
                                  IconButton(
                                    tooltip: s.tr('delete'),
                                    icon: const Icon(Icons.delete_outline, size: 19),
                                    color: AppTheme.danger,
                                    onPressed: () =>
                                        _confirmDelete(context, item, s),
                                  ),
                                ],
                              ],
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

  void _showDetailsSheet(
      BuildContext context, AnnouncementModel item, AppStrings s) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: s.term(item.category),
                  textColor: AppTheme.accentColor(sheetCtx),
                  bgColor: AppTheme.softSkyColor(sheetCtx),
                ),
                const SizedBox(width: 8),
                Text(
                  AppFormatters.shortDate(item.createdAt),
                  style: TextStyle(
                      color: AppTheme.textMutedColor(sheetCtx), fontSize: 12.5),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              s.dummy('${item.id}.title', item.title),
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.headingColor(sheetCtx),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.dummy('${item.id}.msg', item.message),
              style: TextStyle(
                fontSize: 14.5,
                color: AppTheme.textPrimaryColor(sheetCtx),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${s.tr('posted_by')} ${s.term(item.authorName)} • ${s.tr('audience')}: ${s.term(item.audience)}',
              style: TextStyle(
                  fontSize: 12.5, color: AppTheme.textSecondaryColor(sheetCtx)),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.tr('close')),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, AnnouncementModel item, AppStrings s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(s.tr('delete_announcement')),
        content: Text('${s.tr('remove_notice_confirm')}\n\n"${item.title}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () {
              StateScope.read(context).deleteAnnouncement(item.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(s.tr('announcement_deleted'))),
              );
            },
            child: Text(s.tr('delete')),
          ),
        ],
      ),
    );
  }

  void _showAnnouncementForm(BuildContext context, AppStrings s,
      {AnnouncementModel? existing}) {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final msgCtrl = TextEditingController(text: existing?.message ?? '');
    final audienceCtrl =
        TextEditingController(text: existing?.audience ?? 'All Residents');
    String category = existing?.category ?? 'Maintenance';
    bool isPinned = existing?.isPinned ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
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
                    existing == null
                        ? s.tr('create_announcement')
                        : s.tr('edit_announcement'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.headingColor(ctx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('notice_title'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('notice_title')),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(labelText: s.tr('category')),
                    items: const ['Meeting', 'Maintenance', 'Event', 'Security']
                        .map((c) => DropdownMenuItem(
                            value: c, child: Text(s.term(c))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: audienceCtrl,
                    validator: (v) =>
                        Validators.requiredField(v, s.tr('target_audience'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('target_audience')),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: msgCtrl,
                    maxLines: 4,
                    validator: (v) => Validators.requiredField(
                        v, s.tr('announcement_details'), s),
                    decoration:
                        InputDecoration(labelText: s.tr('announcement_details')),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.tr('pin_to_top')),
                    value: isPinned,
                    onChanged: (v) => setSheetState(() => isPinned = v),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final state = StateScope.read(context);
                      if (existing == null) {
                        state.addAnnouncement(
                          title: titleCtrl.text,
                          message: msgCtrl.text,
                          category: category,
                          audience: audienceCtrl.text,
                          isPinned: isPinned,
                        );
                      } else {
                        state.updateAnnouncement(
                          existing.copyWith(
                            title: titleCtrl.text.trim(),
                            message: msgCtrl.text.trim(),
                            category: category,
                            audience: audienceCtrl.text.trim(),
                            isPinned: isPinned,
                          ),
                        );
                      }
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            existing == null
                                ? s.tr('announcement_published')
                                : s.tr('announcement_updated'),
                          ),
                        ),
                      );
                    },
                    child: Text(existing == null
                        ? s.tr('publish_notice')
                        : s.tr('save_changes')),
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
