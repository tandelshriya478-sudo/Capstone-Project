import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../models/support_model.dart';
import '../../services/api_client.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';

/// Help & Support Ticket Desk and Voice Messages screen backed by FastAPI + PostgreSQL.
class HelpSupportScreen extends StatefulWidget {
  final bool allowManagement;

  const HelpSupportScreen({super.key, this.allowManagement = false});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  bool _isBusy = false;

  Future<void> _refresh() async {
    final state = StateScope.of(context);
    setState(() => _isBusy = true);
    try {
      await state.refreshSupportData();
    } catch (e) {
      if (!mounted) return;
      _showError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showError(Object error) {
    final msg = error is SocietyApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _openCreateIssueDialog() async {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'App & Account';
    String priority = 'medium';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Submit Help & Support Issue'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'App & Account', child: Text('App & Account')),
                    DropdownMenuItem(value: 'Billing & Receipts', child: Text('Billing & Receipts')),
                    DropdownMenuItem(value: 'Gate & Security', child: Text('Gate & Security')),
                    DropdownMenuItem(value: 'Society Office', child: Text('Society Office')),
                    DropdownMenuItem(value: 'General', child: Text('General')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => category = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                    DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => priority = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'Briefly describe the support issue',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Share steps or details for the committee/support desk',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (subjectCtrl.text.trim().length < 3 ||
                    descCtrl.text.trim().length < 5) {
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Submit Ticket'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final state = StateScope.of(context);
      setState(() => _isBusy = true);
      try {
        await state.createSupportIssue(
          category: category,
          subject: subjectCtrl.text.trim(),
          description: descCtrl.text.trim(),
          priority: priority,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Support issue submitted successfully.')),
        );
      } catch (e) {
        if (!mounted) return;
        _showError(e);
      } finally {
        if (mounted) setState(() => _isBusy = false);
      }
    }
    subjectCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _openCreateVoiceNoteDialog() async {
    final titleCtrl = TextEditingController();
    final transcriptCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: '15');
    String recipientScope = 'society';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Send Voice Message'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: recipientScope,
                  decoration: const InputDecoration(labelText: 'Recipient Scope'),
                  items: const [
                    DropdownMenuItem(value: 'society', child: Text('Society Feed')),
                    DropdownMenuItem(value: 'committee', child: Text('Committee Desk')),
                    DropdownMenuItem(value: 'support', child: Text('Help & Support')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => recipientScope = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'e.g., Water Tank Valve Update',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: transcriptCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Voice Transcript / Note',
                    hintText: 'Enter spoken message transcript or summary',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: durationCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duration (seconds)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (transcriptCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Send Voice Note'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final state = StateScope.of(context);
      setState(() => _isBusy = true);
      try {
        final duration = int.tryParse(durationCtrl.text.trim()) ?? 0;
        await state.submitVoiceMessage(
          title: titleCtrl.text.trim().isEmpty
              ? 'Voice Note'
              : titleCtrl.text.trim(),
          transcript: transcriptCtrl.text.trim(),
          recipientScope: recipientScope,
          durationSeconds: duration.clamp(0, 600),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice message saved to server.')),
        );
      } catch (e) {
        if (!mounted) return;
        _showError(e);
      } finally {
        if (mounted) setState(() => _isBusy = false);
      }
    }
    titleCtrl.dispose();
    transcriptCtrl.dispose();
    durationCtrl.dispose();
  }

  Future<void> _updateIssueStatus(SupportIssueModel issue) async {
    SupportIssueStatus selected = issue.status;
    final noteCtrl = TextEditingController(text: issue.resolutionNote ?? '');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Update: ${issue.subject}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<SupportIssueStatus>(
                initialValue: selected,
                decoration: const InputDecoration(labelText: 'Status'),
                items: SupportIssueStatus.values
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selected = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Committee Resolution Note',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final state = StateScope.of(context);
      setState(() => _isBusy = true);
      try {
        await state.updateSupportIssueStatus(
          issueId: issue.id,
          status: selected,
          resolutionNote: noteCtrl.text.trim(),
        );
      } catch (e) {
        if (!mounted) return;
        _showError(e);
      } finally {
        if (mounted) setState(() => _isBusy = false);
      }
    }
    noteCtrl.dispose();
  }

  Color _statusBg(BuildContext context, SupportIssueStatus status) {
    switch (status) {
      case SupportIssueStatus.open:
        return AppTheme.softDangerColor(context);
      case SupportIssueStatus.inProgress:
        return AppTheme.softWarningColor(context);
      case SupportIssueStatus.resolved:
      case SupportIssueStatus.closed:
        return AppTheme.softSuccessColor(context);
    }
  }

  Color _statusFg(BuildContext context, SupportIssueStatus status) {
    switch (status) {
      case SupportIssueStatus.open:
        return AppTheme.dangerTextColor(context);
      case SupportIssueStatus.inProgress:
        return AppTheme.warningTextColor(context);
      case SupportIssueStatus.resolved:
      case SupportIssueStatus.closed:
        return AppTheme.successTextColor(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final canManage = widget.allowManagement || state.isCommittee;
    final issues = state.supportIssues;
    final voiceNotes = state.voiceMessages;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help, Support & Voice Desk'),
        actions: [
          IconButton(
            onPressed: _isBusy ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh from server',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isBusy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isBusy ? null : _openCreateIssueDialog,
                    icon: const Icon(Icons.support_agent_rounded),
                    label: const Text('Raise Support Issue'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isBusy ? null : _openCreateVoiceNoteDialog,
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Send Voice Note'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(title: 'Support Issues (${issues.length})'),
            const SizedBox(height: 10),
            if (issues.isEmpty)
              AppCard(
                child: Text(
                  'No support tickets yet. Tap "Raise Support Issue" to contact the committee desk.',
                  style: TextStyle(color: AppTheme.textSecondaryColor(context)),
                ),
              )
            else
              ...issues.map(
                (issue) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                issue.subject,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: AppTheme.headingColor(context),
                                ),
                              ),
                            ),
                            StatusBadge(
                              label: issue.status.label,
                              textColor: _statusFg(context, issue.status),
                              bgColor: _statusBg(context, issue.status),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${issue.category} • Priority: ${issue.priority} • ${issue.userName} (${issue.flatNumber})',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondaryColor(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(issue.description),
                        if (issue.resolutionNote != null &&
                            issue.resolutionNote!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Committee Note: ${issue.resolutionNote}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.successTextColor(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (canManage) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed:
                                  _isBusy ? null : () => _updateIssueStatus(issue),
                              icon: const Icon(Icons.edit_note_rounded, size: 18),
                              label: const Text('Update Status'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            SectionHeader(title: 'Voice Messages (${voiceNotes.length})'),
            const SizedBox(height: 10),
            if (voiceNotes.isEmpty)
              AppCard(
                child: Text(
                  'No voice messages recorded yet. Tap "Send Voice Note" to share an audio transcript or voice update.',
                  style: TextStyle(color: AppTheme.textSecondaryColor(context)),
                ),
              )
            else
              ...voiceNotes.map(
                (msg) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.softSkyColor(context),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            color: AppTheme.accentColor(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.headingColor(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${msg.senderName} (${msg.flatNumber}) • ${msg.recipientScope} • ${msg.durationSeconds}s',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondaryColor(context),
                                ),
                              ),
                              if (msg.transcript.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(msg.transcript),
                              ],
                            ],
                          ),
                        ),
                        if (canManage || msg.senderId == state.currentUser?.id)
                          IconButton(
                            onPressed: _isBusy
                                ? null
                                : () async {
                                    setState(() => _isBusy = true);
                                    try {
                                      await state.deleteVoiceMessage(msg.id);
                                    } catch (e) {
                                      if (!mounted) return;
                                      _showError(e);
                                    } finally {
                                      if (mounted) {
                                        setState(() => _isBusy = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.delete_outline_rounded),
                            tooltip: 'Delete voice note',
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
