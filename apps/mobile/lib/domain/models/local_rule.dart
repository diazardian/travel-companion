class RuleSource {
  final String title;
  final String publisher;
  final String url;
  final String verifiedAt;

  const RuleSource({
    required this.title,
    required this.publisher,
    required this.url,
    required this.verifiedAt,
  });

  factory RuleSource.fromJson(Map<String, dynamic> json) {
    return RuleSource(
      title: json['title'] as String? ?? '',
      publisher: json['publisher'] as String? ?? '',
      url: json['url'] as String? ?? '',
      verifiedAt: json['verifiedAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'publisher': publisher,
        'url': url,
        'verifiedAt': verifiedAt,
      };
}

class LocalRule {
  final String id;
  final String countryCode;
  final String regionName;
  final String category;
  final String severity;
  final String title;
  final String dontSummary;
  final String doInstead;
  final double centerLat;
  final double centerLng;
  final int radiusMeters;
  final int? distanceMeters;
  final List<RuleSource> sources;

  const LocalRule({
    required this.id,
    required this.countryCode,
    required this.regionName,
    required this.category,
    required this.severity,
    required this.title,
    required this.dontSummary,
    required this.doInstead,
    required this.centerLat,
    required this.centerLng,
    required this.radiusMeters,
    this.distanceMeters,
    required this.sources,
  });

  factory LocalRule.fromJson(Map<String, dynamic> json) {
    return LocalRule(
      id: json['id'] as String,
      countryCode: (json['countryCode'] as String? ?? 'JP').toUpperCase(),
      regionName: json['regionName'] as String? ?? '',
      category: json['category'] as String? ?? 'taboo',
      severity: json['severity'] as String? ?? 'important',
      title: json['title'] as String? ?? '',
      dontSummary: json['dontSummary'] as String? ?? '',
      doInstead: json['doInstead'] as String? ?? '',
      centerLat: (json['centerLat'] as num?)?.toDouble() ?? 0,
      centerLng: (json['centerLng'] as num?)?.toDouble() ?? 0,
      radiusMeters: (json['radiusMeters'] as num?)?.toInt() ?? 30000,
      distanceMeters: (json['distanceMeters'] as num?)?.toInt(),
      sources: (json['sources'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(RuleSource.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'countryCode': countryCode,
        'regionName': regionName,
        'category': category,
        'severity': severity,
        'title': title,
        'dontSummary': dontSummary,
        'doInstead': doInstead,
        'centerLat': centerLat,
        'centerLng': centerLng,
        'radiusMeters': radiusMeters,
        'distanceMeters': distanceMeters,
        'sources': sources.map((s) => s.toJson()).toList(),
      };
}

class GeoRulesCheckResult {
  final String detectedCountryCode;
  final String detectedCity;
  final String detectedCurrency;
  final bool isOutsideHome;
  final List<LocalRule> rules;
  final bool fromOfflineCache;

  const GeoRulesCheckResult({
    required this.detectedCountryCode,
    required this.detectedCity,
    required this.detectedCurrency,
    required this.isOutsideHome,
    required this.rules,
    this.fromOfflineCache = false,
  });
}
