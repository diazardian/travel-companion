import type { RuleSource, TransitStep } from '../schema';

export interface CuratedRuleSeed {
  countryCode: string;
  regionName: string;
  category: 'taboo' | 'legal_fine' | 'transit' | 'dining' | 'scam';
  severity: 'critical' | 'important' | 'good_to_know';
  title: string;
  dontSummary: string;
  doInstead: string;
  centerLat: number;
  centerLng: number;
  radiusMeters: number;
  sources: RuleSource[];
}

export interface CuratedStaySeed {
  countryCode: string;
  city: string;
  name: string;
  stayType: 'homestay' | 'hostel' | 'hotel';
  neighborhood: string;
  rating: number;
  nightlyPriceLocal: string;
  currencyLocal: string;
  lat: number;
  lng: number;
  amenities: string[];
  summary: string;
  imageUrl: string;
  bookingUrl: string;
}

export interface CuratedTransitSeed {
  countryCode: string;
  city: string;
  title: string;
  operatorName: string;
  lineColorHex: string;
  transitType: 'rail' | 'metro' | 'bus' | 'ferry';
  originName: string;
  destinationName: string;
  originLat: number;
  originLng: number;
  destLat: number;
  destLng: number;
  totalDurationMin: number;
  totalFareLocal: string;
  currencyLocal: string;
  icCardTip: string;
  passSuggestion: string;
  steps: TransitStep[];
  sourceUrl: string;
}

