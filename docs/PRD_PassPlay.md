# Product Requirements Document (PRD): PassPlay (Edisi Lengkap 9 Game)

## 1. Ringkasan Produk
- **Nama Aplikasi:** PassPlay
- **Package Name:** `passplay` (Android ID: `id.passplay.app`)
- **Platform:** Android (Flutter, release APK standalone)
- **Konsep:** Aplikasi moderator digital *offline-first* untuk permainan kelompok *pass-and-play* (satu HP dioper-oper) tanpa perlu 1 orang mengorbankan giliran bermainnya untuk menjadi moderator.
- **Total Game (Roadmap):** 9 Game (Undercover, Spyfall, Chameleon, Who Am I, Just One, Wavelength, Fake Artist, Heads Up!, Werewolf/Mafia).
- **Prinsip Utama:**
  - Tanpa backend dan tanpa internet (*offline-first*).
  - UI *dark-mode* flat kontras tinggi (nyaman di tempat nongkrong minim cahaya).
  - Tipografi `JetBrains Mono` untuk aksen angka, timer, dan label peran.
  - Layar tidak mati saat timer diskusi berjalan (`wakelock_plus`).
  - Distribusi APK mandiri (`flutter build apk --release --split-per-abi`) tanpa Play Store.

---

## 2. Tech Stack & Arsitektur Folder
- **Framework:** Flutter (Dart, null-safe)
- **Dependencies Fase 1–2 (Inti):** `shared_preferences`, `wakelock_plus`, `google_fonts`
- **Dependencies Fase 3–4 (Ekspansi):**
  - `sensors_plus` (untuk sensor kemiringan HP di *Heads Up!*)
  - `flutter_tts` (opsional, untuk suara narasi moderator fase malam di *Werewolf*)

```text
lib/
├── main.dart
├── core/
│   ├── theme/app_theme.dart
│   ├── models/
│   │   ├── player.dart
│   │   ├── undercover_word.dart
│   │   ├── spyfall_location.dart
│   │   └── game_pack_models.dart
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
    ├── undercover/       # Fase 1 (MVP)
    ├── spyfall/          # Fase 1 (MVP)
    ├── chameleon/        # Fase 2 (Plug-and-Play)
    ├── who_am_i/         # Fase 2 (Plug-and-Play)
    ├── just_one/         # Fase 2 (Plug-and-Play)
    ├── wavelength/       # Fase 3 (UI Interaktif)
    ├── fake_artist/      # Fase 3 (UI Interaktif)
    ├── heads_up/         # Fase 3 (UI Interaktif)
    └── werewolf/         # Fase 4 (Logika Kompleks)
assets/
└── games/
    ├── undercover_words.json
    ├── spyfall_locations.json
    ├── chameleon_grids.json
    ├── characters.json
    ├── just_one_words.json
    ├── wavelength_spectrums.json
    ├── fake_artist_words.json
    └── heads_up_decks.json
```

---

## 3. Spesifikasi Inti & Komponen Reusable

### Fondasi & Tema (`lib/core/` & `lib/data/`)
- **Tema:** Dark-mode flat (background `#0E0E12`, surface `#181820`).
- **Aksen Peran:** Warga/Civilian (biru/teal), Undercover/Werewolf (oranye/merah), Mr. White (putih/abu terang), Spy/Chameleon/Fake Artist (kuning/amber).
- **Penyimpanan:** Data game dari JSON statis di `assets/games/`. Daftar nama pemain terakhir tersimpan otomatis di `shared_preferences`.

### Home Screen & Manajemen Pemain
- Kartu pilihan 9 game yang dikelompokkan berdasarkan kategori atau status fase, lengkap dengan deskripsi singkat dan jumlah pemain ideal.
- Tambah/hapus pemain dengan validasi nama kosong/duplikat, batas minimal pemain menyesuaikan game yang dipilih (default minimal 3 pemain).

### Komponen Reusable (`lib/shared_widgets/`)
1. `PassScreen` (`pass_screen.dart`): Layar transisi `"Oper HP ke [Nama Pemain]"` + tombol `"Saya sudah pegang HP"`.
2. `HoldToReveal` (`hold_to_reveal.dart`): `GestureDetector` (`onTapDown`, `onTapUp`, `onTapCancel`) + `HapticFeedback.mediumImpact()`. Kartu tertutup otomatis saat jari dilepas. Proteksi tombol *back* Android (`PopScope`).
3. `CountdownTimer` (`countdown_timer.dart`): Opsi durasi fleksibel (3 / 5 / 7 menit), font `JetBrains Mono`, tombol Pause/Resume, getar (`heavyImpact`) saat waktu habis, serta layar tetap menyala (`wakelock_plus`).

---

## 4. Roadmap & Spesifikasi 9 Game

### Fase 1: MVP Inti
1. **Undercover**
   - Bagi peran acak (Warga / Undercover / Mr. White) dari `undercover_words.json`.
   - Kata Mr. White dikosongkan.
   - Alur: `PassScreen` → `HoldToReveal` → Acak urutan bicara → `CountdownTimer` → Voting & eliminasi → Cek kondisi menang (termasuk kesempatan Mr. White menebak kata).
2. **Spyfall**
   - Ambil 1 lokasi & daftar peran dari `spyfall_locations.json`.
   - 1 pemain menjadi Mata-mata (tidak tahu lokasi), pemain lain tahu lokasi & perannya masing-masing.
   - Alur: `PassScreen` → `HoldToReveal` → `CountdownTimer` tanya-jawab → Opsi tuduh Spy atau Spy tebak lokasi → Layar hasil ronde.

