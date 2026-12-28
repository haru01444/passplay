# Product Requirements Document (PRD): PassPlay

## 1. Ringkasan Produk
- **Nama Aplikasi:** PassPlay
- **Package Name:** `passplay` (contoh Android ID: `id.passplay.app`)
- **Platform:** Android (Flutter, release APK standalone)
- **Konsep:** Aplikasi moderator digital *offline-first* untuk permainan kelompok *pass-and-play* (satu HP dioper-oper) tanpa perlu 1 orang mengorbankan giliran bermainnya untuk menjadi moderator.
- **Game MVP (v1):** Undercover & Spyfall
- **Prinsip Utama:**
  - Tanpa backend dan tanpa internet (*offline-first*).
  - UI *dark-mode* flat kontras tinggi (nyaman di tempat nongkrong minim cahaya).
  - Tipografi `JetBrains Mono` untuk aksen angka, timer, dan label peran.
  - Layar tidak mati saat timer diskusi berjalan (`wakelock_plus`).
  - Distribusi APK mandiri (tanpa Play Store).

---

## 2. Tech Stack & Arsitektur Folder
- **Framework:** Flutter (Dart, null-safe)
- **Dependencies:** `shared_preferences`, `wakelock_plus`, `google_fonts`
- **Struktur Folder:**
  ```text
  lib/
  ├── main.dart
  ├── core/
  │   ├── theme/app_theme.dart
  │   ├── models/
  │   │   ├── player.dart
  │   │   ├── undercover_word.dart
  │   │   └── spyfall_location.dart
  │   └── utils/wakelock_helper.dart
  ├── data/
  │   ├── local_storage.dart
  │   └── json_loader.dart
  ├── shared_widgets/
  │   ├── pass_screen.dart
  │   ├── hold_to_reveal.dart
  │   └── countdown_timer.dart
  └── games/
      ├── home_screen.dart
      ├── undercover/
      └── spyfall/
  assets/
  └── games/
      ├── undercover_words.json
      └── spyfall_locations.json
  ```

---

## 3. Spesifikasi Fitur & Kriteria Selesai (Acceptance Criteria)

### Modul 1: Fondasi Proyek, Tema Dark Mode & Penyimpanan Lokal
- Proyek Flutter *null-safe* terinisialisasi lengkap dengan `shared_preferences`, `wakelock_plus`, `google_fonts`, dan struktur folder `lib/shared_widgets/`.
- Tema *dark-mode* flat dengan palet warna aksen berbeda per peran:
  - Warga / Civilian: biru/teal
  - Undercover: oranye/merah
  - Mr. White: putih/abu terang
  - Mata-mata / Spy: kuning/amber
- Tipografi `JetBrains Mono` untuk angka, timer, dan peran.
- *Loader* aset JSON di `assets/games/` untuk pasangan kata Undercover serta lokasi & peran Spyfall, lengkap dengan model data dan penanganan *error parsing*.
- Router navigasi antar-layar, kunci orientasi potret, dan integrasi `wakelock_plus` agar layar tetap menyala.

### Modul 2: Home Screen & Manajemen Daftar Pemain
- Kartu pilihan game (Undercover, Spyfall) dengan deskripsi singkat dan jumlah pemain ideal.
- Fitur tambah/hapus pemain dengan validasi nama kosong/duplikat dan batas minimal 3 pemain sebelum game dimulai.
- Daftar pemain terakhir tersimpan dan dimuat otomatis via `shared_preferences`.
- Layar pengaturan sebelum mulai: atur jumlah Undercover / Mr. White sesuai jumlah pemain serta pilihan durasi diskusi.

### Modul 3: Komponen Reusable Pass-and-Play
- `PassScreen` (`pass_screen.dart`): menampilkan teks besar `"Oper HP ke [Nama Pemain]"` dan tombol `"Saya sudah pegang HP"`.
- `HoldToReveal` (`hold_to_reveal.dart`): menggunakan `GestureDetector` (`onTapDown`, `onTapUp`, `onTapCancel`) + `HapticFeedback.mediumImpact()`. Kartu tertutup otomatis begitu jari dilepas.
- Tombol `"Selesai & Oper ke Berikutnya"` baru aktif setelah kartu dilihat minimal 1 kali, berurutan hingga pemain terakhir.
- Proteksi salah-tekan: cegah tombol *back* sistem Android kembali ke layar peran pemain sebelumnya (`PopScope`).