export const CURATED_LOCAL_RULES: CuratedRuleSeed[] = [
  {
    countryCode: 'JP',
    regionName: 'Kyoto',
    category: 'legal_fine',
    severity: 'critical',
    title: 'Larangan Foto Tanpa Izin di Gang Privat Gion',
    dontSummary:
      'Jangan memasuki jalanan privat di distrik Gion atau memotret Maiko/Geiko tanpa izin (dapat dikenai denda ¥10.000).',
    doInstead:
      'Tetap berada di jalan umum seperti Hanamikoji Dori dan simpan kamera saat melewati gang bertanda larangan.',
    centerLat: 35.0037,
    centerLng: 135.7756,
    radiusMeters: 25000,
    sources: [
      {
        title: 'Gion District Private Alley Photography Ban Notice',
        publisher: 'Kyoto City Official Travel Guide',
        url: 'https://kyoto.travel/en/info/safety-manners.html',
        verifiedAt: '2026-01-15',
      },
      {
        title: 'Japan Etiquette & Local Manners',
        publisher: 'Japan National Tourism Organization (JNTO)',
        url: 'https://www.japan.travel/en/plan/manners/',
        verifiedAt: '2026-01-15',
      },
    ],
  },
  {
    countryCode: 'JP',
    regionName: 'National',
    category: 'transit',
    severity: 'important',
    title: 'Etika Kereta JR & Metro: Senyap & Antre Garis Peron',
    dontSummary:
      'Jangan menelepon di dalam kereta atau berbicara keras, serta hindari berdiri di luar marka antrean pintu peron.',
    doInstead:
      'Aktifkan mode senyap (Manner Mode), lepaskan ransel besar ke depan tubuh/rak atas saat padat, dan beri jalan penumpang turun lebih dulu.',
    centerLat: 35.6762,
    centerLng: 139.6503,
    radiusMeters: 900000,
    sources: [
      {
        title: 'Train Manners in Japan',
        publisher: 'JR East Official Guide',
        url: 'https://www.jreast.co.jp/e/customer_support/manners.html',
        verifiedAt: '2026-01-15',
      },
    ],
  },
  {
    countryCode: 'JP',
    regionName: 'National',
    category: 'dining',
    severity: 'important',
    title: 'Tidak Ada Budaya Tipping & Jangan Makan Sambil Jalan',
    dontSummary:
      'Jangan memberi uang tip di restoran/taksi (sering dianggap membingungkan) dan hindari makan sambil berjalan di trotoar padat.',
    doInstead:
      'Bayar sesuai tagihan di kasir/mesin tiket, dan habiskan jajanan di dekat konbini atau area bangku yang disediakan.',
    centerLat: 35.6762,
    centerLng: 139.6503,
    radiusMeters: 900000,
    sources: [
      {
        title: 'Tipping and Dining Etiquette in Japan',
        publisher: 'JNTO',
        url: 'https://www.japan.travel/en/plan/manners/',
        verifiedAt: '2026-01-15',
      },
      {
        title: 'Japan Travel Etiquette',
        publisher: 'Wikivoyage',
        url: 'https://en.wikivoyage.org/wiki/Japan',
        verifiedAt: '2026-01-15',
      },
    ],
  },
  {
    countryCode: 'JP',
    regionName: 'Tokyo',
    category: 'taboo',
    severity: 'good_to_know',
    title: 'Bawa Kantong Sampah Pribadi (Tong Sampah Umum Langka)',
    dontSummary:
      'Jangan meninggalkan botol/kemasan di keranjang sepeda orang lain atau di kursi stasiun meski tong sampah sulit ditemukan.',
    doInstead:
      'Simpan plastik kecil di tas untuk membawa sampah sampai kembali ke homestay atau membuangnya di tempat daur ulang sebelah vending machine/konbini.',
    centerLat: 35.6762,
    centerLng: 139.6503,
    radiusMeters: 60000,
    sources: [
      {
        title: 'Garbage Disposal Tips for Visitors',
        publisher: 'Tokyo Convention & Visitors Bureau',
        url: 'https://www.gotokyo.org/en/plan/faq/index.html',
        verifiedAt: '2026-01-15',
      },
    ],
  },
  {
    countryCode: 'SG',
    regionName: 'Singapore',
    category: 'legal_fine',
    severity: 'critical',
    title: 'Larangan Makan, Minum & Durian di MRT/Bus',
    dontSummary:
      'Dilarang keras makan atau minum (termasuk air mineral) di dalam stasiun berbayar maupun gerbong MRT/bus (denda hingga SGD 500).',
    doInstead:
      'Minum sebelum tapping kartu di gerbang masuk MRT dan simpan botol rapat di dalam tas selama perjalanan.',
    centerLat: 1.3521,
    centerLng: 103.8198,
    radiusMeters: 40000,
    sources: [
      {
        title: 'MRT Travel Etiquette and Regulations',
        publisher: 'Land Transport Authority (LTA) Singapore',
        url: 'https://www.lta.gov.sg/content/ltagov/en/getting_around/public_transport/rail_network.html',
        verifiedAt: '2026-01-15',
      },
    ],
  },
  {
    countryCode: 'SG',
    regionName: 'Singapore',
    category: 'dining',
    severity: 'important',
    title: 'Wajib Kembalikan Baki di Hawker Centre',
    dontSummary:
      'Jangan meninggalkan nampan dan alat makan kotor di meja Hawker Centre setelah selesai makan (wajib hukum & dapat kena teguran/denda).',
    doInstead:
      'Bawa baki ke rak Return Tray bertanda Halal/Non-Halal terdekat sebelum meninggalkan meja.',
    centerLat: 1.3521,
    centerLng: 103.8198,
    radiusMeters: 40000,
    sources: [
      {
        title: 'Clean Tables Initiative at Hawker Centres',
        publisher: 'National Environment Agency (NEA) Singapore',
        url: 'https://www.nea.gov.sg/our-services/hawker-management/clean-tables-campaign',
        verifiedAt: '2026-01-15',
      },
    ],
  },
  {
    countryCode: 'TH',
    regionName: 'Bangkok',
    category: 'scam',
    severity: 'critical',
    title: 'Waspada Modus "Grand Palace Tutup" oleh Tuk-Tuk',
    dontSummary:
      'Jangan langsung percaya orang asing di dekat Grand Palace/Wat Pho yang mengatakan kuil tutup hari ini lalu menawarkan tur tuk-tuk murah.',
    doInstead:
      'Jalan langsung ke gerbang tiket resmi Grand Palace untuk memastikan jam buka dan gunakan taksi argo/Grab atau BTS/MRT.',
    centerLat: 13.7563,
    centerLng: 100.5018,
    radiusMeters: 50000,
    sources: [
      {
        title: 'Bangkok Travel Safety & Common Scams',
        publisher: 'Wikivoyage',
        url: 'https://en.wikivoyage.org/wiki/Bangkok',
        verifiedAt: '2026-01-15',
      },
    ],
  },
  {
    countryCode: 'ID',
    regionName: 'Bali',
    category: 'taboo',
    severity: 'important',
    title: 'Hormati Canang Sari & Aturan Busana Pura',
    dontSummary:
      'Jangan melangkahi atau menginjak sesajen (Canang Sari) di trotoar dan jangan masuk area pura dengan pakaian pantai terbuka.',
    doInstead:
      'Perhatikan langkah saat berjalan di trotoar dan gunakan kain sarung serta selendang yang disediakan di pintu masuk pura.',
    centerLat: -8.65,
    centerLng: 115.2167,
    radiusMeters: 90000,
    sources: [
      {
        title: 'Bali Cultural Dos and Donts for Tourists',
        publisher: 'Ministry of Tourism Indonesia / Wonderful Indonesia',
        url: 'https://www.indonesia.travel/gb/en/home',
        verifiedAt: '2026-01-15',
      },
    ],
  },
];

