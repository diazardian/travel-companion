class TravelerProfile {
  final String id;
  final String email;
  final String fullName;
  final String authProvider;
  final String? avatarUrl;
  final String homeCountryCode;
  final String homeCity;
  final double homeLat;
  final double homeLng;
  final String homeCurrency;
  final String preferredLang;

  const TravelerProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.authProvider = 'guest',
    this.avatarUrl,
    required this.homeCountryCode,
    required this.homeCity,
    required this.homeLat,
    required this.homeLng,
    required this.homeCurrency,
    required this.preferredLang,
  });

  factory TravelerProfile.guestDefault() => const TravelerProfile(
        id: 'guest-local',
        email: 'traveler@nitikara.local',
        fullName: 'Traveler Tamu',
        authProvider: 'guest',
        homeCountryCode: 'ID',
        homeCity: 'Jakarta',
        homeLat: -6.2088,
        homeLng: 106.8456,
        homeCurrency: 'IDR',
        preferredLang: 'id',
      );

  factory TravelerProfile.fromJson(Map<String, dynamic> json) {
    return TravelerProfile(
      id: json['id'] as String? ?? 'guest-local',
      email: json['email'] as String? ?? 'traveler@nitikara.local',
      fullName: json['fullName'] as String? ?? 'Traveler',
      authProvider: json['authProvider'] as String? ?? 'email',
      avatarUrl: json['avatarUrl'] as String?,
      homeCountryCode: (json['homeCountryCode'] as String? ?? 'ID').toUpperCase(),
      homeCity: json['homeCity'] as String? ?? 'Jakarta',
      homeLat: (json['homeLat'] as num?)?.toDouble() ?? -6.2088,
      homeLng: (json['homeLng'] as num?)?.toDouble() ?? 106.8456,
      homeCurrency: (json['homeCurrency'] as String? ?? 'IDR').toUpperCase(),
      preferredLang: json['preferredLang'] as String? ?? 'id',
    );
  }

  TravelerProfile copyWith({
    String? fullName,
    String? authProvider,
    String? avatarUrl,
    String? homeCountryCode,
    String? homeCity,
    double? homeLat,
    double? homeLng,
    String? homeCurrency,
    String? preferredLang,
  }) {
    return TravelerProfile(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      authProvider: authProvider ?? this.authProvider,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      homeCountryCode: homeCountryCode ?? this.homeCountryCode,
      homeCity: homeCity ?? this.homeCity,
      homeLat: homeLat ?? this.homeLat,
      homeLng: homeLng ?? this.homeLng,
      homeCurrency: homeCurrency ?? this.homeCurrency,
      preferredLang: preferredLang ?? this.preferredLang,
    );
  }
}
