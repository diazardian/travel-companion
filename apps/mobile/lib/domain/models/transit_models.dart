class RoutePoint {
  final double lat;
  final double lng;

  const RoutePoint({required this.lat, required this.lng});

  factory RoutePoint.fromJson(Map<String, dynamic> json) => RoutePoint(
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );
}

class RouteWaypoint {
  final String name;
  final double lat;
  final double lng;
  final String kind; // origin | station | destination
  final int stepOrder;

  const RouteWaypoint({
    required this.name,
    required this.lat,
    required this.lng,
    required this.kind,
    required this.stepOrder,
  });

  factory RouteWaypoint.fromJson(Map<String, dynamic> json) => RouteWaypoint(
        name: json['name'] as String? ?? '',
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        kind: json['kind'] as String? ?? 'station',
        stepOrder: (json['stepOrder'] as num?)?.toInt() ?? 1,
      );
}

class TransitStep {
  final int order;
  final String mode;
  final String lineName;
  final String lineColorHex;
  final String instruction;
  final String? platformHint;
  final String? trainTypeWarning;
  final String? exitGate;
  final int durationMin;
  final double fareLocal;
  final double? lat;
  final double? lng;

  const TransitStep({
    required this.order,
    required this.mode,
    required this.lineName,
    required this.lineColorHex,
    required this.instruction,
    this.platformHint,
    this.trainTypeWarning,
    this.exitGate,
    required this.durationMin,
    required this.fareLocal,
    this.lat,
    this.lng,
  });

  factory TransitStep.fromJson(Map<String, dynamic> json) {
    return TransitStep(
      order: (json['order'] as num?)?.toInt() ?? 1,
      mode: json['mode'] as String? ?? 'rail',
      lineName: json['lineName'] as String? ?? '',
      lineColorHex: json['lineColorHex'] as String? ?? '#1D5B9E',
      instruction: json['instruction'] as String? ?? '',
      platformHint: json['platformHint'] as String?,
      trainTypeWarning: json['trainTypeWarning'] as String?,
      exitGate: json['exitGate'] as String?,
      durationMin: (json['durationMin'] as num?)?.toInt() ?? 0,
      fareLocal: (json['fareLocal'] as num?)?.toDouble() ?? 0,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }
}

class TransitGuide {
  final String decoderMode;
  final String countryCode;
  final String city;
  final String title;
  final String operatorName;
  final String lineColorHex;
  final int totalDurationMin;
  final double totalFareLocal;
  final String currencyLocal;
  final double? totalFareHome;
  final String homeCurrency;
  final String icCardTip;
  final String passSuggestion;
  final List<TransitStep> steps;
  final List<RoutePoint> routePoints;
  final List<RouteWaypoint> waypoints;
  final String sourceUrl;

  const TransitGuide({
    required this.decoderMode,
    required this.countryCode,
    required this.city,
    required this.title,
    required this.operatorName,
    required this.lineColorHex,
    required this.totalDurationMin,
    required this.totalFareLocal,
    required this.currencyLocal,
    this.totalFareHome,
    required this.homeCurrency,
    required this.icCardTip,
    required this.passSuggestion,
    required this.steps,
    this.routePoints = const [],
    this.waypoints = const [],
    required this.sourceUrl,
  });

  factory TransitGuide.fromJson(Map<String, dynamic> json) {
    return TransitGuide(
      decoderMode: json['decoderMode'] as String? ?? 'curated_corridor',
      countryCode: json['countryCode'] as String? ?? 'ID',
      city: json['city'] as String? ?? '',
      title: json['title'] as String? ?? '',
      operatorName: json['operatorName'] as String? ?? '',
      lineColorHex: json['lineColorHex'] as String? ?? '#1D5B9E',
      totalDurationMin: (json['totalDurationMin'] as num?)?.toInt() ?? 0,
      totalFareLocal: (json['totalFareLocal'] as num?)?.toDouble() ?? 0,
      currencyLocal: json['currencyLocal'] as String? ?? 'USD',
      totalFareHome: (json['totalFareHome'] as num?)?.toDouble(),
      homeCurrency: json['homeCurrency'] as String? ?? 'IDR',
      icCardTip: json['icCardTip'] as String? ?? '',
      passSuggestion: json['passSuggestion'] as String? ?? '',
      steps: (json['steps'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TransitStep.fromJson)
          .toList(),
      routePoints: (json['routePoints'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(RoutePoint.fromJson)
          .toList(),
      waypoints: (json['waypoints'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(RouteWaypoint.fromJson)
          .toList(),
      sourceUrl: json['sourceUrl'] as String? ?? '',
    );
  }
}