export const CURATED_BUDGET_STAYS: CuratedStaySeed[] = [
  {
    countryCode: 'JP',
    city: 'Kyoto',
    name: 'Kamo River Pocket Homestay',
    stayType: 'homestay',
    neighborhood: 'Higashiyama · 4 min ke Stasiun Kiyomizu-Gojo',
    rating: 4.8,
    nightlyPriceLocal: '5400.00',
    currencyLocal: 'JPY',
    lat: 34.9965,
    lng: 135.7689,
    amenities: ['WiFi Cepat', 'Dapur Bersama', 'Dekat Stasiun Keihan', 'Coin Laundry'],
    summary:
      'Homestay kayu bergaya Kyoto yang tenang dan hemat, sangat ideal sebagai basis menjelajahi Gion, Fushimi Inari, dan Kyoto Station.',
    imageUrl:
      'https://images.unsplash.com/photo-1493976040374-85c8e12f0c0e?auto=format&fit=crop&w=900&q=80',
    bookingUrl: 'https://www.openstreetmap.org/?mlat=34.9965&mlon=135.7689#map=16/34.9965/135.7689',
  },
  {
    countryCode: 'JP',
    city: 'Tokyo',
    name: 'Asakusa Kuramae Bunk Stay',
    stayType: 'hostel',
    neighborhood: 'Taito / Asakusa · Akses langsung Ginza & Asakusa Line',
    rating: 4.7,
    nightlyPriceLocal: '4600.00',
    currencyLocal: 'JPY',
    lat: 35.7066,
    lng: 139.7916,
    amenities: ['Akses Bandara Langsung', 'Loker Koper', 'Supermarket Murah 200m'],
    summary:
      'Hostel bersih dan hemat biaya di distrik Kuramae yang ramah pejalan kaki, dikelilingi kedai ramen lokal dan minimarket 24 jam.',
    imageUrl:
      'https://images.unsplash.com/photo-1540959733332-eab4deabeeaf?auto=format&fit=crop&w=900&q=80',
    bookingUrl: 'https://www.openstreetmap.org/?mlat=35.7066&mlon=139.7916#map=16/35.7066/139.7916',
  },
  {
    countryCode: 'JP',
    city: 'Tokyo',
    name: 'Ueno Shinobazu Budget Inn',
    stayType: 'hotel',
    neighborhood: 'Ueno · 6 min jalan ke JR Yamanote & Keisei Skyliner',
    rating: 4.6,
    nightlyPriceLocal: '6800.00',
    currencyLocal: 'JPY',
    lat: 35.7115,
    lng: 139.7726,
    amenities: ['Kamar Privat', 'Dekat JR Yamanote', 'Mesin Cuci'],
    summary:
      'Hotel bisnis ringkas tepat di sebelah Taman Ueno dengan akses super mudah ke JR Yamanote Line dan kereta bandara Narita.',
    imageUrl:
      'https://images.unsplash.com/photo-1503899036084-c55cdd92da26?auto=format&fit=crop&w=900&q=80',
    bookingUrl: 'https://www.openstreetmap.org/?mlat=35.7115&mlon=139.7726#map=16/35.7115/139.7726',
  },
  {
    countryCode: 'JP',
    city: 'Osaka',
    name: 'Shin-Imamiya Namba Capsule & Stay',
    stayType: 'hostel',
    neighborhood: 'Naniwa · 3 min ke JR Loop Line & Nankai Line',
    rating: 4.5,
    nightlyPriceLocal: '3900.00',
    currencyLocal: 'JPY',
    lat: 34.6494,
    lng: 135.5008,
    amenities: ['Koneksi KIX Airport', 'Kamar Kapsul Privat', 'WiFi'],
    summary:
      'Salah satu titik paling ekonomis di Osaka dengan akses kereta langsung menuju Bandara Kansai, Dotonbori, dan Kyoto.',
    imageUrl:
      'https://images.unsplash.com/photo-1590559899731-a382839e5549?auto=format&fit=crop&w=900&q=80',
    bookingUrl: 'https://www.openstreetmap.org/?mlat=34.6494&mlon=135.5008#map=16/34.6494/135.5008',
  },
  {
    countryCode: 'SG',
    city: 'Singapore',
    name: 'Bugis Kampong Heritage Pod',
    stayType: 'hostel',
    neighborhood: 'Bugis · 5 min jalan ke Bugis MRT',
    rating: 4.6,
    nightlyPriceLocal: '58.00',
    currencyLocal: 'SGD',
    lat: 1.3008,
    lng: 103.8565,
    amenities: ['Dekat Hawker Halal', 'WiFi', 'AC'],
    summary:
      'Pod kapsul modern dekat pusat kuliner terjangkau dan dua jalur MRT utama.',
    imageUrl:
      'https://images.unsplash.com/photo-1525625293386-3f8f99389edd?auto=format&fit=crop&w=900&q=80',
    bookingUrl: 'https://www.openstreetmap.org/?mlat=1.3008&mlon=103.8565#map=16/1.3008/103.8565',
  },
  {
    countryCode: 'TH',
    city: 'Bangkok',
    name: 'Phaya Thai BTS Loft Homestay',
    stayType: 'homestay',
    neighborhood: 'Ratchathewi · Terhubung Airport Rail Link',
    rating: 4.7,
    nightlyPriceLocal: '780.00',
    currencyLocal: 'THB',
    lat: 13.7568,
    lng: 100.5336,
    amenities: ['Airport Rail Link', 'Street Food Malam', 'WiFi'],
    summary:
      'Homestay strategis di persimpangan BTS Sukhumvit dan kereta bandara Suvarnabhumi.',
    imageUrl:
      'https://images.unsplash.com/photo-1508009603885-50cf7c579365?auto=format&fit=crop&w=900&q=80',
    bookingUrl: 'https://www.openstreetmap.org/?mlat=13.7568&mlon=100.5336#map=16/13.7568/100.5336',
  },
];

