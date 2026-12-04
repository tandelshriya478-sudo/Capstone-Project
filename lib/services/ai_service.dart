import '../core/constants/app_constants.dart';
import '../models/complaint_model.dart';
import '../models/document_model.dart';

class AiDocumentMatch {
  final SocietyDocumentModel document;
  final double relevanceScore; // 0.0 to 1.0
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

/// Simulated AI/ML Service.
///
/// Future integration note:
/// Replace these deterministic frontend heuristics with HTTP calls to the
/// Python (Scikit-learn / NLTK / TF-IDF / RAG) backend endpoints declared in
/// [AppConstants].
class AiService {
  AiService._();

  /// Predicts complaint category and priority from title + description.
  /// Mirrors a future Scikit-learn text classifier endpoint.
  static ({ComplaintCategory category, ComplaintPriority priority, double confidence})
      predictComplaintMetadata(String title, String description) {
    final text = '$title $description'.toLowerCase();

    ComplaintCategory category = ComplaintCategory.housekeeping;
    if (_containsAny(text, ['water', 'leak', 'pipe', 'tap', 'drain', 'seepage', 'plumb'])) {
      category = ComplaintCategory.plumbing;
    } else if (_containsAny(text, ['light', 'power', 'electric', 'wire', 'bulb', 'short', 'flicker'])) {
      category = ComplaintCategory.electrical;
    } else if (_containsAny(text, ['lift', 'elevator', 'button', 'stuck', 'lobby'])) {
      category = ComplaintCategory.lift;
    } else if (_containsAny(text, ['park', 'car', 'bike', 'vehicle', 'slot', 'ev'])) {
      category = ComplaintCategory.parking;
    } else if (_containsAny(text, ['guard', 'gate', 'cctv', 'security', 'visitor', 'theft'])) {
      category = ComplaintCategory.security;
    } else if (_containsAny(text, ['noise', 'loud', 'drill', 'music', 'party'])) {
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

  /// Simulated TF-IDF / semantic keyword search across MOM, AGM, Event Letters & Circulars.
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
        final normalized = (score / (tokens.isEmpty ? 1 : tokens.length)).clamp(0.35, 0.99);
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

  /// Generates realistic SocietyAI Assistant replies using live dummy app context.
  static AiChatReply generateAssistantReply(
    String userMessage, {
    required String residentName,
    required String flatNumber,
    required double pendingMaintenanceTotal,
    required int openComplaintsCount,
    required List<ComplaintModel> complaints,
  }) {
    final msg = userMessage.toLowerCase();

    if (_containsAny(msg, ['due', 'maintenance', 'bill', 'pay', 'account', 'fee'])) {
      if (pendingMaintenanceTotal > 0) {
        return AiChatReply(
          text:
              'Hi $residentName, your flat $flatNumber currently has Rs. ${pendingMaintenanceTotal.toStringAsFixed(0)} in pending maintenance dues (December 2026). You can clear it in one tap from Accounts & Expenses.',
          suggestedActionLabel: 'Open Accounts & Pay',
          suggestedRouteKey: 'accounts',
        );
      }
      return AiChatReply(
        text:
            'Great news, $residentName! All maintenance dues for flat $flatNumber are paid up to date. You can view your receipts anytime in Accounts & Expenses.',
        suggestedActionLabel: 'View Receipts',
        suggestedRouteKey: 'accounts',
      );
    }

    if (_containsAny(msg, ['complaint', 'leak', 'lift', 'issue', 'ticket', 'status'])) {
      final latest = complaints.isNotEmpty ? complaints.first : null;
      final latestInfo = latest != null
          ? 'Latest ticket ${latest.id} ("${latest.title}") is currently "${latest.status.label}" with ${latest.priority.label} priority.'
          : 'You have no active tickets.';
      return AiChatReply(
        text:
            'There are currently $openComplaintsCount open complaints in the society. $latestInfo Would you like to register a new complaint or track existing ones?',
        suggestedActionLabel: 'Go to Complaints',
        suggestedRouteKey: 'complaints',
      );
    }

    if (_containsAny(msg, ['agm', 'mom', 'meeting', 'document', 'notice', 'event', 'solar'])) {
      return const AiChatReply(
        text:
            'The Annual General Meeting (AGM) is scheduled for Sunday, 20th December at 10:30 AM in the Society Clubhouse. I also indexed the Nov 2026 MOM, AGM Financial Pack, and Winter Cultural Fest Event Letter.',
        suggestedActionLabel: 'Search Documents with AI',
        suggestedRouteKey: 'ai_search',
      );
    }

    if (_containsAny(msg, ['park', 'car', 'bike', 'rfid', 'ev', 'visitor'])) {
      return AiChatReply(
        text:
            'For flat $flatNumber, your allotted slots are P1-A402 (4-Wheeler) and ST-2W-12 (2-Wheeler). Visitor cars are allowed in VIS-01 & VIS-02 via gate OTP, and EV charging tariff is Rs. 9.50/kWh.',
        suggestedActionLabel: 'View Parking Details',
        suggestedRouteKey: 'parking',
      );
    }

    if (_containsAny(msg, ['maid', 'cook', 'worker', 'domestic', 'pass', 'driver'])) {
      return const AiChatReply(
        text:
            'Every domestic worker needs a society QR Gate Pass. Lakshmi Bai (House Maid) and Raju Gupta (Car Cleaner) are verified for A-402. You can register new staff or view live entry logs in Domestic Workers.',
        suggestedActionLabel: 'Manage Domestic Workers',
        suggestedRouteKey: 'workers',
      );
    }

    if (_containsAny(msg, ['emergency', 'police', 'fire', 'ambulance', 'guard', 'help'])) {
      return const AiChatReply(
        text:
            'For urgent help: Main Gate Security Desk is +91 22 2774 0100 (Ext. 100), Police is 112, Fire is 101, and Ambulance is 108.',
        suggestedActionLabel: 'Open Emergency Contacts',
        suggestedRouteKey: 'emergency',
      );
    }

    if (_containsAny(msg, ['rent', 'sell', 'flat', 'buy', 'property'])) {
      return const AiChatReply(
        text:
            'There are active verified listings in Azure Heights—including a 2 BHK for sale in A-704 (Rs. 1.25 Cr) and a 3 BHK for rent in B-502 (Rs. 44,000/mo).',
        suggestedActionLabel: 'Browse Flat Listings',
        suggestedRouteKey: 'properties',
      );
    }

    return const AiChatReply(
      text:
          'I can help you check maintenance dues, register or track complaints, search MOM/AGM documents with AI, check parking allocations, verify domestic worker gate passes, or pull up emergency contacts. What would you like to check?',
    );
  }

  static bool _containsAny(String source, List<String> terms) {
    return terms.any(source.contains);
  }
}
