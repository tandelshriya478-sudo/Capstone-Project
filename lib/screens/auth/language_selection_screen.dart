import 'package:material_ui/material_ui.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../services/state_scope.dart';
import '../../widgets/common_widgets.dart';
import '../committee/committee_shell.dart';
import '../resident/resident_shell.dart';

class LanguageSelectionScreen extends StatefulWidget {
  final bool isSettingsMode;

  const LanguageSelectionScreen({super.key, this.isSettingsMode = false});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  late AppLanguage _selected;
  String _search = '';
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _selected = StateScope.read(context).selectedLanguage;
      _initialized = true;
    }
  }

  void _confirmAndContinue({AppLanguage? overrideLanguage}) {
    final chosen = overrideLanguage ?? _selected;
    final state = StateScope.read(context);
    state.setLanguage(chosen);
    final s = AppStrings(chosen);

    if (widget.isSettingsMode) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${s.tr('language_updated')} ${chosen.nativeName} (${chosen.englishName})',
          ),
        ),
      );
      return;
    }

    final Widget destination =
        state.isCommittee ? const CommitteeShell() : const ResidentShell();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => destination),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(_selected);
    final filtered = AppLanguage.values.where((lang) {
      if (_search.trim().isEmpty) return true;
      final q = _search.toLowerCase();
      return lang.englishName.toLowerCase().contains(q) ||
          lang.nativeName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tr('select_language')),
        actions: [
          if (!widget.isSettingsMode)
            TextButton(
              onPressed: () =>
                  _confirmAndContinue(overrideLanguage: AppLanguage.english),
              child: Text(
                s.tr('skip'),
                style: const TextStyle(
                  color: AppTheme.skyLight,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.navyDark, AppTheme.navyPrimary],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppTheme.skySecondary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.translate_rounded,
                      color: AppTheme.skyLight,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.tr('what_lang_prefer'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.tr('lang_subtitle'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: InputDecoration(
                  hintText: s.tr('search_language'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.translate_rounded,
                      title: s.tr('no_matching_lang'),
                      subtitle: s.tr('try_another_lang'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final lang = filtered[idx];
                        final isSelected = _selected == lang;
                        return AppCard(
                          onTap: () => setState(() => _selected = lang),
                          color: isSelected
                              ? AppTheme.softSkyColor(context).withValues(alpha: 0.65)
                              : AppTheme.cardColor(context),
                          borderColor: isSelected
                              ? AppTheme.skySecondary
                              : AppTheme.borderColor(context),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.navyPrimary
                                      : AppTheme.elevatedColor(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  lang.shortBadge,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppTheme.skyLight
                                        : AppTheme.headingColor(context),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          lang.nativeName,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.headingColor(context),
                                          ),
                                        ),
                                        if (lang.nativeName !=
                                            lang.englishName) ...[
                                          const SizedBox(width: 8),
                                          Text(
                                            '(${lang.englishName})',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.textSecondaryColor(context),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      lang.greetingPreview,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondaryColor(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                isSelected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: isSelected
                                    ? AppTheme.skySecondary
                                    : AppTheme.textMutedColor(context),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: AppTheme.cardColor(context),
                border: Border(
                  top: BorderSide(color: AppTheme.borderColor(context)),
                ),
              ),
              child: ElevatedButton.icon(
                onPressed: () => _confirmAndContinue(),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  widget.isSettingsMode
                      ? '${s.tr('save_language')} ${_selected.englishName}'
                      : '${s.tr('continue_in')} ${_selected.englishName}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
