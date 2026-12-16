# Aplikasi Mobile Absensi Digital Sekolah Binekas (`mobile/`)

Aplikasi Flutter untuk peran **Guru / Wali Kelas (`tim_kelas`)** dan **Orang Tua / Wali (`orang_tua`)** yang terhubung langsung ke backend **Supabase** yang sama dengan web app (`src/`).

## Fitur yang Tersedia

- **Wali Kelas / Guru (`tim_kelas`)**
  - **Absensi Harian Manual** (tanpa scan QR): 6 status (`hadir`, `terlambat`, `sakit`, `izin`, `alpa`, `pulang_awal`), tombol **Tandai Semua Hadir**, proteksi hari libur akademik/nasional, edit detail jam/catatan/alasan koreksi audit log, dan kirim notifikasi WhatsApp orang tua.
  - **Rekap Bulanan**: membaca view `public.v_monthly_attendance_report`.
  - **Laporan Mingguan**: membaca view `public.v_weekly_attendance_report` + kirim laporan mingguan via WhatsApp.
  - **Kalender Akademik**: melihat agenda sekolah & libur nasional (`public.academic_calendar`).
- **Orang Tua / Wali (`orang_tua`)**
  - **Portal Keluarga**: pilih anak (`student_parents`), profil anak, ringkasan mingguan, riwayat harian, dan pesan sekolah (`public.parent_notifications`).
  - **Raport Bulanan**: ringkasan persentase kehadiran bulanan anak.
  - **Kalender Akademik**: melihat agenda sekolah & libur nasional.

## Menjalankan Secara Lokal

Dari folder `mobile/`:

```powershell
# Menggunakan file .env milik web app di root repo (VITE_SUPABASE_URL & VITE_SUPABASE_ANON_KEY otomatis terbaca):
flutter run -d chrome --dart-define-from-file=../.env

# Atau menggunakan mobile/.env sendiri (salin dari .env.example):
flutter run -d chrome --dart-define-from-file=.env

# Atau jalankan sebagai aplikasi Windows Desktop:
flutter run -d windows --dart-define-from-file=../.env
```

> Untuk menjalankan di HP / Emulator Android, install **Android Studio** terlebih dahulu, lalu jalankan `flutter doctor --android-licenses`.
