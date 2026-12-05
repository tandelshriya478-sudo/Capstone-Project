import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../shared/accounts_screen.dart';
import '../shared/domestic_workers_screen.dart';
import '../shared/emergency_contacts_screen.dart';
import '../shared/parking_screen.dart';
import '../shared/properties_screen.dart';
import 'ai_document_search_screen.dart';
import 'resident_complaints_screen.dart';

class AiAssistantScreen extends StatefulWidget {
  final bool showAppBar;
  const AiAssistantScreen({super.key, this.showAppBar = true});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  static const _promptKeys = [
    'prompt_dues',
    'prompt_complaint',
    'prompt_agm',
    'prompt_parking',
    'prompt_workers',
    'prompt_emergency',
  ];

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _sendMessage([String? preset]) {
    final text = preset ?? _msgCtrl.text;
    if (text.trim().isEmpty) return;

    StateScope.read(context).sendAiChatMessage(text);
    if (preset == null) _msgCtrl.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleRouteKey(String key) {
    final s = StateScope.read(context).strings;
    Widget? page;
    switch (key) {
      case 'accounts':
        page = const AccountsScreen();
        break;
      case 'complaints':
        page = Scaffold(
          appBar: AppBar(title: Text(s.tr('tab_complaints'))),
          body: const ResidentComplaintsScreen(embedded: true),
        );
        break;
      case 'ai_search':
        page = const AiDocumentSearchScreen();
        break;
      case 'parking':
        page = const ParkingScreen();
        break;
      case 'workers':
        page = const DomesticWorkersScreen();
        break;
      case 'emergency':
        page = const EmergencyContactsScreen();
        break;
      case 'properties':
        page = const PropertiesScreen();
        break;
    }
    if (page != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final s = state.strings;
    final messages = state.chatMessages;

    final body = Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: AppTheme.softSkyColor(context).withValues(alpha: 0.7),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded,
                  color: AppTheme.accentColor(context), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.tr('ai_banner_note'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.headingColor(context),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const AiDocumentSearchScreen()),
                  );
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                ),
                child: Text(s.tr('doc_search')),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            scrollDirection: Axis.horizontal,
            itemCount: _promptKeys.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final promptText = s.tr(_promptKeys[i]);
              return ActionChip(
                label: Text(
                  promptText,
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: AppTheme.cardColor(context),
                onPressed: () => _sendMessage(promptText),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.all(16),
            itemCount: messages.length,
            itemBuilder: (_, idx) {
              final msg = messages[idx];
              return Align(
                alignment:
                    msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: msg.isUser
                        ? AppTheme.navyPrimary
                        : AppTheme.cardColor(context),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
                      bottomRight: Radius.circular(msg.isUser ? 4 : 16),
                    ),
                    border: msg.isUser
                        ? null
                        : Border.all(color: AppTheme.borderColor(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!msg.isUser)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.smart_toy_rounded,
                                  size: 14, color: AppTheme.skySecondary),
                              const SizedBox(width: 5),
                              Text(
                                s.tr('app_name'),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.skySecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Text(
                        msg.text,
                        style: TextStyle(
                          color: msg.isUser
                              ? Colors.white
                              : AppTheme.textPrimaryColor(context),
                          fontSize: 13.8,
                          height: 1.42,
                        ),
                      ),
                      if (msg.suggestedActionLabel != null &&
                          msg.suggestedRouteKey != null) ...[
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: () =>
                              _handleRouteKey(msg.suggestedRouteKey!),
                          icon: const Icon(Icons.open_in_new_rounded, size: 15),
                          label: Text(msg.suggestedActionLabel!),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.skySecondary,
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            border: Border(
              top: BorderSide(color: AppTheme.borderColor(context)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    hintText: s.tr('ask_ai_hint'),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.navyPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => _sendMessage(),
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ],
    );

    if (!widget.showAppBar) return body;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tr('title_ai_assistant')),
        actions: [
          IconButton(
            tooltip: s.tr('reset_chat'),
            onPressed: () => StateScope.read(context).clearAiChat(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: body,
    );
  }
}
