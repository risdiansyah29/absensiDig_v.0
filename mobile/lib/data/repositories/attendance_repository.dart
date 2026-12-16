import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/school_config.dart';
import '../../core/supabase/supabase_service.dart';
import '../../core/utils/error_translator.dart';
import '../models/attendance_model.dart';

class BulkAttendanceRecordInput {
  const BulkAttendanceRecordInput({
    required this.studentId,
    required this.classId,
    required this.academicYearId,
    required this.attendanceDate,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.lateMinutes = 0,
    this.notes,
    this.healthNotes,
    this.correctionReason,
  });

  final String studentId;
  final String classId;
  final String academicYearId;
  final String attendanceDate;
  final AttendanceStatus status;
  final String? checkInTime;
  final String? checkOutTime;
  final int lateMinutes;
  final String? notes;
  final String? healthNotes;
  final String? correctionReason;
}

/// Repository pencatatan absensi manual harian siswa (`public.attendances`).
/// Selaras dengan `src/services/attendanceService.js` (tanpa QR scan).
class AttendanceRepository {
  SupabaseClient get _client => SupabaseService.requireClient();

  static const String _attendanceSelect =
      'id, student_id, class_id, academic_year_id, attendance_date, '
      'status, check_in_time, check_out_time, late_minutes, input_method, '
      'notes, health_notes, uks_followup_status, uks_followup_notes, '
      'recorded_by, updated_by, correction_reason, created_at, updated_at, '
      'students:student_id (id, nis, nisn, full_name, gender, class_id), '
      'classes:class_id (id, code, name, phase)';

  Future<List<AttendanceModel>> fetchDailyAttendance({
    String? date,
    String? startDate,
    String? endDate,
    String? classId,
    String? studentId,
    String? academicYearId,
  }) async {
    try {
      var filter = _client.from('attendances').select(_attendanceSelect);

      if (date != null && date.isNotEmpty) {
        filter = filter.eq('attendance_date', date);
      }
      if (startDate != null && startDate.isNotEmpty) {
        filter = filter.gte('attendance_date', startDate);
      }
      if (endDate != null && endDate.isNotEmpty) {
        filter = filter.lte('attendance_date', endDate);
      }
      if (classId != null && classId.isNotEmpty && classId != 'semua') {
        filter = filter.eq('class_id', classId);
      }
      if (studentId != null && studentId.isNotEmpty) {
        filter = filter.eq('student_id', studentId);
      }
      if (academicYearId != null && academicYearId.isNotEmpty) {
        filter = filter.eq('academic_year_id', academicYearId);
      }

      final rows = await filter
          .order('attendance_date', ascending: false)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(AttendanceModel.fromJson)
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat catatan absensi harian.'),
      );
    }
  }

  Future<AttendanceModel> saveSingleAttendance({
    String? attendanceId,
    required String studentId,
    required String classId,
    required String academicYearId,
    required String attendanceDate,
    required AttendanceStatus status,
    String? checkInTime,
    String? checkOutTime,
    int lateMinutes = 0,
    String inputMethod = 'manual',
    String? notes,
    String? healthNotes,
    String? correctionReason,
    bool updateOnly = false,
  }) async {
    try {
      final cleanLate = (status == AttendanceStatus.terlambat ||
              status == AttendanceStatus.pulangAwal)
          ? (lateMinutes < 0 ? 0 : lateMinutes)
          : 0;

      final cleanNotes = (notes != null && notes.trim().isNotEmpty)
          ? notes.trim()
          : null;
      final cleanHealthNotes = (status == AttendanceStatus.sakit &&
              healthNotes != null &&
              healthNotes.trim().isNotEmpty)
          ? healthNotes.trim()
          : null;
      final cleanReason =
          (correctionReason != null && correctionReason.trim().isNotEmpty)
              ? correctionReason.trim()
              : null;

      if ((attendanceId != null && attendanceId.isNotEmpty) || updateOnly) {
        final updatePayload = <String, dynamic>{
          'status': status.value,
          'late_minutes': cleanLate,
          'input_method': inputMethod,
          'notes': cleanNotes,
          'health_notes': cleanHealthNotes,
          'check_in_time': checkInTime,
          'check_out_time': checkOutTime,
          'correction_reason':
              cleanReason ?? 'Koreksi / pembaruan data kehadiran',
        };

        var query = _client.from('attendances').update(updatePayload);
        if (attendanceId != null && attendanceId.isNotEmpty) {
          query = query.eq('id', attendanceId);
        } else {
          query = query
              .eq('student_id', studentId)
              .eq('attendance_date', attendanceDate);
        }

        final saved = await query.select('*').single();
        return AttendanceModel.fromJson(saved);
      }

      final upsertPayload = <String, dynamic>{
        'student_id': studentId,
        'class_id': classId,
        'academic_year_id': academicYearId,
        'attendance_date': attendanceDate,
        'status': status.value,
        'check_in_time': checkInTime,
        'check_out_time': checkOutTime,
        'late_minutes': cleanLate,
        'input_method': inputMethod,
        'notes': cleanNotes,
        'health_notes': cleanHealthNotes,
        'correction_reason': cleanReason,
      };

      final saved = await _client
          .from('attendances')
          .upsert(upsertPayload, onConflict: 'student_id,attendance_date')
          .select('*')
          .single();

      return AttendanceModel.fromJson(saved);
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal menyimpan catatan absensi.'),
      );
    }
  }

  Future<List<AttendanceModel>> bulkUpsertAttendance(
    List<BulkAttendanceRecordInput> records,
  ) async {
    if (records.isEmpty) {
      throw Exception('Tidak ada baris absensi valid untuk disimpan.');
    }

    try {
      final payload = records.map((rec) {
        return <String, dynamic>{
          'student_id': rec.studentId,
          'class_id': rec.classId,
          'academic_year_id': rec.academicYearId,
          'attendance_date': rec.attendanceDate,
          'status': rec.status.value,
          'check_in_time': rec.checkInTime,
          'check_out_time': rec.checkOutTime,
          'late_minutes': rec.status == AttendanceStatus.terlambat
              ? (rec.lateMinutes < 0 ? 0 : rec.lateMinutes)
              : 0,
          'input_method': 'manual',
          'notes': rec.notes,
          'health_notes': rec.healthNotes,
          'correction_reason': rec.correctionReason,
        };
      }).toList();

      final rows = await _client
          .from('attendances')
          .upsert(payload, onConflict: 'student_id,attendance_date')
          .select('*');

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(AttendanceModel.fromJson)
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal menyimpan absensi massal.'),
      );
    }
  }
}
