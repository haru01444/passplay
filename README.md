# PassPlay

Aplikasi moderator digital **offline-first** untuk permainan kelompok *pass-and-play* (satu HP dioper-oper) berbasis **Flutter**.

## Game MVP (v1)
- **Undercover** (termasuk **Mr. White** dengan mekanik tebak kata terakhir)
- **Spyfall** (dengan lokasi & peran konteks Indonesia)

## Fitur Utama
- 100% *offline-first* tanpa backend dan tanpa internet.
- Tema *dark-mode* flat kontras tinggi dengan tipografi `JetBrains Mono` untuk angka, timer, dan label peran.
- Daftar pemain tersimpan otomatis di perangkat via `shared_preferences`.
- Komponen *pass-and-play* reusable:
  - `PassScreen` — layar transisi `"Oper HP ke [Nama Pemain]"`
  - `HoldToReveal` — tahan kartu untuk melihat peran + haptic feedback, tertutup otomatis saat jari dilepas, dan proteksi tombol *back* Android (`PopScope`)
  - `CountdownTimer` — opsi durasi 3 / 5 / 7 menit, Pause/Resume, notifikasi getar + bunyi sistem, serta layar tetap menyala (`wakelock_plus`)

## Struktur Proyek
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
    │   ├── undercover_logic.dart
    │   └── undercover_screen.dart
    └── spyfall/
        ├── spyfall_logic.dart
        └── spyfall_screen.dart
assets/
└── games/
    ├── undercover_words.json
    └── spyfall_locations.json
```

## Menjalankan & Build APK
```bash
flutter pub get
flutter analyze
flutter test
flutter run

# Release APK standalone
flutter build apk --release --split-per-abi
```
