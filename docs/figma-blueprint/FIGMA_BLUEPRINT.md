# Nitikara — Figma Design Blueprint

Blueprint ini dirancang agar dapat langsung dibuat menjadi Figma Design System & High-Fidelity Prototype (`390 x 844 px`, 4-column grid, margin `20px`, gutter `16px`) dengan mempertahankan bahasa visual bersih dari gambar referensi.

## 1. Struktur Halaman Figma

1. **`00 Overview & User Flow`** — Peta alur layar dari Onboarding -> Home -> Detail / Rules / Transit / AI Companion / Wallet & Kurs.
2. **`01 Foundations`** — Import variabel warna & tipografi dari `tokens.json` (gunakan plugin *Tokens Studio for Figma*).
3. **`02 Component Kit`** — Komponen Auto Layout dengan variants:
   - `AppBar/LocationHeader` (Avatar + "Current location" + City + Menu icon)
   - `Pill/LiveKurs` & `Pill/StayAnchor`
   - `Banner/GeoRuleAlert` (`critical`, `important`, `offline`)
   - `Tile/PastelCategory` (`lavender`, `mint`, `peach`, `sky`)
   - `Card/StayOrSpot` (Default, Saved, Anchored)
   - `Metric/IconBadge` (Duration, Transit, Weather, Kurs)
   - `Tabs/Underline4` (`Overview`, `Local Rules`, `Transit`, `Costs`)
   - `Card/TransitStep` (Line color badge, Platform, Train type guard, Fare, Exit gate)
   - `Card/UnwrittenRule` (Severity badge, Do/Don't pair, Verified Source disclosure)
   - `Chat/AiActionCard` (Place card, Savings comparison, Rule pill)
   - `Nav/BottomBar5` (Active states: `Home`, `Map/Transit`, `AI Chat`, `Wallet`, `Profile`)
4. **`03 Mobile Screens (390x844)`** — 8 Frame layar utama.

## 2. Spesifikasi Frame Layar

### Frame 01 — Welcome & Home Region Calibration *(Adaptasi Layar Tengah Referensi)*
- **Slide A**: Logo lockup `Nitikara` (ikon kompas/pin biru langit + wordmark `#1E242B`), headline `"Enjoy your trip with Nitikara"` (`Nitikara` dalam `#E5912C`), subjudul 2 baris `#7A828C`, ilustrasi flat editorial traveler di tengah, dan tombol CTA `#E5912C` (`height: 52px`, `radius: 14px`) `"Get Started"`.
- **Slide B**: Form kalibrasi 1 layar untuk memilih **Home Country & City** (default: Indonesia, Jakarta) dan **Home Currency** (IDR) agar sistem mendeteksi kapan user keluar wilayah tinggal.

### Frame 02 — Home / Explore Dashboard *(Adaptasi Layar Kiri Referensi)*
- **Top Header**: Circular avatar (`40px`), center label `"Current location"` + bold city (`"Japan, Kyoto"`), hamburger menu kanan.
- **Context Strip**: `1 JPY = Rp 106` (Live Kurs pill) + `Anchored: Kamo Homestay` (Stay Anchor pill).
- **Proactive Alert Banner**: Muncul saat user di luar `home_region` (latar `#FDF2E6`, ikon alert `#E5912C`, jumlah aturan aktif, tombol `"View Rules"`).
- **4 Pastel Tiles (`Type of tools` / `Explore`)**:
  1. `Pass & Ferry` (`#EDF2FB`, ikon `#5B73C8`)
  2. `Budget Stay` (`#EAF7F0`, ikon `#34A874`)
  3. `Local Rules` (`#FDF2E6`, ikon `#E5912C`)
  4. `JR & Transit` (`#EAF3FB`, ikon `#3A86C8`)
- **2x2 Grid (`Best stays & spots`)**: Foto `4:3` (`radius: 12px`), floating circular heart button putih di kanan atas foto, judul bold kota/homestay, baris pin dengan jarak dari homestay & harga malam.

### Frame 03 — Stay / Destination Detail *(Adaptasi Layar Kanan Referensi)*
- **Hero Photo (`~38%` tinggi layar)**: Edge-to-edge dengan floating Back & Favorite buttons (`36x36px`, `#FFFFFF`).
- **Header Meta**: Rating bintang emas + judul di kiri; harga malam / estimasi harian + konversi kurs asal di kanan (`tabular-nums`).
- **3-Column Metrics**: Jarak/Waktu dari Stay Anchor | Jalur Transit Utama | Cuaca Lokal.
- **4 Underline Tabs**: `Overview` | `Local Rules` | `Transit` | `Costs` (aktif `#E5912C` + garis bawah `2px`).
- **Sticky Bottom CTA**: Tombol amber full-width `"Set as Stay Anchor"` / `"Plan Route & Ask AI"`.

### Frame 04 — OpenStreetMap & JR/Transit Decoder *(Tab 2: Pin)*
- **Top Half / Toggleable Map**: OpenStreetMap (`flutter_map`) menampilkan pin Stay Anchor, tujuan terpilih, dan stasiun terdekat.
- **Search & Preferences**: Origin otomatis terisi Stay Anchor / GPS, filter `Fewest Transfers` / `Cheapest`.
- **Decoded Step Timeline**: Kartu langkah vertikal berurutan: Line badge warna resmi (mis. JR Yamanote hijau), nomor peron, jenis kereta (*Local vs Express warning*), estimasi tarif + konversi IDR, rekomendasi IC Card/Pass, dan instruksi Exit Gate.

### Frame 05 — Nitikara AI Companion *(Tab 3: Chat)*
- **Context Bar**: Menampilkan `Stay Anchor`, `Current City`, dan `Safe Daily Budget`.
- **Quick Prompt Chips**: Tombol cepat untuk tanya tempat makan murah dekat homestay, cara naik kereta, dan pantangan lokal.
- **AI Bubble + Structured Action Cards**: Respons dari Google Gemini API dirender bersama kartu tempat/rute/penghematan yang bisa di-tap.

### Frame 06 — Unwritten Rules Hub
- **Geofence Status Badge**: Menampilkan lokasi terdeteksi vs kota asal + status paket offline SQLite.
- **Filter Chips**: `All`, `Critical`, `Transit`, `Dining`, `Scams`.
- **Rule Cards**: Ringkasan `Don't` & `Do Instead`, badge tingkat keparahan, dan sumber kurasi internet yang bisa dibuka.

### Frame 07 — Wallet, Live Kurs & Smart Financial Advisor *(Tab 4: Wallet)*
- **Live Currency Converter**: Konversi dua arah instan (`Local <-> Home`) dengan stempel waktu & status cache offline.
- **Budget Pace Card**: Sisa budget trip, batas aman per hari (`remaining / daysLeft`), progress bar status (`On Track` / `Over Pace`), dan kartu saran penghematan deterministik.
- **Expense Log & Quick Add**: Catat pengeluaran dalam mata uang lokal -> otomatis dikonversi dan disimpan dalam kurs asal.

### Frame 08 — Profile, Saved & Offline Packs *(Tab 5: User)*
- Pengaturan `Home City / Country`, `Home Currency`, bahasa (`ID` / `EN`), daftar **Stay Anchor** / penginapan tersimpan, **Offline Country Packs**, serta **Travel Simulator (Mock Location)** untuk simulasi berpindah kota saat testing.