### Fase 2: Ekspansi Plug-and-Play (Memakai Ulang Komponen Inti)
3. **Chameleon**
   - Tampilkan grid 4x4 berisi 16 kata dalam satu tema dari `chameleon_grids.json`.
   - Alur `PassScreen` → `HoldToReveal`: semua pemain melihat koordinat kata rahasia (misal `B3 - Harimau`), kecuali 1 *Chameleon* yang hanya melihat grid tanpa tahu koordinatnya.
   - Tiap pemain menyebut 1 kata petunjuk → Voting siapa Chameleon → Jika tertangkap, Chameleon diberi 1 kesempatan menebak kata dari grid.
4. **Who Am I (20 Questions - Mode Terbalik)**
   - Ambil 1 karakter unik untuk tiap pemain dari `characters.json`.
   - Saat pemain X menahan `HoldToReveal`, layar menampilkan **identitas semua pemain KECUALI dirinya sendiri** (`Kamu = ???`).
   - Pemain bergantian mengajukan pertanyaan *yes/no* hingga berhasil menebak siapa dirinya.
5. **Just One (Co-op)**
   - 1 pemain jadi Penebak (tidak melihat kata rahasia).
   - Pemain lain bergantian lewat `PassScreen` untuk mengetik 1 kata petunjuk secara diam-diam.
   - Sistem otomatis membandingkan dan **menyaring/menghapus petunjuk yang kembar** (case-insensitive) sebelum menampilkan sisa petunjuk yang valid kepada Penebak.

### Fase 3: Ekspansi UI Interaktif
6. **Wavelength**
   - Tampilkan 2 kutub berlawanan (misal: `Dingin` ↔ `Panas`) dari `wavelength_spectrums.json`.
   - 1 pemain jadi *Psychic* (melihat posisi jarum target rahasia `0–100` lewat `HoldToReveal`) dan memberi 1 petunjuk kata.
   - Teman-temannya menggeser jarum/slider setengah lingkaran di layar untuk menebak posisi target, lalu buka target aslinya dan hitung skor jarak.
7. **Fake Artist Goes to New York**
   - Ambil 1 kata objek dari `fake_artist_words.json`. Bagikan ke semua pemain lewat `HoldToReveal`, kecuali 1 *Fake Artist* yang hanya melihat tanda `?`.
   - Sediakan kanvas putih sederhana (`CustomPainter`). Tiap pemain bergantian menggambar **hanya 1 garis** tanpa mengangkat jari (maksimal 2 putaran) lalu oper HP.
   - Diskusi dan voting siapa si Fake Artist berdasarkan gambar setengah jadi tersebut.
8. **Heads Up! / Tebak Gaya**
   - Pilih kategori/deck dari `heads_up_decks.json`.
   - HP menghadap ke depan (di dahi penebak), teman-teman memberi petunjuk.
   - Gunakan `sensors_plus` (miring ke bawah = Benar, miring ke atas = Pass) + fallback tombol layar untuk kompatibilitas semua HP. Hitung skor selama timer (60/90 detik).

### Fase 4: Logika Kompleks & Konten Tambahan
9. **Werewolf / Mafia**
   - State machine fase **Malam → Pagi → Diskusi → Voting**.
   - Peran minimal: Werewolf, Seer (Penerawang), Doctor (Pelindung), dan Warga.
   - Opsi panduan suara moderator otomatis menggunakan `flutter_tts` saat fase tutup mata di malam hari, serta pelacakan pemain hidup/mati dan pengecekan kondisi menang otomatis.

### Fitur Pendukung (Pasca-MVP)
- Pelacakan riwayat kata/lokasi yang sudah dipakai agar tidak berulang.
- Paket kata kustom buatan pengguna (*inside joke* kelompok) yang disimpan lokal.
- Skor/leaderboard per sesi yang bisa di-reset.

---

## 5. Daftar Task Eksekusi (Berurutan untuk Antigravity)

- **Task 1 (Setup & Data Fase 1):** Setup `pubspec.yaml`, `app_theme.dart`, `wakelock_helper.dart`, model inti, `local_storage.dart`, `json_loader.dart`, serta isi `undercover_words.json` dan `spyfall_locations.json`.
- **Task 2 (Shared Widgets):** Buat `pass_screen.dart`, `hold_to_reveal.dart` (dengan `PopScope`), dan `countdown_timer.dart`.
- **Task 3 (Home & Lobby):** Buat `home_screen.dart` dengan manajemen pemain + validasi + simpan otomatis ke `shared_preferences`.
- **Task 4 (Fase 1 - Undercover & Spyfall):** Implementasi penuh alur kedua game MVP.
- **Task 5 (Fase 2 - Chameleon, Who Am I, Just One):** Tambahkan file JSON dan modul game yang memanfaatkan ulang `PassScreen` & `HoldToReveal`.
- **Task 6 (Fase 3 - Wavelength, Fake Artist, Heads Up!):** Tambahkan `sensors_plus`, buat widget slider spektrum, kanvas `CustomPainter`, dan integrasi *accelerometer*.
- **Task 7 (Fase 4 - Werewolf):** Tambahkan `flutter_tts` (opsional) dan bangun *state machine* malam/siang Werewolf.
- **Task 8 (Polish & Build APK):** Uji menyeluruh di perangkat Android nyata, pastikan tidak ada kebocoran peran, lalu jalankan `flutter build apk --release --split-per-abi`.