export const CURATED_TRANSIT_CORRIDORS: CuratedTransitSeed[] = [
  {
    countryCode: 'JP',
    city: 'Tokyo',
    title: 'Ueno / Asakusa -> Shibuya via JR Yamanote vs Ginza Line',
    operatorName: 'JR East & Tokyo Metro',
    lineColorHex: '#80C342',
    transitType: 'rail',
    originName: 'Ueno Station',
    destinationName: 'Shibuya Station',
    originLat: 35.7141,
    originLng: 139.7774,
    destLat: 35.658,
    destLng: 139.7016,
    totalDurationMin: 29,
    totalFareLocal: '210.00',
    currencyLocal: 'JPY',
    icCardTip: 'Tap Suica atau PASMO di gate JR (biru/hijau), lebih murah dibanding beli tiket kertas.',
    passSuggestion:
      'Jika perjalanan hari ini hanya 2–3x dalam kota, bayar per trip dengan Suica lebih hemat daripada JR Tokyo Wide Pass.',
    steps: [
      {
        order: 1,
        mode: 'walk',
        lineName: 'Masuk Gerbang JR Ueno',
        lineColorHex: '#7A828C',
        instruction:
          'Ikuti papan hijau bertuliskan "JR Lines" (bukan papan oranye Tokyo Metro) lalu tap kartu IC Anda.',
        durationMin: 4,
        fareLocal: 0,
      },
      {
        order: 2,
        mode: 'rail',
        lineName: 'JR Yamanote Line (Outer Loop / Soto-mawari)',
        lineColorHex: '#80C342',
        instruction:
          'Naik ke Peron 3 arah Tokyo / Shinagawa / Shibuya. Perhatikan arah: Outer Loop lebih cepat sekitar 5 menit daripada Inner Loop via Ikebukuro.',
        platformHint: 'Platform 3 · Arah Tokyo / Shinagawa',
        trainTypeWarning: 'Semua kereta JR Yamanote berhenti di setiap stasiun (tidak perlu takut kelewatan).',
        exitGate: 'Hachiko Exit (untuk Shibuya Crossing)',
        durationMin: 25,
        fareLocal: 210,
      },
    ],
    sourceUrl: 'https://www.jreast.co.jp/e/routemaps/pdf/routemap_e.pdf',
  },
  {
    countryCode: 'JP',
    city: 'Kyoto',
    title: 'Kyoto Station -> Fushimi Inari Taisha (JR Nara Line)',
    operatorName: 'JR West',
    lineColorHex: '#A67C52',
    transitType: 'rail',
    originName: 'Kyoto Station',
    destinationName: 'Inari Station (Fushimi Inari)',
    originLat: 34.9858,
    originLng: 135.7588,
    destLat: 34.9671,
    destLng: 135.7727,
    totalDurationMin: 7,
    totalFareLocal: '150.00',
    currencyLocal: 'JPY',
    icCardTip: 'Tap ICOCA / Suica di gerbang JR West Central Gate.',
    passSuggestion: 'Tarif hanya ¥150 (~5 menit); tidak perlu membeli Kyoto Subway/Bus Pass untuk rute ini.',
    steps: [
      {
        order: 1,
        mode: 'rail',
        lineName: 'JR Nara Line (LOCAL Only)',
        lineColorHex: '#A67C52',
        instruction:
          'Pergi ke Peron 8, 9, atau 10 JR Nara Line di Kyoto Station dan naik kereta jenis LOCAL (Futsu). Turun di stasiun ke-2 (Inari).',
        platformHint: 'Platform 8–10 · Arah Uji / Nara',
        trainTypeWarning:
          'PENTING: Jangan naik Miyakoji Rapid Express karena kereta ekspres TIDAK berhenti di Inari Station!',
        exitGate: 'Keluar gerbang utama langsung berhadapan dengan Torii besar Fushimi Inari.',
        durationMin: 5,
        fareLocal: 150,
      },
    ],
    sourceUrl: 'https://www.westjr.co.jp/global/en/',
  },
  {
    countryCode: 'SG',
    city: 'Singapore',
    title: 'Bugis -> Marina Bay / Gardens by the Bay (Downtown Line)',
    operatorName: 'SBS Transit MRT',
    lineColorHex: '#005EC4',
    transitType: 'metro',
    originName: 'Bugis MRT',
    destinationName: 'Bayfront MRT',
    originLat: 1.3008,
    originLng: 103.8565,
    destLat: 1.2818,
    destLng: 103.859,
    totalDurationMin: 8,
    totalFareLocal: '1.30',
    currencyLocal: 'SGD',
    icCardTip: 'Bisa langsung tap kartu kredit/debit contactless Visa/Mastercard atau EZ-Link di gerbang MRT.',
    passSuggestion: 'Bayar contactless jauh lebih praktis daripada membeli Singapore Tourist Pass untuk trip santai.',
    steps: [
      {
        order: 1,
        mode: 'metro',
        lineName: 'Downtown Line (Blue Line · DT14 -> DT16)',
        lineColorHex: '#005EC4',
        instruction: 'Masuk jalur biru Downtown Line arah Expo dan turun 2 stasiun kemudian di Bayfront.',
        platformHint: 'Platform A · Arah Expo',
        exitGate: 'Exit B menuju Gardens by the Bay',
        durationMin: 8,
        fareLocal: 1.3,
      },
    ],
    sourceUrl: 'https://www.lta.gov.sg/',
  },
];
