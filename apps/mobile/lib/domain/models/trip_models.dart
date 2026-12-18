class StayAnchor {
  final String id;
  final String tripId;
  final String name;
  final String? address;
  final String stayType;
  final double? nightlyPriceLocal;
  final String currencyLocal;
  final double lat;
  final double lng;

  const StayAnchor({
    required this.id,
    required this.tripId,
    required this.name,
    this.address,
    required this.stayType,
    this.nightlyPriceLocal,
    required this.currencyLocal,
    required this.lat,
    required this.lng,
  });

  factory StayAnchor.fromJson(Map<String, dynamic> json) {
    return StayAnchor(
      id: json['id'] as String? ?? 'anchor-1',
      tripId: json['tripId'] as String? ?? 'trip-1',
      name: json['name'] as String? ?? 'Homestay',
      address: json['address'] as String?,
      stayType: json['stayType'] as String? ?? 'homestay',
      nightlyPriceLocal: _parseDoubleOrNull(json['nightlyPriceLocal']),
      currencyLocal: (json['currencyLocal'] as String? ?? 'JPY').toUpperCase(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }
}

class TravelTrip {
  final String id;
  final String title;
  final String destinationCountryCode;
  final String destinationCity;
  final String localCurrency;
  final DateTime startDate;
  final DateTime endDate;
  final double totalBudgetHome;

  const TravelTrip({
    required this.id,
    required this.title,
    required this.destinationCountryCode,
    required this.destinationCity,
    required this.localCurrency,
    required this.startDate,
    required this.endDate,
    required this.totalBudgetHome,
  });

  factory TravelTrip.fromJson(Map<String, dynamic> json) {
    return TravelTrip(
      id: json['id'] as String? ?? 'trip-1',
      title: json['title'] as String? ?? 'Travel Trip',
      destinationCountryCode:
          (json['destinationCountryCode'] as String? ?? 'JP').toUpperCase(),
      destinationCity: json['destinationCity'] as String? ?? 'Kyoto',
      localCurrency: (json['localCurrency'] as String? ?? 'JPY').toUpperCase(),
      startDate: DateTime.tryParse(json['startDate'] as String? ?? '') ?? DateTime.now(),
      endDate: DateTime.tryParse(json['endDate'] as String? ?? '') ??
          DateTime.now().add(const Duration(days: 6)),
      totalBudgetHome: _parseDoubleOrNull(json['totalBudgetHome']) ?? 12000000,
    );
  }
}

class BudgetStay {
  final String id;
  final String countryCode;
  final String city;
  final String name;
  final String stayType;
  final String neighborhood;
  final double? rating;
  final double? nightlyPriceLocal;
  final String currencyLocal;
  final double? nightlyPriceHome;
  final String homeCurrency;
  final double lat;
  final double lng;
  final int? distanceFromAnchorMeters;
  final List<String> amenities;
  final String summary;
  final String imageUrl;
  final String bookingUrl;
  final String source;

  const BudgetStay({
    required this.id,
    required this.countryCode,
    required this.city,
    required this.name,
    required this.stayType,
    required this.neighborhood,
    required this.rating,
    this.nightlyPriceLocal,
    required this.currencyLocal,
    this.nightlyPriceHome,
    required this.homeCurrency,
    required this.lat,
    required this.lng,
    this.distanceFromAnchorMeters,
    required this.amenities,
    required this.summary,
    required this.imageUrl,
    required this.bookingUrl,
    required this.source,
  });

  factory BudgetStay.fromJson(Map<String, dynamic> json) {
    return BudgetStay(
      id: json['id'] as String,
      countryCode: (json['countryCode'] as String? ?? 'JP').toUpperCase(),
      city: json['city'] as String? ?? '',
      name: json['name'] as String? ?? '',
      stayType: json['stayType'] as String? ?? 'homestay',
      neighborhood: json['neighborhood'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble(),
      nightlyPriceLocal: _parseDoubleOrNull(json['nightlyPriceLocal']),
      currencyLocal: (json['currencyLocal'] as String? ?? 'JPY').toUpperCase(),
      nightlyPriceHome: _parseDoubleOrNull(json['nightlyPriceHome']),
      homeCurrency: (json['homeCurrency'] as String? ?? 'IDR').toUpperCase(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      distanceFromAnchorMeters: (json['distanceFromAnchorMeters'] as num?)?.toInt(),
      amenities: (json['amenities'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      summary: json['summary'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      bookingUrl: json['bookingUrl'] as String? ?? '',
      source: json['source'] as String? ?? 'curated',
    );
  }
}

double? _parseDoubleOrNull(Object? raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw);
  return null;
}
