import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_service.dart';
import '../../core/utils/error_translator.dart';
import '../models/academic_calendar_model.dart';
import '../models/academic_year_model.dart';
import '../models/class_model.dart';
import '../models/student_model.dart';

/// Repository master data dinamis dari Supabase.
/// Selaras dengan `src/services/masterDataService.js`.
class MasterDataRepository {
  SupabaseClient get _client => SupabaseService.requireClient();

  Future<AcademicYearModel?> fetchActiveAcademicYear() async {
    try {
      final data = await _client
          .from('academic_years')
          .select('*')
          .eq('is_active', true)
          .limit(1)
          .maybeSingle();
      if (data == null) return null;
      return AcademicYearModel.fromJson(data);
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat tahun ajaran aktif.'),
      );
    }
  }

  Future<List<AcademicYearModel>> fetchAllAcademicYears() async {
    try {
      final rows = await _client
          .from('academic_years')
          .select('*')
          .gte('name', '2024/2025')
          .order('name', ascending: false)
          .order('semester', ascending: true);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(AcademicYearModel.fromJson)
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat daftar tahun ajaran.'),
      );
    }
  }

  Future<List<ClassModel>> fetchClasses([String? academicYearId]) async {
    try {
      var filter = _client
          .from('classes')
          .select(
            'id, academic_year_id, code, name, grade_level, phase, school_start_time, school_end_time, is_active',
          )
          .eq('is_active', true);

      if (academicYearId != null && academicYearId.isNotEmpty) {
        filter = filter.eq('academic_year_id', academicYearId);
      }

      final rows = await filter
          .order('grade_level', ascending: true)
          .order('name', ascending: true);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map((row) => ClassModel.fromJson(row))
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat daftar kelas.'),
      );
    }
  }

  Future<List<StudentModel>> fetchStudents({
    String? classId,
    bool includeParents = true,
  }) async {
    try {
      final selectClause = includeParents
          ? 'id, nis, nisn, full_name, gender, birth_date, class_id, '
              'medical_notes, emergency_contact_name, emergency_contact_phone, is_active, '
              'classes:class_id (id, code, name, grade_level, phase, school_start_time, school_end_time), '
              'student_parents (id, parent_id, relationship, is_primary_contact, receive_whatsapp, '
              'profiles:parent_id (id, full_name, phone, email))'
          : 'id, nis, nisn, full_name, gender, birth_date, class_id, '
              'medical_notes, emergency_contact_name, emergency_contact_phone, is_active, '
              'classes:class_id (id, code, name, grade_level, phase, school_start_time, school_end_time)';

      var filter = _client
          .from('students')
          .select(selectClause)
          .eq('is_active', true);

      if (classId != null && classId.isNotEmpty) {
        filter = filter.eq('class_id', classId);
      }

      final rows = await filter
          .order('full_name', ascending: true)
          .range(0, 4999);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map((row) => StudentModel.fromJson(row))
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat daftar siswa.'),
      );
    }
  }

  Future<List<AcademicCalendarEvent>> fetchAcademicCalendar([
    String? academicYearId,
  ]) async {
    try {
      var filter = _client
          .from('academic_calendar')
          .select(
            'id, academic_year_id, event_date, title, description, event_type, is_school_day, applies_to_phase',
          );

      if (academicYearId != null && academicYearId.isNotEmpty) {
        filter = filter.eq('academic_year_id', academicYearId);
      }

      final rows = await filter.order('event_date', ascending: true);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(AcademicCalendarEvent.fromJson)
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat kalender akademik.'),
      );
    }
  }
}
