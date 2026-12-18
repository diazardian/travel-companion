class LiveCurrencyRate {
  final String base;
  final String target;
  final double rate;
  final String provider;
  final String fetchedAt;
  final bool isCached;
  final bool isStaleFallback;

  const LiveCurrencyRate({
    required this.base,
    required this.target,
    required this.rate,
    required this.provider,
    required this.fetchedAt,
    this.isCached = false,
    this.isStaleFallback = false,
  });

  factory LiveCurrencyRate.fromJson(Map<String, dynamic> json) {
    return LiveCurrencyRate(
      base: (json['base'] as String? ?? 'JPY').toUpperCase(),
      target: (json['target'] as String? ?? 'IDR').toUpperCase(),
      rate: (json['rate'] as num?)?.toDouble() ?? 1,
      provider: json['provider'] as String? ?? 'offline',
      fetchedAt: json['fetchedAt'] as String? ?? DateTime.now().toIso8601String(),
      isCached: json['isCached'] as bool? ?? false,
      isStaleFallback: json['isStaleFallback'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'base': base,
        'target': target,
        'rate': rate,
        'provider': provider,
        'fetchedAt': fetchedAt,
        'isCached': isCached,
        'isStaleFallback': isStaleFallback,
      };
}

class TravelExpense {
  final String id;
  final String category;
  final String title;
  final double amountLocal;
  final String currencyLocal;
  final double exchangeRateToHome;
  final double amountHome;
  final DateTime spentAt;
  final bool pendingSync;

  const TravelExpense({
    required this.id,
    required this.category,
    required this.title,
    required this.amountLocal,
    required this.currencyLocal,
    required this.exchangeRateToHome,
    required this.amountHome,
    required this.spentAt,
    this.pendingSync = false,
  });

  factory TravelExpense.fromJson(Map<String, dynamic> json) {
    return TravelExpense(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      category: json['category'] as String? ?? 'other',
      title: json['title'] as String? ?? '',
      amountLocal: (json['amountLocal'] as num?)?.toDouble() ?? 0,
      currencyLocal: (json['currencyLocal'] as String? ?? 'JPY').toUpperCase(),
      exchangeRateToHome: (json['exchangeRateToHome'] as num?)?.toDouble() ?? 1,
      amountHome: (json['amountHome'] as num?)?.toDouble() ?? 0,
      spentAt: DateTime.tryParse(json['spentAt'] as String? ?? '') ?? DateTime.now(),
      pendingSync: json['pendingSync'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'title': title,
        'amountLocal': amountLocal,
        'currencyLocal': currencyLocal,
        'exchangeRateToHome': exchangeRateToHome,
        'amountHome': amountHome,
        'spentAt': spentAt.toIso8601String(),
        'pendingSync': pendingSync,
      };
}

class FinancialSuggestion {
  final String code;
  final String severity;
  final String title;
  final String detail;
  final double? estimatedSavingHome;

  const FinancialSuggestion({
    required this.code,
    required this.severity,
    required this.title,
    required this.detail,
    this.estimatedSavingHome,
  });

  factory FinancialSuggestion.fromJson(Map<String, dynamic> json) {
    return FinancialSuggestion(
      code: json['code'] as String? ?? 'INFO',
      severity: json['severity'] as String? ?? 'info',
      title: json['title'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      estimatedSavingHome: (json['estimatedSavingHome'] as num?)?.toDouble(),
    );
  }
}

class BudgetSummary {
  final String homeCurrency;
  final String localCurrency;
  final double exchangeRateLocalToHome;
  final double totalBudgetHome;
  final double totalSpentHome;
  final double totalSpentLocal;
  final double remainingBudgetHome;
  final double remainingBudgetLocal;
  final int totalDays;
  final int elapsedDays;
  final int remainingDays;
  final double safeDailyBudgetHome;
  final double safeDailyBudgetLocal;
  final String paceStatus;
  final List<FinancialSuggestion> suggestions;

  const BudgetSummary({
    required this.homeCurrency,
    required this.localCurrency,
    required this.exchangeRateLocalToHome,
    required this.totalBudgetHome,
    required this.totalSpentHome,
    required this.totalSpentLocal,
    required this.remainingBudgetHome,
    required this.remainingBudgetLocal,
    required this.totalDays,
    required this.elapsedDays,
    required this.remainingDays,
    required this.safeDailyBudgetHome,
    required this.safeDailyBudgetLocal,
    required this.paceStatus,
    required this.suggestions,
  });

  factory BudgetSummary.fromJson(Map<String, dynamic> json) {
    return BudgetSummary(
      homeCurrency: json['homeCurrency'] as String? ?? 'IDR',
      localCurrency: json['localCurrency'] as String? ?? 'JPY',
      exchangeRateLocalToHome:
          (json['exchangeRateLocalToHome'] as num?)?.toDouble() ?? 105,
      totalBudgetHome: (json['totalBudgetHome'] as num?)?.toDouble() ?? 0,
      totalSpentHome: (json['totalSpentHome'] as num?)?.toDouble() ?? 0,
      totalSpentLocal: (json['totalSpentLocal'] as num?)?.toDouble() ?? 0,
      remainingBudgetHome: (json['remainingBudgetHome'] as num?)?.toDouble() ?? 0,
      remainingBudgetLocal: (json['remainingBudgetLocal'] as num?)?.toDouble() ?? 0,
      totalDays: (json['totalDays'] as num?)?.toInt() ?? 1,
      elapsedDays: (json['elapsedDays'] as num?)?.toInt() ?? 1,
      remainingDays: (json['remainingDays'] as num?)?.toInt() ?? 1,
      safeDailyBudgetHome: (json['safeDailyBudgetHome'] as num?)?.toDouble() ?? 0,
      safeDailyBudgetLocal: (json['safeDailyBudgetLocal'] as num?)?.toDouble() ?? 0,
      paceStatus: json['paceStatus'] as String? ?? 'on_track',
      suggestions: (json['suggestions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FinancialSuggestion.fromJson)
          .toList(),
    );
  }
}
