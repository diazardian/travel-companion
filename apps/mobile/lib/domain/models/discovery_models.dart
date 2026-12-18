const nuiteeExperiencesEnabled = bool.fromEnvironment(
  'ENABLE_NUITEE_EXPERIENCES',
);

typedef HotelRateSearch = ({String checkin, String checkout, int adults});

class NearbyActivity {
  NearbyActivity({
    required this.id,
    required this.title,
    this.description = '',
    this.placeDetails = '',
    this.price,
    this.currency = '',
    this.priceDescription = '',
    this.rating,
    this.distanceMeters,
    this.lat,
    this.lng,
    this.category = 'attraction',
    this.source = 'osm',
    this.imageUrl = '',
  });

  NearbyActivity.fromJson(Map<String, dynamic> json)
      : id = '${json['id'] ?? json['title'] ?? 'act'}',
        title = json['title'] as String? ?? '',
        description = json['description'] as String? ?? '',
        placeDetails = json['placeDetails'] as String? ?? '',
        price = (json['price'] as num?)?.toDouble(),
        currency = json['currency'] as String? ?? '',
        priceDescription = json['priceDescription'] as String? ?? '',
        rating = (json['rating'] as num?)?.toDouble(),
        distanceMeters = (json['distanceMeters'] as num?)?.toInt(),
        lat = (json['lat'] as num?)?.toDouble(),
        lng = (json['lng'] as num?)?.toDouble(),
        category = json['category'] as String? ?? 'attraction',
        source = json['source'] as String? ?? 'nuitee',
        imageUrl = json['imageUrl'] as String? ?? '';

  final String id,
      title,
      description,
      placeDetails,
      currency,
      priceDescription,
      category,
      source,
      imageUrl;
  final double? price, rating, lat, lng;
  final int? distanceMeters;
}

class DiscoveryAirport {
  const DiscoveryAirport({
    required this.code,
    required this.name,
    required this.city,
    required this.lat,
    required this.lng,
    this.distanceMeters,
  });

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

  static const List<DiscoveryAirport> popularCatalog = [
    DiscoveryAirport(code: 'CGK', name: 'Soekarno-Hatta International', city: 'Jakarta', lat: -6.1256, lng: 106.6559),
    DiscoveryAirport(code: 'DPS', name: 'I Gusti Ngurah Rai International', city: 'Bali', lat: -8.7482, lng: 115.1672),
    DiscoveryAirport(code: 'SUB', name: 'Juanda International', city: 'Surabaya', lat: -7.3798, lng: 112.7869),
    DiscoveryAirport(code: 'SIN', name: 'Singapore Changi Airport', city: 'Singapore', lat: 1.3644, lng: 103.9915),
    DiscoveryAirport(code: 'KUL', name: 'Kuala Lumpur International', city: 'Kuala Lumpur', lat: 2.7456, lng: 101.7072),
    DiscoveryAirport(code: 'BKK', name: 'Suvarnabhumi Airport', city: 'Bangkok', lat: 13.6900, lng: 100.7501),
    DiscoveryAirport(code: 'HND', name: 'Tokyo Haneda Airport', city: 'Tokyo', lat: 35.5494, lng: 139.7798),
    DiscoveryAirport(code: 'NRT', name: 'Narita International', city: 'Tokyo', lat: 35.7720, lng: 140.3929),
    DiscoveryAirport(code: 'KIX', name: 'Kansai International', city: 'Osaka / Kyoto', lat: 34.4347, lng: 135.2441),
    DiscoveryAirport(code: 'ICN', name: 'Incheon International', city: 'Seoul', lat: 37.4602, lng: 126.4407),
    DiscoveryAirport(code: 'SGN', name: 'Tan Son Nhat International', city: 'Ho Chi Minh City', lat: 10.8188, lng: 106.6519),
    DiscoveryAirport(code: 'HKG', name: 'Hong Kong International', city: 'Hong Kong', lat: 22.3080, lng: 113.9185),
    DiscoveryAirport(code: 'DXB', name: 'Dubai International', city: 'Dubai', lat: 25.2532, lng: 55.3657),
    DiscoveryAirport(code: 'SYD', name: 'Sydney Kingsford Smith', city: 'Sydney', lat: -33.9399, lng: 151.1753),
    DiscoveryAirport(code: 'LHR', name: 'London Heathrow', city: 'London', lat: 51.4700, lng: -0.4543),
    DiscoveryAirport(code: 'CDG', name: 'Paris Charles de Gaulle', city: 'Paris', lat: 49.0097, lng: 2.5479),
  ];
}

class FlightOption {
  const FlightOption({
    required this.origin,
    required this.destination,
    required this.airline,
    required this.departure,
    required this.arrival,
    required this.price,
    required this.currency,
    this.durationMinutes,
    required this.stops,
  });

  FlightOption.fromJson(Map<String, dynamic> json)
      : origin = json['origin'] as String,
        destination = json['destination'] as String,
        airline = json['airline'] as String? ?? 'Airline',
        departure = json['departure'] as String? ?? '',
        arrival = json['arrival'] as String? ?? '',
        price = (json['price'] as num).toDouble(),
        currency = json['currency'] as String? ?? 'IDR',
        durationMinutes = (json['durationMinutes'] as num?)?.toInt(),
        stops = (json['stops'] as num?)?.toInt() ?? 0;

  final String airline, origin, destination, departure, arrival, currency;
  final double price;
  final int? durationMinutes;
  final int stops;
}
