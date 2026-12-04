import 'package:material_ui/material_ui.dart';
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
    final canManage = widget.allowManagement || state.isCommittee;

    final filtered = state.announcements.where((a) {
      if (_selectedCategory == 'All') return true;
      return a.category == _selectedCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Society Announcements')),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showAnnouncementForm(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Notice'),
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
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.campaign_outlined,
                    title: 'No Announcements',
                    subtitle: 'No notices match the selected category.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final item = filtered[idx];
                      return AppCard(
                        onTap: () => _showDetailsSheet(context, item),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusBadge(
                                  label: item.category,
                                  textColor: AppTheme.navyPrimary,
                                  bgColor: AppTheme.skySoft,
                                ),
                                const SizedBox(width: 8),
                                if (item.isPinned)
                                  const StatusBadge(
                                    label: 'Pinned',
                                    textColor: AppTheme.warning,
                                    bgColor: AppTheme.warningSoft,
                                    icon: Icons.push_pin_rounded,
                                  ),
                                const Spacer(),
                                Text(
                                  AppFormatters.relativeTime(item.createdAt),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.navyPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppTheme.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(Icons.person_outline,
                                    size: 14, color: AppTheme.textMuted),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${item.authorName} • ${item.audience}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ),
                                if (canManage) ...[
                                  IconButton(
                                    tooltip: 'Edit',
                                    icon: const Icon(Icons.edit_outlined, size: 19),
                                    color: AppTheme.skySecondary,
                                    onPressed: () =>
                                        _showAnnouncementForm(context, existing: item),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete',
                                    icon: const Icon(Icons.delete_outline, size: 19),
                                    color: AppTheme.danger,
                                    onPressed: () => _confirmDelete(context, item),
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

  void _showDetailsSheet(BuildContext context, AnnouncementModel item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: item.category,
                  textColor: AppTheme.navyPrimary,
                  bgColor: AppTheme.skySoft,
                ),
                const SizedBox(width: 8),
                Text(
                  AppFormatters.shortDate(item.createdAt),
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              item.title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.navyPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              item.message,
              style: const TextStyle(
                fontSize: 14.5,
                color: AppTheme.textPrimary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Posted by ${item.authorName} • Audience: ${item.audience}',
              style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, AnnouncementModel item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Announcement?'),
        content: Text('Remove "${item.title}" from the society board?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () {
              StateScope.read(context).deleteAnnouncement(item.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Announcement deleted')),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAnnouncementForm(BuildContext context, {AnnouncementModel? existing}) {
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
                    existing == null ? 'Create Announcement' : 'Edit Announcement',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: titleCtrl,
                    validator: (v) => Validators.requiredField(v, 'Title'),
                    decoration: const InputDecoration(labelText: 'Notice Title'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const ['Meeting', 'Maintenance', 'Event', 'Security']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: audienceCtrl,
                    validator: (v) => Validators.requiredField(v, 'Audience'),
                    decoration: const InputDecoration(labelText: 'Target Audience'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: msgCtrl,
                    maxLines: 4,
                    validator: (v) => Validators.requiredField(v, 'Message'),
                    decoration: const InputDecoration(labelText: 'Announcement Details'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pin to top of dashboard'),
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
                                ? 'Announcement published!'
                                : 'Announcement updated!',
                          ),
                        ),
                      );
                    },
                    child: Text(existing == null ? 'Publish Notice' : 'Save Changes'),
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
