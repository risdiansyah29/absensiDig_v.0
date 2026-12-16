import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_service.dart';
import '../../core/utils/error_translator.dart';
import '../models/monthly_report_model.dart';
import '../models/weekly_report_model.dart';

/// Repository pembacaan 2 view pelaporan yang dipakai Guru & Orang Tua:
/// `v_weekly_attendance_report` dan `v_monthly_attendance_report`.
/// Selaras dengan `src/services/reportService.js`.
class ReportRepository {
  SupabaseClient get _client => SupabaseService.requireClient();

  Future<List<WeeklyReportModel>> fetchWeeklyReport({
    String? weekStart,
    String? classId,
    String? studentId,
  }) async {
    try {
      var filter = _client.from('v_weekly_attendance_report').select('*');

      if (weekStart != null && weekStart.isNotEmpty) {
        filter = filter.eq('week_start', weekStart);
      }
      if (classId != null && classId.isNotEmpty && classId != 'semua') {
        filter = filter.eq('class_id', classId);
      }
      if (studentId != null && studentId.isNotEmpty) {
        filter = filter.eq('student_id', studentId);
      }

      final rows = await filter
          .order('week_start', ascending: false)
          .order('class_name', ascending: true)
          .order('student_name', ascending: true);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(WeeklyReportModel.fromJson)
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat laporan mingguan siswa.'),
      );
    }
  }

  Future<List<MonthlyReportModel>> fetchMonthlyReport({
    String? yearMonth,
    String? phase,
    String? classId,
  }) async {
    try {
      var filter = _client.from('v_monthly_attendance_report').select('*');

      if (yearMonth != null && yearMonth.isNotEmpty) {
        filter = filter.eq('year_month', yearMonth);
      }
      if (phase != null && phase.isNotEmpty && phase != 'semua') {
        filter = filter.eq('phase', phase);
      }
      if (classId != null && classId.isNotEmpty && classId != 'semua') {
        filter = filter.eq('class_id', classId);
      }

      final rows = await filter
          .order('class_name', ascending: true)
          .order('student_name', ascending: true);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(MonthlyReportModel.fromJson)
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(
          err,
          'Gagal memuat rekapitulasi absensi bulanan.',
        ),
      );
    }
  }
}
