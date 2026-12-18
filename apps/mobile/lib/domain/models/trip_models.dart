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
      currencyLocal: (json['currencyLocal'] as String? ?? 'USD').toUpperCase(),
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
  final String mode; // 'planning' | 'travel'
  final int travelersCount;

  const TravelTrip({
    required this.id,
    required this.title,
    required this.destinationCountryCode,
    required this.destinationCity,
    required this.localCurrency,
    required this.startDate,
    required this.endDate,
    required this.totalBudgetHome,
    this.mode = 'planning',
    this.travelersCount = 1,
  });

  bool get isTravelMode => mode == 'travel';

  TravelTrip copyWith({
    String? id,
    String? title,
    String? destinationCountryCode,
    String? destinationCity,
    String? localCurrency,
    DateTime? startDate,
    DateTime? endDate,
    double? totalBudgetHome,
    String? mode,
    int? travelersCount,
  }) {
    return TravelTrip(
      id: id ?? this.id,
      title: title ?? this.title,
      destinationCountryCode:
          destinationCountryCode ?? this.destinationCountryCode,
      destinationCity: destinationCity ?? this.destinationCity,
      localCurrency: localCurrency ?? this.localCurrency,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalBudgetHome: totalBudgetHome ?? this.totalBudgetHome,
      mode: mode ?? this.mode,
      travelersCount: travelersCount ?? this.travelersCount,
    );
  }

  factory TravelTrip.fromJson(Map<String, dynamic> json) {
    return TravelTrip(
      id: json['id'] as String? ?? 'trip-1',
      title: json['title'] as String? ?? 'My Trip',
      destinationCountryCode:
          (json['destinationCountryCode'] as String? ?? 'ID').toUpperCase(),
      destinationCity: json['destinationCity'] as String? ?? 'Jakarta',
      localCurrency: (json['localCurrency'] as String? ?? 'IDR').toUpperCase(),
      startDate:
          DateTime.tryParse(json['startDate'] as String? ?? '') ?? DateTime.now(),
      endDate: DateTime.tryParse(json['endDate'] as String? ?? '') ??
          DateTime.now().add(const Duration(days: 5)),
      totalBudgetHome: _parseDoubleOrNull(json['totalBudgetHome']) ?? 12000000,
      mode: json['mode'] as String? ?? 'planning',
      travelersCount: (json['travelersCount'] as num?)?.toInt() ?? 1,
    );
  }
}

class ItineraryItem {
  final String id;
  final int dayNumber;
  final String? dateLabel;
  final String startTime;
  final String? endTime;
  final String title;
  final String category; // flight | stay | food | activity | transit | free
  final String? locationName;
  final double? lat;
  final double? lng;
  final double? estimatedCostLocal;
  final String currencyLocal;
  final String? notes;
  final bool isCompleted;

  const ItineraryItem({
    required this.id,
    required this.dayNumber,
    this.dateLabel,
    required this.startTime,
    this.endTime,
    required this.title,
    required this.category,
    this.locationName,
    this.lat,
    this.lng,
    this.estimatedCostLocal,
    required this.currencyLocal,
    this.notes,
    this.isCompleted = false,
  });

