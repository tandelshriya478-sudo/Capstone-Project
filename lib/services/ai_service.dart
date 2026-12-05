import '../core/constants/app_constants.dart';
import '../core/localization/app_strings.dart';
import '../models/complaint_model.dart';
import '../models/document_model.dart';
import 'api_client.dart';

class AiDocumentMatch {
  final SocietyDocumentModel document;
  final double relevanceScore;
  final String matchedSnippet;
  final List<String> matchedKeywords;

  const AiDocumentMatch({
    required this.document,
    required this.relevanceScore,
    required this.matchedSnippet,
    required this.matchedKeywords,
  });
}

class AiChatReply {
  final String text;
  final String? suggestedActionLabel;
  final String? suggestedRouteKey;

  const AiChatReply({
    required this.text,
    this.suggestedActionLabel,
    this.suggestedRouteKey,
  });
}

/// AI/ML & NLP Service: connects to FastAPI Scikit-learn/NLTK endpoints when
/// an authenticated [ApiClient] is active, with local fallback for offline mode.
class AiService {
  AiService._();

  static Future<({ComplaintCategory category, ComplaintPriority priority, double confidence})>
      predictComplaintRemote(
    ApiClient api,
    String title,
    String description,
  ) async {
    if (!api.hasToken) {
      return predictComplaintMetadata(title, description);
    }
    try {
      final data = await api.classifyComplaint(title: title, description: description);
      final catName = data['predictedCategory']?.toString();
      final prioName = data['predictedPriority']?.toString();
      final category = ComplaintCategory.values.firstWhere(
        (c) => c.name == catName,
        orElse: () => ComplaintCategory.housekeeping,
      );
      final priority = ComplaintPriority.values.firstWhere(
        (p) => p.name == prioName,
        orElse: () => ComplaintPriority.medium,
      );
      final conf = (data['categoryConfidence'] as num?)?.toDouble() ?? 0.85;
      return (category: category, priority: priority, confidence: conf);
    } catch (_) {
      return predictComplaintMetadata(title, description);
    }
  }

  static Future<AiChatReply> sendChatRemote(
    ApiClient api, {
    required String message,
    required AppLanguage language,
  }) async {
    final data = await api.sendAiChat(message: message, language: language.name);
    return AiChatReply(
      text: data['reply']?.toString() ?? '',
      suggestedActionLabel: data['suggestedActionLabel']?.toString(),
      suggestedRouteKey: data['suggestedRouteKey']?.toString(),
    );
  }

