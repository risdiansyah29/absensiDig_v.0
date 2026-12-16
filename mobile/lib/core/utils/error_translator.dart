import 'package:supabase_flutter/supabase_flutter.dart';

/// Menerjemahkan error Supabase / PostgreSQL / Edge Functions ke bahasa Indonesia.
/// Selaras dengan `src/services/errorTranslator.js`.
class ErrorTranslator {
  ErrorTranslator._();

  static String translate(
    Object? error, [
    String fallback = 'Terjadi kendala saat memproses data.',
  ]) {
    if (error == null) return fallback;
    if (error is StateError) return error.message;

    String code = '';
    String msg = '';
    String details = '';

    if (error is PostgrestException) {
      code = error.code ?? '';
      msg = error.message.trim();
      details = (error.details ?? '').toString().trim();
    } else if (error is AuthException) {
      code = error.statusCode ?? '';
      msg = error.message.trim();
    } else if (error is FunctionException) {
      code = '${error.status}';
      details = (error.details ?? '').toString().trim();
      msg = error.reasonPhrase?.trim() ?? details;
    } else {
      msg = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
    }

    final combined = '$msg $details'.toLowerCase();

    if (code == '23514' || combined.contains('check_violation')) {
      if (combined.contains('hari libur')) {
        return msg.isNotEmpty
            ? msg
            : 'Tanggal yang dipilih merupakan hari libur akademik; siswa tidak dapat ditandai Alpa.';
      }
      if (combined.contains('chk_attendances_time_order')) {
        return 'Jam pulang (check-out) tidak boleh lebih awal dari jam masuk (check-in).';
      }
      return msg.isNotEmpty ? msg : 'Data tidak memenuhi aturan validasi sistem.';
    }

    if (code == '42501' ||
        combined.contains('insufficient_privilege') ||
        combined.contains('row-level security') ||
        combined.contains('permission denied')) {
      if (combined.contains('uks')) {
        return 'Petugas UKS hanya diperbolehkan memperbarui catatan kesehatan dan tindak lanjut UKS.';
      }
      if (combined.contains('row-level security')) {
        return 'Akses ditolak: akun Anda hanya dapat mengelola data sesuai peran dan kelas yang diampu.';
      }
      return msg.isNotEmpty
          ? msg
          : 'Anda tidak memiliki hak akses untuk melakukan perubahan ini.';
    }

    if (code == '23505') {
      if (combined.contains('uq_attendances_student_date')) {
        return 'Absensi siswa untuk tanggal ini sudah tercatat.';
      }
      return 'Data yang sama sudah terdaftar di sistem.';
    }

    if (code == 'PGRST116' ||
        code == 'P0002' ||
        combined.contains('no_data_found')) {
      return msg.isNotEmpty
          ? msg
          : 'Data yang diminta tidak ditemukan atau di luar jangkauan akses Anda.';
    }

    if (combined.contains('invalid login credentials')) {
      return 'Email atau kata sandi yang Anda masukkan salah.';
    }
    if (combined.contains('email not confirmed')) {
      return 'Email akun belum terkonfirmasi. Hubungi Tim IT Sekolah Binekas.';
    }
    if (combined.contains('over_request_rate_limit') ||
        combined.contains('too many requests')) {
      return 'Terlalu banyak permintaan dalam waktu singkat. Coba lagi beberapa saat.';
    }
    if (combined.contains('failed to send a request to the edge function')) {
      return 'Gagal terhubung ke Edge Function Supabase.';
    }

    return msg.isNotEmpty ? msg : fallback;
  }

  static bool isEdgeFunctionUnavailable(Object? error) {
    if (error == null) return false;
    if (error is FunctionException) {
      if (error.status == 404 || error.status == 502 || error.status == 503) {
        return true;
      }
    }
    final msg = error.toString().toLowerCase();
    return msg.contains('failed to send') ||
        msg.contains('404') ||
        msg.contains('not found') ||
        msg.contains('edge function') ||
        msg.contains('socketexception') ||
        msg.contains('clientexception');
  }
}