  ItineraryItem copyWith({
    bool? isCompleted,
    String? title,
    String? startTime,
    String? locationName,
    String? notes,
  }) {
    return ItineraryItem(
      id: id,
      dayNumber: dayNumber,
      dateLabel: dateLabel,
      startTime: startTime ?? this.startTime,
      endTime: endTime,
      title: title ?? this.title,
      category: category,
      locationName: locationName ?? this.locationName,
      lat: lat,
      lng: lng,
      estimatedCostLocal: estimatedCostLocal,
      currencyLocal: currencyLocal,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  factory ItineraryItem.fromJson(Map<String, dynamic> json) {
    return ItineraryItem(
      id: json['id'] as String? ??
          'itin-${DateTime.now().microsecondsSinceEpoch}',
      dayNumber: (json['dayNumber'] as num?)?.toInt() ?? 1,
      dateLabel: json['dateLabel'] as String?,
      startTime: json['startTime'] as String? ?? '09:00',
      endTime: json['endTime'] as String?,
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? 'activity',
      locationName: json['locationName'] as String?,
      lat: _parseDoubleOrNull(json['lat']),
      lng: _parseDoubleOrNull(json['lng']),
      estimatedCostLocal: _parseDoubleOrNull(json['estimatedCostLocal']),
      currencyLocal: (json['currencyLocal'] as String? ?? 'USD').toUpperCase(),
      notes: json['notes'] as String?,
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dayNumber': dayNumber,
        if (dateLabel != null) 'dateLabel': dateLabel,
        'startTime': startTime,
        if (endTime != null) 'endTime': endTime,
        'title': title,
        'category': category,
        if (locationName != null) 'locationName': locationName,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (estimatedCostLocal != null) 'estimatedCostLocal': estimatedCostLocal,
        'currencyLocal': currencyLocal,
        if (notes != null) 'notes': notes,
        'isCompleted': isCompleted,
      };
}

class TripBooking {
  final String id;
  final String bookingType; // 'flight' | 'hotel'
  final String title;
  final String? provider;
  final String? confirmationCode;
  final String? originCode;
  final String? destinationCode;
  final String? departureTime;
  final String? arrivalTime;
  final String? checkInDate;
  final String? checkOutDate;
  final String? address;
  final double? lat;
  final double? lng;
  final double? priceLocal;
  final String currencyLocal;
  final String? attachmentName;
  final bool isAnchor;

  const TripBooking({
    required this.id,
    required this.bookingType,
    required this.title,
    this.provider,
    this.confirmationCode,
    this.originCode,
    this.destinationCode,
    this.departureTime,
    this.arrivalTime,
    this.checkInDate,
    this.checkOutDate,
    this.address,
    this.lat,
    this.lng,
    this.priceLocal,
    required this.currencyLocal,
    this.attachmentName,
    this.isAnchor = false,
  });

  bool get isFlight => bookingType == 'flight';
  bool get isHotel => bookingType == 'hotel';

  factory TripBooking.fromJson(Map<String, dynamic> json) {
    return TripBooking(
      id: json['id'] as String? ??
          'bk-${DateTime.now().microsecondsSinceEpoch}',
      bookingType: json['bookingType'] as String? ?? 'flight',
      title: json['title'] as String? ?? '',
      provider: json['provider'] as String?,
      confirmationCode: json['confirmationCode'] as String?,
      originCode: json['originCode'] as String?,
      destinationCode: json['destinationCode'] as String?,
      departureTime: json['departureTime'] as String?,
      arrivalTime: json['arrivalTime'] as String?,
      checkInDate: json['checkInDate'] as String?,
      checkOutDate: json['checkOutDate'] as String?,
      address: json['address'] as String?,
      lat: _parseDoubleOrNull(json['lat']),
      lng: _parseDoubleOrNull(json['lng']),
      priceLocal: _parseDoubleOrNull(json['priceLocal']),
      currencyLocal: (json['currencyLocal'] as String? ?? 'USD').toUpperCase(),
      attachmentName: json['attachmentName'] as String?,
      isAnchor: json['isAnchor'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookingType': bookingType,
        'title': title,
        if (provider != null) 'provider': provider,
        if (confirmationCode != null) 'confirmationCode': confirmationCode,
        if (originCode != null) 'originCode': originCode,
        if (destinationCode != null) 'destinationCode': destinationCode,
        if (departureTime != null) 'departureTime': departureTime,
        if (arrivalTime != null) 'arrivalTime': arrivalTime,
        if (checkInDate != null) 'checkInDate': checkInDate,
        if (checkOutDate != null) 'checkOutDate': checkOutDate,
        if (address != null) 'address': address,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (priceLocal != null) 'priceLocal': priceLocal,
        'currencyLocal': currencyLocal,
        if (attachmentName != null) 'attachmentName': attachmentName,
        'isAnchor': isAnchor,
      };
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
      countryCode: (json['countryCode'] as String? ?? 'ID').toUpperCase(),
      city: json['city'] as String? ?? '',
      name: json['name'] as String? ?? '',
      stayType: json['stayType'] as String? ?? 'homestay',
      neighborhood: json['neighborhood'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble(),
      nightlyPriceLocal: _parseDoubleOrNull(json['nightlyPriceLocal']),
      currencyLocal: (json['currencyLocal'] as String? ?? 'USD').toUpperCase(),
      nightlyPriceHome: _parseDoubleOrNull(json['nightlyPriceHome']),
      homeCurrency: (json['homeCurrency'] as String? ?? 'IDR').toUpperCase(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      distanceFromAnchorMeters:
          (json['distanceFromAnchorMeters'] as num?)?.toInt(),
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
