import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Pemetaan ENUM `public.attendance_status` pada PostgreSQL Supabase.
enum AttendanceStatus {
  hadir('hadir', 'Hadir', 'Hadir', 'H'),
  terlambat('terlambat', 'Terlambat', 'Telat', 'T'),
  sakit('sakit', 'Sakit', 'Sakit', 'S'),
  izin('izin', 'Izin', 'Izin', 'I'),
  alpa('alpa', 'Alpa', 'Alpa', 'A'),
  pulangAwal('pulang_awal', 'Pulang Awal', 'Pulang', 'P');

  const AttendanceStatus(
    this.value,
    this.label,
    this.shortLabel,
    this.code,
  );

  final String value;
  final String label;
  final String shortLabel;
  final String code;

  Color accentColor(AppSemanticColors c) => switch (this) {
        AttendanceStatus.hadir => c.hadir,
        AttendanceStatus.terlambat => c.terlambat,
        AttendanceStatus.sakit => c.sakit,
        AttendanceStatus.izin => c.izin,
        AttendanceStatus.alpa => c.alpa,
        AttendanceStatus.pulangAwal => c.pulangAwal,
      };

  Color textColor(AppSemanticColors c) => switch (this) {
        AttendanceStatus.hadir => c.hadirText,
        AttendanceStatus.terlambat => c.terlambatText,
        AttendanceStatus.sakit => c.sakitText,
        AttendanceStatus.izin => c.izinText,
        AttendanceStatus.alpa => c.alpaText,
        AttendanceStatus.pulangAwal => c.pulangAwalText,
      };

  static AttendanceStatus? fromString(String? raw) {
    final clean = (raw ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    if (clean.isEmpty) return null;
    if (clean == 'hadir' || clean == 'h') return AttendanceStatus.hadir;
    if (clean == 'terlambat' || clean == 'telat' || clean == 't') {
      return AttendanceStatus.terlambat;
    }
    if (clean == 'sakit' || clean == 's') return AttendanceStatus.sakit;
    if (clean == 'izin' || clean == 'i') return AttendanceStatus.izin;
    if (clean == 'alpa' || clean == 'alfa' || clean == 'a') {
      return AttendanceStatus.alpa;
    }
    if (clean == 'pulang_awal' ||
        clean == 'pulangawal' ||
        clean == 'izin_setengah_hari' ||
        clean == 'p') {
      return AttendanceStatus.pulangAwal;
    }
    return null;
  }
}

/// Pemetaan ENUM `public.academic_phase` dan helper konfigurasi sekolah.
class SchoolConfig {
  SchoolConfig._();

  static const Map<String, String> phaseLabels = {
    'fase_a': 'Fase A (Kelas 1–2)',
    'fase_b': 'Fase B (Kelas 3–4)',
    'fase_c': 'Fase C (Kelas 5–6)',
  };

  static const Map<String, String> phaseShortLabels = {
    'fase_a': 'Fase A',
    'fase_b': 'Fase B',
    'fase_c': 'Fase C',
  };

  static String formatPhaseLabel(String? phase) {
    if (phase == null || phase.isEmpty) return '-';
    return phaseLabels[phase] ?? phase;
  }

  static String formatRoleLabel(String? role) {
    switch (role) {
      case 'tim_kelas':
        return 'Wali Kelas / Guru';
      case 'orang_tua':
        return 'Orang Tua / Wali';
      case 'admin_it':
        return 'IT / Manajemen';
      case 'admin_tu':
        return 'Admin TU / Operator';
      case 'manajemen':
        return 'Kepala Sekolah';
      case 'keuangan':
        return 'Bagian Keuangan';
      case 'uks':
        return 'Petugas UKS';
      default:
        return role ?? 'Pengguna';
    }
  }

  static bool isMobileSupportedRole(String? role) {
    return role == 'tim_kelas' || role == 'orang_tua';
  }

  static String notificationTypeForStatus(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.terlambat:
        return 'late_alert';
      case AttendanceStatus.sakit:
        return 'health_notice';
      case AttendanceStatus.izin:
      case AttendanceStatus.alpa:
        return 'absence_alert';
      case AttendanceStatus.hadir:
      case AttendanceStatus.pulangAwal:
        return 'general';
    }
  }

  static String uksFollowupLabel(String? status) {
    switch (status) {
      case 'perlu_pemantauan':
        return 'Perlu Pemantauan';
      case 'dalam_penanganan':
        return 'Dalam Penanganan UKS';
      case 'sudah_ditangani':
        return 'Sudah Ditangani';
      case 'tidak_perlu':
      default:
        return 'Tidak Perlu';
    }
  }

  static String calendarEventLabel(String? eventType) {
    switch (eventType) {
      case 'libur_nasional':
        return 'Libur Nasional';
      case 'cuti_bersama':
        return 'Cuti Bersama';
      case 'libur_sekolah':
        return 'Libur Sekolah';
      case 'kegiatan_khusus':
        return 'Kegiatan Khusus';
      case 'ujian':
        return 'Ujian / Penilaian';
      default:
        return 'Agenda Sekolah';
    }
  }

  static Color calendarEventColor(String? eventType, AppSemanticColors c) {
    switch (eventType) {
      case 'libur_nasional':
        return c.sakit;
      case 'cuti_bersama':
        return c.terlambat;
      case 'libur_sekolah':
        return c.alpa;
      case 'kegiatan_khusus':
        return c.brandTeal;
      case 'ujian':
        return c.izin;
      default:
        return c.mutedInk;
    }
  }

  /// Akun uji pilot dari `supabase/seed.sql` untuk memudahkan demo di mode dev.
  static const Map<String, ({String label, String email, String password})>
      demoAccounts = {
    'tim_kelas': (
      label: 'Wali Kelas / Guru (Kelas 5 Binangkit)',
      email: 'wali.5binangkit@binekas.sch.id',
      password: 'Binekas2026!',
    ),
    'orang_tua': (
      label: 'Orang Tua / Wali (Ananda Rafli)',
      email: 'ortu.rafli@binekas.sch.id',
      password: 'Binekas2026!',
    ),
  };
}
