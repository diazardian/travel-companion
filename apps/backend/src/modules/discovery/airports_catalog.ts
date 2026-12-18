export interface CatalogAirport {
  code: string;
  name: string;
  city: string;
  countryCode: string;
  lat: number;
  lng: number;
}

export const GLOBAL_AIRPORTS_CATALOG: CatalogAirport[] = [
  // Indonesia
  { code: 'CGK', name: 'Soekarno-Hatta International Airport', city: 'Jakarta', countryCode: 'ID', lat: -6.1256, lng: 106.6559 },
  { code: 'HLP', name: 'Halim Perdanakusuma Airport', city: 'Jakarta', countryCode: 'ID', lat: -6.2666, lng: 106.8910 },
  { code: 'DPS', name: 'I Gusti Ngurah Rai International Airport', city: 'Bali / Denpasar', countryCode: 'ID', lat: -8.7482, lng: 115.1672 },
  { code: 'SUB', name: 'Juanda International Airport', city: 'Surabaya', countryCode: 'ID', lat: -7.3798, lng: 112.7869 },
  { code: 'YIA', name: 'Yogyakarta International Airport', city: 'Yogyakarta', countryCode: 'ID', lat: -7.9056, lng: 110.0545 },
  { code: 'KNO', name: 'Kualanamu International Airport', city: 'Medan', countryCode: 'ID', lat: 3.6422, lng: 98.8853 },
  { code: 'UPG', name: 'Sultan Hasanuddin International Airport', city: 'Makassar', countryCode: 'ID', lat: -5.0616, lng: 119.5540 },
  { code: 'BDO', name: 'Husein Sastranegara Airport', city: 'Bandung', countryCode: 'ID', lat: -6.9006, lng: 107.5763 },
  { code: 'LOP', name: 'Lombok International Airport', city: 'Lombok', countryCode: 'ID', lat: -8.7573, lng: 116.2767 },
  // Japan
  { code: 'HND', name: 'Tokyo Haneda Airport', city: 'Tokyo', countryCode: 'JP', lat: 35.5494, lng: 139.7798 },
  { code: 'NRT', name: 'Narita International Airport', city: 'Tokyo', countryCode: 'JP', lat: 35.7720, lng: 140.3929 },
  { code: 'KIX', name: 'Kansai International Airport', city: 'Osaka / Kyoto', countryCode: 'JP', lat: 34.4347, lng: 135.2441 },
  { code: 'ITM', name: 'Osaka Itami Airport', city: 'Osaka / Kyoto', countryCode: 'JP', lat: 34.7855, lng: 135.4382 },
  { code: 'CTS', name: 'New Chitose Airport', city: 'Sapporo', countryCode: 'JP', lat: 42.7752, lng: 141.6923 },
  { code: 'FUK', name: 'Fukuoka Airport', city: 'Fukuoka', countryCode: 'JP', lat: 33.5859, lng: 130.4507 },
  { code: 'NGO', name: 'Chubu Centrair International Airport', city: 'Nagoya', countryCode: 'JP', lat: 34.8584, lng: 136.8054 },
  // Southeast Asia
  { code: 'SIN', name: 'Singapore Changi Airport', city: 'Singapore', countryCode: 'SG', lat: 1.3644, lng: 103.9915 },
  { code: 'KUL', name: 'Kuala Lumpur International Airport', city: 'Kuala Lumpur', countryCode: 'MY', lat: 2.7456, lng: 101.7072 },
  { code: 'PEN', name: 'Penang International Airport', city: 'Penang', countryCode: 'MY', lat: 5.2971, lng: 100.2769 },
  { code: 'BKK', name: 'Suvarnabhumi Airport', city: 'Bangkok', countryCode: 'TH', lat: 13.6900, lng: 100.7501 },
  { code: 'DMK', name: 'Don Mueang International Airport', city: 'Bangkok', countryCode: 'TH', lat: 13.9126, lng: 100.6068 },
  { code: 'HKT', name: 'Phuket International Airport', city: 'Phuket', countryCode: 'TH', lat: 8.1132, lng: 98.3169 },
  { code: 'SGN', name: 'Tan Son Nhat International Airport', city: 'Ho Chi Minh City', countryCode: 'VN', lat: 10.8188, lng: 106.6519 },
  { code: 'HAN', name: 'Noi Bai International Airport', city: 'Hanoi', countryCode: 'VN', lat: 21.2212, lng: 105.8072 },
  { code: 'DAD', name: 'Da Nang International Airport', city: 'Da Nang', countryCode: 'VN', lat: 16.0439, lng: 108.1994 },
  { code: 'MNL', name: 'Ninoy Aquino International Airport', city: 'Manila', countryCode: 'PH', lat: 14.5086, lng: 121.0194 },
  // East Asia
  { code: 'ICN', name: 'Incheon International Airport', city: 'Seoul', countryCode: 'KR', lat: 37.4602, lng: 126.4407 },
  { code: 'GMP', name: 'Gimpo International Airport', city: 'Seoul', countryCode: 'KR', lat: 37.5583, lng: 126.7906 },
  { code: 'PUS', name: 'Gimhae International Airport', city: 'Busan', countryCode: 'KR', lat: 35.1796, lng: 128.9382 },
  { code: 'HKG', name: 'Hong Kong International Airport', city: 'Hong Kong', countryCode: 'HK', lat: 22.3080, lng: 113.9185 },
  { code: 'TPE', name: 'Taiwan Taoyuan International Airport', city: 'Taipei', countryCode: 'TW', lat: 25.0797, lng: 121.2342 },
  { code: 'PVG', name: 'Shanghai Pudong International Airport', city: 'Shanghai', countryCode: 'CN', lat: 31.1443, lng: 121.8083 },
  // Middle East, Australia, Europe, US
  { code: 'DXB', name: 'Dubai International Airport', city: 'Dubai', countryCode: 'AE', lat: 25.2532, lng: 55.3657 },
  { code: 'DOH', name: 'Hamad International Airport', city: 'Doha', countryCode: 'QA', lat: 25.2731, lng: 51.6081 },
  { code: 'JED', name: 'King Abdulaziz International Airport', city: 'Jeddah', countryCode: 'SA', lat: 21.6796, lng: 39.1565 },
  { code: 'SYD', name: 'Sydney Kingsford Smith Airport', city: 'Sydney', countryCode: 'AU', lat: -33.9399, lng: 151.1753 },
  { code: 'MEL', name: 'Melbourne Airport', city: 'Melbourne', countryCode: 'AU', lat: -37.6690, lng: 144.8410 },
  { code: 'LHR', name: 'London Heathrow Airport', city: 'London', countryCode: 'GB', lat: 51.4700, lng: -0.4543 },
  { code: 'CDG', name: 'Paris Charles de Gaulle Airport', city: 'Paris', countryCode: 'FR', lat: 49.0097, lng: 2.5479 },
  { code: 'AMS', name: 'Amsterdam Airport Schiphol', city: 'Amsterdam', countryCode: 'NL', lat: 52.3105, lng: 4.7683 },
  { code: 'FRA', name: 'Frankfurt Airport', city: 'Frankfurt', countryCode: 'DE', lat: 50.0379, lng: 8.5622 },
  { code: 'IST', name: 'Istanbul Airport', city: 'Istanbul', countryCode: 'TR', lat: 41.2753, lng: 28.7519 },
  { code: 'JFK', name: 'John F. Kennedy International Airport', city: 'New York', countryCode: 'US', lat: 40.6413, lng: -73.7781 },
  { code: 'LAX', name: 'Los Angeles International Airport', city: 'Los Angeles', countryCode: 'US', lat: 33.9416, lng: -118.4085 },
  { code: 'SFO', name: 'San Francisco International Airport', city: 'San Francisco', countryCode: 'US', lat: 37.6213, lng: -122.3790 },
];

export function searchCatalogAirports(query: string): CatalogAirport[] {
  const q = query.trim().toLowerCase();
  if (!q) return GLOBAL_AIRPORTS_CATALOG.slice(0, 12);
  return GLOBAL_AIRPORTS_CATALOG.filter(
    (a) =>
      a.code.toLowerCase().includes(q) ||
      a.city.toLowerCase().includes(q) ||
      a.name.toLowerCase().includes(q) ||
      a.countryCode.toLowerCase() === q,
  );
}