  static Future<List<AiDocumentMatch>> searchDocumentsRemote(
    ApiClient api,
    String query,
    List<SocietyDocumentModel> localDocs,
  ) async {
    if (!api.hasToken) {
      return searchDocuments(query, localDocs);
    }
    try {
      final rows = await api.searchDocuments(query);
      return rows.map((row) {
        final docMap = (row['document'] as Map).cast<String, dynamic>();
        final docType = DocumentType.values.firstWhere(
          (t) => t.name == docMap['type']?.toString(),
          orElse: () => DocumentType.circular,
        );
        final doc = SocietyDocumentModel(
          id: docMap['id']?.toString() ?? '',
          title: docMap['title']?.toString() ?? '',
          type: docType,
          summary: docMap['summary']?.toString() ?? '',
          content: docMap['content']?.toString() ?? '',
          fileName: docMap['fileName']?.toString() ?? 'document.pdf',
          fileSize: docMap['fileSize']?.toString() ?? '1.0 MB',
          uploadedBy: docMap['uploadedBy']?.toString() ?? 'Committee',
          uploadedAt: DateTime.tryParse(docMap['uploadedAt']?.toString() ?? '') ??
              DateTime.now(),
          tags: (docMap['tags'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
        );
        return AiDocumentMatch(
          document: doc,
          relevanceScore: (row['relevanceScore'] as num?)?.toDouble() ?? 0.5,
          matchedSnippet: row['matchedSnippet']?.toString() ?? doc.summary,
          matchedKeywords: (row['matchedKeywords'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
        );
      }).toList();
    } catch (_) {
      return searchDocuments(query, localDocs);
    }
  }

  static ({ComplaintCategory category, ComplaintPriority priority, double confidence})
      predictComplaintMetadata(String title, String description) {
    final text = '$title $description'.toLowerCase();

    ComplaintCategory category = ComplaintCategory.housekeeping;
    if (_containsAny(text, ['water', 'leak', 'pipe', 'tap', 'drain', 'seepage', 'plumb', 'पानी', 'पाणी'])) {
      category = ComplaintCategory.plumbing;
    } else if (_containsAny(text, ['light', 'power', 'electric', 'wire', 'bulb', 'short', 'flicker', 'बिजली', 'वीज'])) {
      category = ComplaintCategory.electrical;
    } else if (_containsAny(text, ['lift', 'elevator', 'button', 'stuck', 'lobby', 'लिफ्ट'])) {
      category = ComplaintCategory.lift;
    } else if (_containsAny(text, ['park', 'car', 'bike', 'vehicle', 'slot', 'ev', 'पार्किंग'])) {
      category = ComplaintCategory.parking;
    } else if (_containsAny(text, ['guard', 'gate', 'cctv', 'security', 'visitor', 'theft', 'सुरक्षा'])) {
      category = ComplaintCategory.security;
    } else if (_containsAny(text, ['noise', 'loud', 'drill', 'music', 'party', 'शोर', 'आवाज'])) {
      category = ComplaintCategory.noise;
    }

    ComplaintPriority priority = ComplaintPriority.low;
    double confidence = 0.84;
    if (_containsAny(text, ['urgent', 'emergency', 'stuck', 'spark', 'fire', 'seepage', 'leakage', 'flood', 'broken'])) {
      priority = ComplaintPriority.high;
      confidence = 0.93;
    } else if (_containsAny(text, ['flicker', 'not working', 'issue', 'unauthorized', 'slow', 'smell'])) {
      priority = ComplaintPriority.medium;
      confidence = 0.88;
    }

    return (category: category, priority: priority, confidence: confidence);
  }

  static List<AiDocumentMatch> searchDocuments(
    String query,
    List<SocietyDocumentModel> docs,
  ) {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      return docs
          .map(
            (doc) => AiDocumentMatch(
              document: doc,
              relevanceScore: 1.0,
              matchedSnippet: doc.summary,
              matchedKeywords: doc.tags.take(3).toList(),
            ),
          )
          .toList();
    }

    final tokens = cleanQuery
        .split(RegExp(r'\s+'))
        .where((t) => t.length > 1)
        .toSet()
        .toList();

    final matches = <AiDocumentMatch>[];
    for (final doc in docs) {
      final titleLower = doc.title.toLowerCase();
      final summaryLower = doc.summary.toLowerCase();
      final contentLower = doc.content.toLowerCase();
      final tagsLower = doc.tags.map((t) => t.toLowerCase()).toList();

      double score = 0;
      final matchedKeywords = <String>[];

      for (final token in tokens) {
        var tokenMatched = false;
        if (titleLower.contains(token)) {
          score += 0.35;
          tokenMatched = true;
        }
        if (tagsLower.any((tag) => tag.contains(token))) {
          score += 0.30;
          tokenMatched = true;
        }
        if (summaryLower.contains(token)) {
          score += 0.20;
          tokenMatched = true;
        }
        if (contentLower.contains(token)) {
          score += 0.15;
          tokenMatched = true;
        }
        if (tokenMatched) {
          matchedKeywords.add(token);
        }
      }

      if (score > 0) {
        final normalized =
            (score / (tokens.isEmpty ? 1 : tokens.length)).clamp(0.35, 0.99);
        final snippet = _extractBestSnippet(doc, tokens);
        matches.add(
          AiDocumentMatch(
            document: doc,
            relevanceScore: normalized,
            matchedSnippet: snippet,
            matchedKeywords: matchedKeywords,
          ),
        );
      }
    }

    matches.sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));
    return matches;
  }

  static String _extractBestSnippet(SocietyDocumentModel doc, List<String> tokens) {
    final lines = doc.content.split('\n').where((l) => l.trim().isNotEmpty);
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (tokens.any((t) => lower.contains(t))) {
        return line.trim();
      }
    }
    return doc.summary;
  }

