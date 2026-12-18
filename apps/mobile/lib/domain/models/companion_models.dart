import 'trip_models.dart';

class AiActionCard {
  final String type;
  final String title;
  final String subtitle;
  final String? badge;
  final double? estimatedSavingHome;
  final double? lat;
  final double? lng;
  final String? url;
  final List<ItineraryItem> itineraryItems;

  const AiActionCard({
    required this.type,
    required this.title,
    required this.subtitle,
    this.badge,
    this.estimatedSavingHome,
    this.lat,
    this.lng,
    this.url,
    this.itineraryItems = const [],
  });

  factory AiActionCard.fromJson(Map<String, dynamic> json) {
    return AiActionCard(
      type: json['type'] as String? ?? 'savings_tip',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      badge: json['badge'] as String?,
      estimatedSavingHome: (json['estimatedSavingHome'] as num?)?.toDouble(),
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      url: json['url'] as String?,
      itineraryItems: (json['itineraryItems'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ItineraryItem.fromJson)
          .toList(),
    );
  }
}

class CompanionMessage {
  final String id;
  final String role;
  final String content;
  final List<AiActionCard> actionCards;
  final String mode;
  final DateTime createdAt;

  const CompanionMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.actionCards,
    this.mode = 'grounded_fallback',
    required this.createdAt,
  });

  factory CompanionMessage.fromJson(
    Map<String, dynamic> json, {
    String mode = 'gemini',
  }) {
    return CompanionMessage(
      id: json['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      actionCards: (json['actionCards'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AiActionCard.fromJson)
          .toList(),
      mode: mode,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
