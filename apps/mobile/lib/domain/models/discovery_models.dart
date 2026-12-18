const nuiteeExperiencesEnabled = bool.fromEnvironment(
  'ENABLE_NUITEE_EXPERIENCES',
);

typedef HotelRateSearch = ({String checkin, String checkout, int adults});

class NearbyActivity {
  NearbyActivity.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String,
      description = json['description'] as String? ?? '',
      placeDetails = json['placeDetails'] as String? ?? '',
      price = (json['price'] as num?)?.toDouble(),
      currency = json['currency'] as String? ?? '',
      priceDescription = json['priceDescription'] as String? ?? '',
      rating = (json['rating'] as num?)?.toDouble(),
      distanceMeters = (json['distanceMeters'] as num?)?.toInt(),
      lat = (json['lat'] as num?)?.toDouble(),
      lng = (json['lng'] as num?)?.toDouble();

  final String title, description, placeDetails, currency, priceDescription;
  final double? price, rating, lat, lng;
  final int? distanceMeters;
}

class DiscoveryAirport {
  DiscoveryAirport.fromJson(Map<String, dynamic> json)
    : code = json['code'] as String,
      name = json['name'] as String,
      city = json['city'] as String,
      lat = (json['lat'] as num).toDouble(),
      lng = (json['lng'] as num).toDouble(),
      distanceMeters = (json['distanceMeters'] as num?)?.toInt();

  final String code, name, city;
  final double lat, lng;
  final int? distanceMeters;

  String get label => '$code · $name';
}

class FlightOption {
  FlightOption.fromJson(Map<String, dynamic> json)
    : origin = json['origin'] as String,
      destination = json['destination'] as String,
      airline = json['airline'] as String,
      departure = json['departure'] as String,
      arrival = json['arrival'] as String,
      price = (json['price'] as num).toDouble(),
      currency = json['currency'] as String,
      durationMinutes = (json['durationMinutes'] as num?)?.toInt(),
      stops = (json['stops'] as num).toInt();

  final String airline, origin, destination, departure, arrival, currency;
  final double price;
  final int? durationMinutes;
  final int stops;
}
