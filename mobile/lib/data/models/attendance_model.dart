import '../../core/constants/school_config.dart';

/// Model baris tabel `public.attendances`.
class AttendanceModel {
  const AttendanceModel({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.academicYearId,
    required this.attendanceDate,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.lateMinutes = 0,
    this.inputMethod = 'manual',
    this.notes,
    this.healthNotes,
    this.uksFollowupStatus = 'tidak_perlu',
    this.uksFollowupNotes,
    this.recordedBy,
    this.updatedBy,
    this.correctionReason,
    this.createdAt,
    this.updatedAt,
    this.studentName,
    this.studentNis,
    this.className,
  });

  final String id;
  final String studentId;
  final String classId;
  final String academicYearId;
  final String attendanceDate;
  final AttendanceStatus status;
  final String? checkInTime;
  final String? checkOutTime;
  final int lateMinutes;
  final String inputMethod;
  final String? notes;
  final String? healthNotes;
  final String uksFollowupStatus;
  final String? uksFollowupNotes;
  final String? recordedBy;
  final String? updatedBy;
  final String? correctionReason;
  final String? createdAt;
  final String? updatedAt;
  final String? studentName;
  final String? studentNis;
  final String? className;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    final studentMap = json['students'] is Map<String, dynamic>
        ? json['students'] as Map<String, dynamic>
        : null;
    final classMap = json['classes'] is Map<String, dynamic>
        ? json['classes'] as Map<String, dynamic>
        : null;

    return AttendanceModel(
      id: (json['id'] ?? '').toString(),
      studentId: (json['student_id'] ?? '').toString(),
      classId: (json['class_id'] ?? '').toString(),
      academicYearId: (json['academic_year_id'] ?? '').toString(),
      attendanceDate: (json['attendance_date'] ?? '').toString(),
      status: AttendanceStatus.fromString(json['status']?.toString()) ??
          AttendanceStatus.hadir,
      checkInTime: json['check_in_time']?.toString(),
      checkOutTime: json['check_out_time']?.toString(),
      lateMinutes: (json['late_minutes'] as num?)?.toInt() ?? 0,
      inputMethod: (json['input_method'] ?? 'manual').toString(),
      notes: json['notes']?.toString(),
      healthNotes: json['health_notes']?.toString(),
      uksFollowupStatus: (json['uks_followup_status'] ?? 'tidak_perlu').toString(),
      uksFollowupNotes: json['uks_followup_notes']?.toString(),
      recordedBy: json['recorded_by']?.toString(),
      updatedBy: json['updated_by']?.toString(),
      correctionReason: json['correction_reason']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      studentName: studentMap?['full_name']?.toString(),
      studentNis: studentMap?['nis']?.toString(),
      className: classMap?['name']?.toString(),
    );
  }
}
