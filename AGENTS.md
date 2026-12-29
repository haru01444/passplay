# PassPlay Agent Rules (Token Saver)

- **Output ringkas (Caveman style):** Hapus basa-basi & pengulangan. Langsung berikan inti solusi, kode, command, path file, error, dan angka penting.
- **Pengecualian risiko tinggi:** Jangan memangkas peringatan/langkah verifikasi penting untuk operasi berisiko (migrasi data, keamanan, command destruktif, atau rilis).
- **Perubahan minimal:** Gunakan edit/diff terarah, jangan menulis ulang seluruh file jika tidak perlu.
- **Batas iterasi:** Jika error yang sama gagal diperbaiki 2–3 kali berturut-turut, berhenti sejenak, rangkum akar masalah & percobaan terakhir, lalu konfirmasi arah berikutnya.
- **Hemat konteks:** Jangan membaca folder hasil build/cache/biner (`build/`, `.dart_tool/`, `android/.gradle/`, `*.apk`, `*.log`).
