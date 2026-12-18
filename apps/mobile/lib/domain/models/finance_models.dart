class CurrencyInfo {
  final String code;
  final String symbol;
  final String nameEn;
  final String nameId;

  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.nameEn,
    required this.nameId,
  });

  String label(bool isEn) => isEn ? nameEn : nameId;

  static const List<CurrencyInfo> catalog = [
    CurrencyInfo(code: 'IDR', symbol: 'Rp', nameEn: 'Indonesian Rupiah', nameId: 'Rupiah Indonesia'),
    CurrencyInfo(code: 'USD', symbol: '\$', nameEn: 'US Dollar', nameId: 'Dolar AS'),
    CurrencyInfo(code: 'SGD', symbol: 'S\$', nameEn: 'Singapore Dollar', nameId: 'Dolar Singapura'),
    CurrencyInfo(code: 'MYR', symbol: 'RM', nameEn: 'Malaysian Ringgit', nameId: 'Ringgit Malaysia'),
    CurrencyInfo(code: 'JPY', symbol: '¥', nameEn: 'Japanese Yen', nameId: 'Yen Jepang'),
    CurrencyInfo(code: 'THB', symbol: '฿', nameEn: 'Thai Baht', nameId: 'Baht Thailand'),
    CurrencyInfo(code: 'KRW', symbol: '₩', nameEn: 'South Korean Won', nameId: 'Won Korea'),
    CurrencyInfo(code: 'EUR', symbol: '€', nameEn: 'Euro', nameId: 'Euro'),
    CurrencyInfo(code: 'GBP', symbol: '£', nameEn: 'British Pound', nameId: 'Poundsterling'),
    CurrencyInfo(code: 'AUD', symbol: 'A\$', nameEn: 'Australian Dollar', nameId: 'Dolar Australia'),
    CurrencyInfo(code: 'VND', symbol: '₫', nameEn: 'Vietnamese Dong', nameId: 'Dong Vietnam'),
    CurrencyInfo(code: 'PHP', symbol: '₱', nameEn: 'Philippine Peso', nameId: 'Peso Filipina'),
    CurrencyInfo(code: 'CNY', symbol: '¥', nameEn: 'Chinese Yuan', nameId: 'Yuan Tiongkok'),
    CurrencyInfo(code: 'HKD', symbol: 'HK\$', nameEn: 'Hong Kong Dollar', nameId: 'Dolar Hong Kong'),
    CurrencyInfo(code: 'TWD', symbol: 'NT\$', nameEn: 'New Taiwan Dollar', nameId: 'Dolar Taiwan'),
    CurrencyInfo(code: 'CHF', symbol: 'CHF', nameEn: 'Swiss Franc', nameId: 'Franc Swiss'),
    CurrencyInfo(code: 'AED', symbol: 'AED', nameEn: 'UAE Dirham', nameId: 'Dirham UEA'),
    CurrencyInfo(code: 'SAR', symbol: 'SAR', nameEn: 'Saudi Riyal', nameId: 'Riyal Saudi'),
    CurrencyInfo(code: 'CAD', symbol: 'C\$', nameEn: 'Canadian Dollar', nameId: 'Dolar Kanada'),
    CurrencyInfo(code: 'TRY', symbol: '₺', nameEn: 'Turkish Lira', nameId: 'Lira Turki'),
  ];

  static CurrencyInfo of(String code) {
    final upper = code.toUpperCase();
    return catalog.firstWhere(
      (c) => c.code == upper,
      orElse: () => CurrencyInfo(
        code: upper,
        symbol: upper,
        nameEn: upper,
        nameId: upper,
      ),
    );
  }
}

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
      base: (json['base'] as String? ?? 'USD').toUpperCase(),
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

class MultiCurrencyRates {
  final String base;
  final Map<String, double> rates;
  final String provider;
  final String fetchedAt;
  final bool isCached;
  final bool isStaleFallback;

  const MultiCurrencyRates({
    required this.base,
    required this.rates,
    required this.provider,
    required this.fetchedAt,
    this.isCached = false,
    this.isStaleFallback = false,
  });

  factory MultiCurrencyRates.fromJson(Map<String, dynamic> json) {
    final raw = json['rates'] as Map<String, dynamic>? ?? {};
    final parsed = <String, double>{};
    for (final entry in raw.entries) {
      final val = (entry.value as num?)?.toDouble();
      if (val != null && val > 0) {
        parsed[entry.key.toUpperCase()] = val;
      }
    }
    return MultiCurrencyRates(
      base: (json['base'] as String? ?? 'IDR').toUpperCase(),
      rates: parsed,
      provider: json['provider'] as String? ?? 'live',
      fetchedAt: json['fetchedAt'] as String? ?? DateTime.now().toIso8601String(),
      isCached: json['isCached'] as bool? ?? false,
      isStaleFallback: json['isStaleFallback'] as bool? ?? false,
    );
  }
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
      id: json['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      category: json['category'] as String? ?? 'other',
      title: json['title'] as String? ?? '',
      amountLocal: (json['amountLocal'] as num?)?.toDouble() ?? 0,
      currencyLocal: (json['currencyLocal'] as String? ?? 'USD').toUpperCase(),
      exchangeRateToHome:
          (json['exchangeRateToHome'] as num?)?.toDouble() ?? 1,
      amountHome: (json['amountHome'] as num?)?.toDouble() ?? 0,
      spentAt:
          DateTime.tryParse(json['spentAt'] as String? ?? '') ?? DateTime.now(),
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
      localCurrency: json['localCurrency'] as String? ?? 'USD',
      exchangeRateLocalToHome:
          (json['exchangeRateLocalToHome'] as num?)?.toDouble() ?? 1,
      totalBudgetHome: (json['totalBudgetHome'] as num?)?.toDouble() ?? 0,
      totalSpentHome: (json['totalSpentHome'] as num?)?.toDouble() ?? 0,
      totalSpentLocal: (json['totalSpentLocal'] as num?)?.toDouble() ?? 0,
      remainingBudgetHome:
          (json['remainingBudgetHome'] as num?)?.toDouble() ?? 0,
      remainingBudgetLocal:
          (json['remainingBudgetLocal'] as num?)?.toDouble() ?? 0,
      totalDays: (json['totalDays'] as num?)?.toInt() ?? 1,
      elapsedDays: (json['elapsedDays'] as num?)?.toInt() ?? 1,
      remainingDays: (json['remainingDays'] as num?)?.toInt() ?? 1,
      safeDailyBudgetHome:
          (json['safeDailyBudgetHome'] as num?)?.toDouble() ?? 0,
      safeDailyBudgetLocal:
          (json['safeDailyBudgetLocal'] as num?)?.toDouble() ?? 0,
      paceStatus: json['paceStatus'] as String? ?? 'on_track',
      suggestions: (json['suggestions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FinancialSuggestion.fromJson)
          .toList(),
    );
  }
}
