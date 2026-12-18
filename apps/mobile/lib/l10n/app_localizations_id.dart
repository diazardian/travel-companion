// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Nitikara';

  @override
  String get appTagline =>
      'Teman perjalanan pintar untuk merencanakan, menavigasi, dan menikmati setiap kota';

  @override
  String get onboardingTitlePrefix => 'Nikmati liburanmu bersama ';

  @override
  String get onboardingSubtitle =>
      'Atur itinerary, bandingkan hotel dan penerbangan, cek kurs langsung, dan punya teman AI selama di perjalanan.';

  @override
  String get onboardingSlide2Title =>
      'Sudah Punya Rencana atau Mulai dari Nol?';

  @override
  String get onboardingSlide2Subtitle =>
      'Upload itinerary dan tiket yang sudah kamu pesan untuk jadi anchor, atau biarkan Nitikara AI menyusun rencana dan estimasi budget dari nol.';

  @override
  String get onboardingSlide3Title => 'Mode Perjalanan Aktif & Panduan Lokal';

  @override
  String get onboardingSlide3Subtitle =>
      'Peta transit interaktif, pengingat aturan lokal tidak tertulis, kurs live semua mata uang, dan teman AI bersuara Indonesia dan Inggris.';

  @override
  String get skip => 'Lewati';

  @override
  String get next => 'Lanjut';

  @override
  String get back => 'Kembali';

  @override
  String get close => 'Tutup';

  @override
  String get cancel => 'Batal';

  @override
  String get confirm => 'Konfirmasi';

  @override
  String get save => 'Simpan';

  @override
  String get delete => 'Hapus';

  @override
  String get edit => 'Ubah';

  @override
  String get apply => 'Terapkan';

  @override
  String get reset => 'Reset';

  @override
  String get search => 'Cari';

  @override
  String get retry => 'Coba lagi';

  @override
  String get refresh => 'Segarkan';

  @override
  String get loading => 'Memuat...';

  @override
  String get saving => 'Menyimpan...';

  @override
  String get done => 'Selesai';

  @override
  String get all => 'Semua';

  @override
  String get seeAll => 'Lihat semua';

  @override
  String get loadMore => 'Muat lebih banyak';

  @override
  String get noMoreItems => 'Semua data sudah ditampilkan';

  @override
  String get getStarted => 'Mulai Rencanakan Trip';

  @override
  String get signInOrRegister => 'Masuk atau Daftar Akun';

  @override
  String get signInTitle => 'Masuk untuk mulai perjalanan';

  @override
  String get registerTitle => 'Buat akun traveler barumu';

  @override
  String get authSubtitle =>
      'Simpan itinerary, tiket pesawat, Stay Anchor, aturan lokal, dan obrolan teman AI di akunmu.';

  @override
  String get continueWithGoogle => 'Lanjutkan dengan Google';

  @override
  String get orUseEmail => 'atau gunakan email';

  @override
  String get signInTab => 'Masuk';

  @override
  String get registerTab => 'Daftar Akun';

  @override
  String get fullNameLabel => 'Nama Lengkap';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Kata Sandi';

  @override
  String get signInAction => 'Masuk ke Akun';

  @override
  String get registerAction => 'Buat Akun';

  @override
  String get invalidEmail => 'Masukkan alamat email yang valid.';

  @override
  String get invalidPassword => 'Kata sandi minimal 6 karakter.';

  @override
  String get invalidName => 'Nama lengkap minimal 2 karakter.';

  @override
  String welcomeBack(String name) {
    return 'Selamat datang kembali, $name';
  }

  @override
  String get calibrationTitle => 'Di mana basis asalmu?';

  @override
  String calibrationSubtitle(String name) {
    return 'Halo $name, Nitikara memakai kota asal dan mata uang utamamu untuk deteksi aturan lokal dan konversi kurs otomatis.';
  }

  @override
  String get pickHomeCityCurrency => 'Pilih Kota Asal & Mata Uang';

  @override
  String get appLanguage => 'Bahasa Aplikasi';

  @override
  String get saveAndContinue => 'Simpan & Lanjutkan';

  @override
  String get tripSetupTitle => 'Atur Perjalananmu';

  @override
  String get tripSetupSubtitle =>
      'Pilih kondisi perjalananmu sekarang agar Nitikara bisa menyesuaikan alur terbaik untukmu.';

  @override
  String get hasPlanTitle => 'Sudah punya itinerary atau tiket';

  @override
  String get hasPlanSubtitle =>
      'Upload format itinerary, tiket pesawat, dan hotel yang sudah dipesan sebagai Stay Anchor.';

  @override
  String get noPlanTitle => 'Belum punya rencana perjalanan';

  @override
  String get noPlanSubtitle =>
      'Lihat hotel, atraksi, penerbangan, perkiraan budget, atau minta Nitikara AI buatkan rencananya.';

  @override
  String get importItineraryTitle => 'Upload / Import Itinerary';

  @override
  String get importItineraryHint =>
      'Upload file JSON/CSV/TXT atau tempel daftar jadwal perjalananmu di sini.';

  @override
  String get copyTemplate => 'Salin Template';

  @override
  String get templateCopied => 'Format template disalin ke clipboard.';

  @override
  String get uploadFile => 'Pilih File (JSON / CSV / TXT)';

  @override
  String get importNow => 'Import ke Trip';

  @override
  String get attachBookingsTitle => 'Upload Tiket & Hotel Terpesan';

  @override
  String get attachFlight => 'Tambah Tiket Pesawat';

  @override
  String get attachHotel => 'Tambah Hotel / Anchor';

  @override
  String get buildWithAi => 'Buatkan Rencana dengan AI';

  @override
  String get exploreFirst => 'Jelajah Hotel, Atraksi & Flight';

  @override
  String get budgetEstimateTitle => 'Perkiraan Budget Trip';

  @override
  String get navExplore => 'Jelajah';

  @override
  String get navFlights => 'Terbang';

  @override
  String get navTransit => 'Transit';

  @override
  String get navAi => 'Teman AI';

  @override
  String get navWallet => 'Kurs';

  @override
  String get navProfile => 'Profil';

  @override
  String get modePlanning => 'Mode Rencana';

  @override
  String get modeTravel => 'Mode Travel';

  @override
  String get switchToTravelMode => 'Aktifkan Mode Travel';

  @override
  String get switchToPlanningMode => 'Kembali ke Mode Rencana';

  @override
  String get travelModeActiveBanner => 'Mode Travel Aktif';

  @override
  String get travelModeHint =>
      'Panduan langsung berbasis jadwal, Stay Anchor, dan saran spontan AI.';

  @override
  String get spontaneousHungry => 'Lagi lapar nih';

  @override
  String get spontaneousFun => 'Ide hiburan spontan';

  @override
  String get spontaneousBackToStay => 'Cara balik ke hotel';

  @override
  String get spontaneousLocalTips => 'Etika lokal di sini';

  @override
  String get nowAndNext => 'Jadwal Sekarang & Berikutnya';

  @override
  String get noItineraryYet => 'Belum ada jadwal itinerary';

  @override
  String get addStop => 'Tambah Agenda';

  @override
  String get tripReadiness => 'Kesiapan Perjalanan';

  @override
  String readyExploreCity(String city, String name) {
    return 'Siap jelajah $city, $name?';
  }

  @override
  String get whereNext => 'Ke mana berikutnya?';

  @override
  String get searchStayOrArea => 'Cari hotel, area, atau destinasi';

  @override
  String get currentLocation => 'Lokasi saat ini';

  @override
  String get useMyGps => 'Gunakan Lokasi GPS Saya Saat Ini';

  @override
  String get gpsUpdated => 'Lokasi disinkronkan ke GPS perangkat.';

  @override
  String get gpsUnavailable =>
      'Izin GPS belum aktif atau sinyal lokasi tidak tersedia.';

  @override
  String get quickToolsTitle => 'Alat perjalanan';

  @override
  String get bestStaysTitle => 'Penginapan pilihan';

  @override
  String get staysNearAnchor => 'Penginapan sekitar anchor';

  @override
  String get attractionsTitle => 'Atraksi & Aktivitas';

  @override
  String get flightsTitle => 'Penerbangan';

  @override
  String get itineraryTitle => 'Itinerary & Tiket';

  @override
  String get toolPass => 'Pass & Tiket';

  @override
  String get toolStays => 'Hotel Murah';

  @override
  String get toolRules => 'Aturan Lokal';

  @override
  String get toolRail => 'JR & Kereta';

  @override
  String get unwrittenRulesTitle => 'Larangan Tidak Tertulis';

  @override
  String get viewRules => 'Lihat Aturan';

  @override
  String rulesActiveSummary(int count, String city) {
    return '$count aturan lokal di $city';
  }

  @override
  String safeHomeZone(String city) {
    return 'Berada di wilayah asal ($city) · Aturan darurat tetap siap dibuka.';
  }

  @override
  String get mapView => 'Peta';

  @override
  String get listView => 'Daftar';

  @override
  String get priceRange => 'Rentang Harga';

  @override
  String get priceActive => 'Harga Aktif';

  @override
  String get resetFilter => 'Reset filter';

  @override
  String optionsCount(int count) {
    return '$count opsi';
  }

  @override
  String get checkHotelRates => 'Cek harga hotel live';

  @override
  String get setAsStayAnchor => 'Jadikan Stay Anchor';

  @override
  String get activeAnchor => 'Anchor Aktif';

  @override
  String get confirmChangeAnchorTitle => 'Ganti Stay Anchor?';

  @override
  String confirmChangeAnchorBody(String name) {
    return 'Jadikan $name sebagai titik acuan utama untuk transit, atraksi, dan rekomendasi AI?';
  }

  @override
  String anchorUpdated(String name) {
    return '$name diset sebagai Stay Anchor aktif.';
  }

  @override
  String get priceUnavailable => 'Harga belum tersedia';

  @override
  String get perNight => '/ malam';

  @override
  String get noStaysFound => 'Belum ada penginapan yang cocok';

  @override
  String get noStaysHint =>
      'Coba ubah filter harga, tipe penginapan, atau pilih destinasi lain.';

  @override
  String get showAllStays => 'Tampilkan semua penginapan';

  @override
  String get noAttractionsFound =>
      'Belum ada atraksi ditemukan di sekitar area ini.';

  @override
  String get openGoogleMaps => 'Buka rute di Google Maps';

  @override
  String get tabOverview => 'Ringkasan';

  @override
  String get tabRules => 'Aturan Lokal';

  @override
  String get tabTransit => 'Transit';

  @override
  String get tabCosts => 'Biaya';

  @override
  String get flightsSearchTab => 'Cari Penerbangan';

  @override
  String get myTicketsTab => 'Tiket & Hotel Saya';

  @override
  String get fromLabel => 'Dari';

  @override
  String get toLabel => 'Ke';

  @override
  String get selectOriginAirport => 'Pilih bandara asal';

  @override
  String get selectDestAirport => 'Pilih bandara tujuan';

  @override
  String get oneWay => 'Sekali Jalan';

  @override
  String get roundTrip => 'Pulang Pergi';

  @override
  String get passengersLabel => 'Penumpang';

  @override
  String adultsCount(int count) {
    return '$count Dewasa';
  }

  @override
  String get cabinEconomy => 'Ekonomi';

  @override
  String get cabinBusiness => 'Bisnis';

  @override
  String get departureDate => 'Tanggal Berangkat';

  @override
  String get searchFlightsAction => 'Cari Penerbangan';

  @override
  String get searchingFlights => 'Mencari jadwal dan tarif penerbangan...';

  @override
  String get availableFlights => 'Penerbangan Tersedia';

  @override
  String get filterBest => 'Terbaik';

  @override
  String get filterCheapest => 'Termurah';

  @override
  String get filterFastest => 'Tercepat';

  @override
  String get filterNonStop => 'Langsung';

  @override
  String get nonStop => 'Langsung';

  @override
  String stopsCount(int count) {
    return '$count transit';
  }

  @override
  String get noFlightsFound =>
      'Belum ada penerbangan ditemukan untuk rute dan tanggal ini.';

  @override
  String get saveToMyTickets => 'Simpan ke Tiket Saya';

  @override
  String get uploadTicketOrHotel => 'Upload / Tambah Tiket atau Hotel';

  @override
  String get pasteTicketHint =>
      'Tempel teks e-tiket / konfirmasi hotel atau pilih file untuk ekstraksi otomatis.';

  @override
  String get parseWithAi => 'Ekstrak Otomatis';

  @override
  String get noTicketsYet => 'Belum ada tiket atau booking hotel tersimpan';

  @override
  String get noTicketsHint =>
      'Upload tiket pesawat dan hotel yang sudah kamu pesan agar muncul sebagai boarding pass dan Stay Anchor.';

  @override
  String get confirmDeleteBookingTitle => 'Hapus Booking?';

  @override
  String confirmDeleteBookingBody(String title) {
    return 'Hapus \"$title\" dari daftar perjalananmu?';
  }

  @override
  String get transitTitle => 'Peta & Panduan Transit';

  @override
  String get searchStationHint =>
      'Cari stasiun, tempat wisata, atau alamat tujuan';

  @override
  String get routeAction => 'Arahkan';

  @override
  String get calculatingRoute => 'Menghitung rute dan peta panduan...';

  @override
  String fromOrigin(String origin) {
    return 'Dari: $origin';
  }

  @override
  String get nearbyTargets => 'Tujuan & Stasiun Terdekat';

  @override
  String get fewestTransfers => 'Minim Transit';

  @override
  String get cheapest => 'Termurah';

  @override
  String get fastest => 'Tercepat';

  @override
  String get startGuidedMode => 'Mulai Panduan Langkah';

  @override
  String guidedModeActive(int done, int total) {
    return 'Panduan Aktif ($done/$total selesai)';
  }

  @override
  String get stepByStepGuide => 'Panduan Langkah demi Langkah';

  @override
  String get icCardLabel => 'Kartu IC / Tap';

  @override
  String get passTipLabel => 'Saran Pass';

  @override
  String platformLabel(String platform) {
    return 'Peron: $platform';
  }

  @override
  String exitGateLabel(String gate) {
    return 'Pintu Keluar: $gate';
  }

  @override
  String get transitReadyTitle => 'Peta Arah Interaktif Siap Dihitung';

  @override
  String get transitReadyBody =>
      'Pilih stasiun, agenda itinerary, atau cari tujuan di atas untuk melihat jalur rute langsung di peta.';

  @override
  String calculateRouteTo(String name) {
    return 'Hitung Rute ke $name';
  }

  @override
  String get companionTitle => 'Teman AI Nitikara';

  @override
  String get askCompanionAi => 'Tanya Nitikara AI';

  @override
  String get aiInputHint =>
      'Tanya apa saja soal trip, makan, rute, atau budget...';

  @override
  String get aiThinking => 'Nitikara lagi mikir buat kamu...';

  @override
  String get aiVoiceAutoSpeak => 'Suara Otomatis';

  @override
  String aiListening(String lang) {
    return 'Mendengarkan suaramu ($lang)...';
  }

  @override
  String get aiSpeaking => 'Sedang berbicara...';

  @override
  String get aiVoiceUnavailable =>
      'Pengenalan suara belum tersedia di perangkat ini.';

  @override
  String get clearChat => 'Hapus Riwayat';

  @override
  String get confirmClearChatTitle => 'Hapus Riwayat Obrolan?';

  @override
  String get confirmClearChatBody =>
      'Semua pesan obrolan dengan Nitikara AI untuk trip ini akan dibersihkan.';

  @override
  String get applyPlanAction => 'Terapkan Rencana ke Trip';

  @override
  String get confirmApplyPlanTitle => 'Terapkan Rencana AI?';

  @override
  String confirmApplyPlanBody(int count) {
    return 'Tambahkan $count agenda dari Nitikara AI ke itinerary perjalanan aktifmu?';
  }

  @override
  String get planAppliedSuccess =>
      'Rencana AI berhasil ditambahkan ke itinerary!';

  @override
  String get walletTitle => 'Kurs Live & Anggaran';

  @override
  String get liveCurrencyConverter => 'Konverter Kurs Live';

  @override
  String get liveRateBadge => 'Kurs Live';

  @override
  String get offlineCacheBadge => 'Cache Offline';

  @override
  String get swapCurrencies => 'Tukar Mata Uang';

  @override
  String get selectCurrency => 'Pilih Mata Uang';

  @override
  String get popularRates => 'Kurs Populer Hari Ini';

  @override
  String get refreshingRates => 'Memperbarui kurs langsung dari internet...';

  @override
  String tripBudgetTitle(int days) {
    return 'Anggaran Trip ($days hari tersisa)';
  }

  @override
  String get editBudget => 'Atur Budget';

  @override
  String get remainingLabel => 'Sisa';

  @override
  String get safeDailyLabel => 'Batas aman harian';

  @override
  String get smartSuggestions => 'Saran Pintar Keuangan';

  @override
  String get expenseHistory => 'Riwayat Pengeluaran';

  @override
  String get logExpense => 'Catat';

  @override
  String get addExpenseTitle => 'Catat Pengeluaran';

  @override
  String get expenseNameLabel => 'Nama Pengeluaran (mis. Makan siang)';

  @override
  String expenseAmountLabel(String currency) {
    return 'Nominal ($currency)';
  }

  @override
  String get saveExpense => 'Simpan Pengeluaran';

  @override
  String get confirmDeleteExpenseTitle => 'Hapus Pengeluaran?';

  @override
  String confirmDeleteExpenseBody(String title) {
    return 'Hapus catatan \"$title\" dari anggaran trip?';
  }

  @override
  String get noExpensesYet =>
      'Belum ada pengeluaran tercatat. Ketuk \"Catat\" untuk mulai melacak budget dengan konversi kurs otomatis.';

  @override
  String get koinuTitle => 'Sinkronisasi Anggaran Koinu';

  @override
  String get koinuSubtitle =>
      'Integrasi dompet dan anggaran langsung dengan Koinu sedang disiapkan. Kamu sudah bisa melihat pratinjau struktur data ekspor Koinu.';

  @override
  String get koinuStatusPending => 'Menunggu Koneksi API Koinu';

  @override
  String get koinuPreviewAction => 'Pratinjau Format Ekspor Koinu';

  @override
  String get profileTitle => 'Profil & Pengaturan';

  @override
  String get editProfile => 'Ubah Profil';

  @override
  String get sectionTravelSetup => 'Pengaturan Perjalanan';

  @override
  String get sectionPreferences => 'Preferensi';

  @override
  String get sectionOfflineTools => 'Offline & Alat Lokasi';

  @override
  String get sectionAccount => 'Akun & Tentang';

  @override
  String get homeRegionLabel => 'Wilayah & Mata Uang Asal';

  @override
  String get darkModeLabel => 'Mode Gelap';

  @override
  String get voiceSettingsLabel => 'Suara Teman AI (ID & EN)';

  @override
  String get offlinePacksLabel => 'Paket Aturan Offline';

  @override
  String get gpsToolsLabel => 'GPS & Lokasi Aktif';

  @override
  String get savedStaysLabel => 'Penginapan Tersimpan';

  @override
  String get aboutNitikara => 'Tentang Nitikara';

  @override
  String get signOut => 'Keluar Akun';

  @override
  String get confirmSignOutTitle => 'Keluar dari Nitikara?';

  @override
  String get confirmSignOutBody =>
      'Data lokal offline tetap aman, namun kamu perlu masuk lagi untuk sinkronisasi akun.';

  @override
  String confirmDownloadPackTitle(String code) {
    return 'Unduh Paket Offline $code?';
  }

  @override
  String confirmDownloadPackBody(String code) {
    return 'Simpan daftar aturan lokal terverifikasi untuk negara $code agar bisa dibuka tanpa internet.';
  }

  @override
  String packSavedSuccess(String code) {
    return 'Paket aturan $code tersimpan di cache SQLite.';
  }

  @override
  String get packDownloadFailed =>
      'Gagal mengunduh paket dari server. Periksa koneksi internet.';
}