  static AiChatReply generateAssistantReply(
    String userMessage, {
    required AppLanguage language,
    required String residentName,
    required String flatNumber,
    required double pendingMaintenanceTotal,
    required int openComplaintsCount,
    required List<ComplaintModel> complaints,
  }) {
    final s = AppStrings(language);
    final msg = userMessage.toLowerCase();

    if (_containsAny(msg, ['due', 'maintenance', 'bill', 'pay', 'account', 'fee', 'बकाया', 'थकित', 'મેન્ટેનન્સ', 'பராமரிப்பு', 'మెయింటెనెన్స్', 'ನಿರ್ವಹಣಾ', 'রক্ষণাবেক্ষণ'])) {
      final amountText = 'Rs. ${pendingMaintenanceTotal.toStringAsFixed(0)}';
      if (pendingMaintenanceTotal > 0) {
        return AiChatReply(
          text:
              '${s.hello} $residentName ($flatNumber): ${s.tr('maintenance_due')} = $amountText.',
          suggestedActionLabel: s.tr('pay_now'),
          suggestedRouteKey: 'accounts',
        );
      }
      return AiChatReply(
        text: '${s.hello} $residentName ($flatNumber): ${s.tr('all_clear')}',
        suggestedActionLabel: s.tr('view_ledger'),
        suggestedRouteKey: 'accounts',
      );
    }

    if (_containsAny(msg, ['complaint', 'leak', 'lift', 'issue', 'ticket', 'status', 'शिकायत', 'तक्रार', 'ફરિયાદ', 'புகார்', 'ఫిర్యాదు', 'ದೂರು', 'অভিযোগ'])) {
      final latest = complaints.isNotEmpty ? complaints.first : null;
      final latestInfo = latest != null
          ? '${latest.id}: "${latest.title}" (${s.statusLabel(latest.status)} • ${s.priorityLabel(latest.priority)})'
          : s.tr('no_complaints');
      return AiChatReply(
        text: '${s.tr('open_tickets')}: $openComplaintsCount\n$latestInfo',
        suggestedActionLabel: s.tr('tab_complaints'),
        suggestedRouteKey: 'complaints',
      );
    }

    if (_containsAny(msg, ['agm', 'mom', 'meeting', 'document', 'notice', 'event', 'solar', 'एजीएम', 'एमओएम', 'દસ્તાવેજ', 'ஆவண', 'పత్రాల', 'ದಾಖಲೆ', 'নথি'])) {
      return AiChatReply(
        text:
            '${s.tr('srv_agm')}: 20 Dec, 10:30 AM • ${s.tr('srv_mom')} & ${s.tr('srv_ai_search')}.',
        suggestedActionLabel: s.tr('ai_doc_search'),
        suggestedRouteKey: 'ai_search',
      );
    }

    if (_containsAny(msg, ['park', 'car', 'bike', 'rfid', 'ev', 'visitor', 'पार्किंग', 'પાર્કિંગ', 'பார்க்கிங்', 'పార్కింగ్', 'ಪಾರ್ಕಿಂಗ್', 'পার্কিং'])) {
      return AiChatReply(
        text:
            '$flatNumber • ${s.tr('parking_information')}: P1-A402 & ST-2W-12 (EV: Rs. 9.50/kWh).',
        suggestedActionLabel: s.tr('srv_parking'),
        suggestedRouteKey: 'parking',
      );
    }

    if (_containsAny(msg, ['maid', 'cook', 'worker', 'domestic', 'pass', 'driver', 'कामगार', 'ઘરેલુ', 'பணியாளர்', 'పనివారి', 'ಮನೆಕೆಲಸ', 'গৃহকর্মী'])) {
      return AiChatReply(
        text: '${s.tr('domestic_workers_passes')} • ${s.tr('verified_pass')}.',
        suggestedActionLabel: s.tr('dom_staff'),
        suggestedRouteKey: 'workers',
      );
    }

    if (_containsAny(msg, ['emergency', 'police', 'fire', 'ambulance', 'guard', 'help', 'आपातकालीन', 'आपत्कालीन', 'ઇમરજન્સી', 'அவசர', 'అత్యవసర', 'ತುರ್ತು', 'জরুরি'])) {
      return AiChatReply(
        text:
            '${s.tr('emergency_contacts')}: +91 22 2774 0100 | 112 | 101 | 108',
        suggestedActionLabel: s.tr('emergency_contacts'),
        suggestedRouteKey: 'emergency',
      );
    }

    if (_containsAny(msg, ['rent', 'sell', 'flat', 'buy', 'property'])) {
      return AiChatReply(
        text: '${s.tr('flat_selling_rental')}: A-704 (Rs. 1.25 Cr), B-502 (Rs. 44,000).',
        suggestedActionLabel: s.tr('srv_properties'),
        suggestedRouteKey: 'properties',
      );
    }

    return AiChatReply(
      text: '${s.hello} $residentName! ${s.tr('ask_ai_sub')}',
    );
  }

  static bool _containsAny(String source, List<String> terms) {
    return terms.any(source.contains);
  }
}
