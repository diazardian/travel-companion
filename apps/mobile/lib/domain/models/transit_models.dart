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
  });

  factory TransitStep.fromJson(Map<String, dynamic> json) {
    return TransitStep(
      order: (json['order'] as num?)?.toInt() ?? 1,
      mode: json['mode'] as String? ?? 'rail',
      lineName: json['lineName'] as String? ?? '',
      lineColorHex: json['lineColorHex'] as String? ?? '#3A86C8',
      instruction: json['instruction'] as String? ?? '',
      platformHint: json['platformHint'] as String?,
      trainTypeWarning: json['trainTypeWarning'] as String?,
      exitGate: json['exitGate'] as String?,
      durationMin: (json['durationMin'] as num?)?.toInt() ?? 0,
      fareLocal: (json['fareLocal'] as num?)?.toDouble() ?? 0,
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
    required this.sourceUrl,
  });

  factory TransitGuide.fromJson(Map<String, dynamic> json) {
    return TransitGuide(
      decoderMode: json['decoderMode'] as String? ?? 'curated_corridor',
      countryCode: json['countryCode'] as String? ?? 'JP',
      city: json['city'] as String? ?? '',
      title: json['title'] as String? ?? '',
      operatorName: json['operatorName'] as String? ?? '',
      lineColorHex: json['lineColorHex'] as String? ?? '#3A86C8',
      totalDurationMin: (json['totalDurationMin'] as num?)?.toInt() ?? 0,
      totalFareLocal: (json['totalFareLocal'] as num?)?.toDouble() ?? 0,
      currencyLocal: json['currencyLocal'] as String? ?? 'JPY',
      totalFareHome: (json['totalFareHome'] as num?)?.toDouble(),
      homeCurrency: json['homeCurrency'] as String? ?? 'IDR',
      icCardTip: json['icCardTip'] as String? ?? '',
      passSuggestion: json['passSuggestion'] as String? ?? '',
      steps: (json['steps'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TransitStep.fromJson)
          .toList(),
      sourceUrl: json['sourceUrl'] as String? ?? '',
    );
  }
}
