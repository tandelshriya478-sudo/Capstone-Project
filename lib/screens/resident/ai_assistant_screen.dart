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

  static const _quickPrompts = [
    'What are my maintenance dues?',
    'Check complaint status',
    'When is the next AGM?',
    'Parking & EV rules',
    'Domestic worker gate pass',
    'Emergency contacts',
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
    Widget? page;
    switch (key) {
      case 'accounts':
        page = const AccountsScreen();
        break;
      case 'complaints':
        page = Scaffold(
          appBar: AppBar(title: const Text('Complaints')),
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
    final messages = state.chatMessages;

    final body = Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: AppTheme.skySoft.withValues(alpha: 0.65),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  color: AppTheme.navyPrimary, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'SocietyAI NLP Assistant (Dummy Mode • Ready for Python/NLTK)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.navyPrimary,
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
                child: const Text('Doc Search'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            scrollDirection: Axis.horizontal,
            itemCount: _quickPrompts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ActionChip(
              label: Text(
                _quickPrompts[i],
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: Colors.white,
              onPressed: () => _sendMessage(_quickPrompts[i]),
            ),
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
                    color: msg.isUser ? AppTheme.navyPrimary : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
                      bottomRight: Radius.circular(msg.isUser ? 4 : 16),
                    ),
                    border: msg.isUser
                        ? null
                        : Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!msg.isUser)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.smart_toy_rounded,
                                  size: 14, color: AppTheme.skySecondary),
                              SizedBox(width: 5),
                              Text(
                                'SocietyAI',
                                style: TextStyle(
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
                          color: msg.isUser ? Colors.white : AppTheme.textPrimary,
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
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppTheme.borderLight)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: const InputDecoration(
                    hintText: 'Ask SocietyAI anything...',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
        title: const Text('AI Society Assistant'),
        actions: [
          IconButton(
            tooltip: 'Reset Chat',
            onPressed: () => StateScope.read(context).clearAiChat(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: body,
    );
  }
}