### Modul 4: Game Undercover (Pembagian Peran & Kata)
- Logika pembagian peran acak (Warga / Undercover / Mr. White) sesuai jumlah pemain dengan komposisi valid.
- Pemilihan pasangan kata mirip (misal: kopi vs teh) dari JSON; kata Mr. White dikosongkan, sementara Warga dan Undercover mendapat kata berbeda.
- Alur oper HP penuh (`PassScreen` -> `HoldToReveal`) untuk tiap pemain hingga selesai.
- Penentuan urutan pemain bicara secara acak setelah semua pemain melihat perannya.

### Modul 5: Timer Diskusi, Voting & Pengungkapan Eliminasi
- `CountdownTimer` (`countdown_timer.dart`) dengan opsi durasi 3 / 5 / 7 menit, tampilan angka `JetBrains Mono`, dan tombol Pause/Resume.
- Notifikasi waktu habis menggunakan `HapticFeedback.heavyImpact()` dan bunyi sistem; layar tetap menyala selama timer berjalan.
- Fase voting: pilih pemain yang dicurigai dari daftar pemain aktif dengan dialog konfirmasi sebelum eliminasi.
- Pengungkapan peran pemain tereliminasi, pengecekan kondisi menang otomatis (Warga / Undercover / Mr. White menebak kata), lanjut ronde berikutnya, atau layar hasil akhir.

### Modul 6: Game Spyfall (Lokasi, Peran & Alur Ronde)
- Data lokasi dan daftar peran per lokasi di `assets/games/spyfall_locations.json` dalam konteks Indonesia.
- Pembagian acak 1 mata-mata vs pemain biasa: kartu lokasi + peran lewat `HoldToReveal`, dan kartu mata-mata tanpa lokasi.
- Fase tanya-jawab dengan `CountdownTimer`, dilengkapi opsi menuduh mata-mata atau mata-mata menebak lokasi.
- Layar hasil ronde yang mengungkap lokasi, identitas mata-mata, pemenang, dan tombol main lagi.

### Modul 7: Konten Tambahan, Skor & Build APK (Fase 2 / Pasca-MVP)
- Pelacakan riwayat kata/lokasi yang sudah dipakai agar tidak berulang, serta perluasan bank kata dan lokasi.
- Paket kata kustom buatan pengguna (*inside joke* kelompok) yang disimpan lokal dan bisa dipilih saat mulai game.
- Skor dan papan peringkat antar ronde per pemain (tersimpan selama sesi dan bisa di-reset).
- Build release APK mandiri (`flutter build apk --release --split-per-abi`), ikon & nama aplikasi, serta uji langsung di perangkat Android.

---

## 4. Daftar Task Eksekusi (Berurutan)

1. **Task 1 (Setup & Data):** Setup `pubspec.yaml` (dependencies + registrasi `assets/games/`), buat `app_theme.dart`, `wakelock_helper.dart`, model `Player`, `UndercoverWord`, `SpyfallLocation`, `local_storage.dart`, `json_loader.dart`, serta isi awal `undercover_words.json` (15 pasang) dan `spyfall_locations.json` (10 lokasi).
2. **Task 2 (Shared Widgets):** Buat `pass_screen.dart`, `hold_to_reveal.dart` (dengan `PopScope` untuk blokir tombol *back* Android), dan `countdown_timer.dart`.
3. **Task 3 (Home & Lobby):** Buat `home_screen.dart` dengan kartu Undercover & Spyfall, CRUD daftar pemain + validasi, simpan otomatis ke `shared_preferences`, dan layar setup ronde.
4. **Task 4 (Undercover):** Implementasi logika acak peran & kata, alur oper HP, acak urutan bicara, fase timer, fase voting/eliminasi, tebakan Mr. White, dan layar pemenang.
5. **Task 5 (Spyfall):** Implementasi logika acak lokasi/peran & mata-mata, alur oper HP, fase timer tanya-jawab, dan layar reveal/hasil ronde.
6. **Task 6 (Polish & APK):** Tes seluruh alur *pass-and-play* di HP, pastikan tidak ada kebocoran peran saat *back* atau geser jari, lalu jalankan `flutter build apk --release --split-per-abi`.