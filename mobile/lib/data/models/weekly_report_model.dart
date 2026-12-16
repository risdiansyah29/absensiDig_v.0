/// Model view `public.v_weekly_attendance_report`.
class WeeklyReportModel {
  const WeeklyReportModel({
    required this.studentId,
    required this.nis,
    this.nisn,
    required this.studentName,
    this.gender,
    required this.classId,
    required this.classCode,
    required this.className,
    required this.gradeLevel,
    required this.phase,
    required this.academicYearId,
    required this.academicYearName,
    required this.semester,
    required this.weekStart,
    required this.weekEnd,
    required this.isoYear,
    required this.isoWeek,
    required this.totalRecordedDays,
    required this.hadirCount,
    required this.terlambatCount,
    required this.sakitCount,
    required this.izinCount,
    required this.alpaCount,
    required this.pulangAwalCount,
    required this.totalLateMinutes,
    required this.attendanceRatePct,
    this.notesSummary,
  });

  final String studentId;
  final String nis;
  final String? nisn;
  final String studentName;
  final String? gender;
  final String classId;
  final String classCode;
  final String className;
  final int gradeLevel;
  final String phase;
  final String academicYearId;
  final String academicYearName;
  final int semester;
  final String weekStart;
  final String weekEnd;
  final int isoYear;
  final int isoWeek;
  final int totalRecordedDays;
  final int hadirCount;
  final int terlambatCount;
  final int sakitCount;
  final int izinCount;
  final int alpaCount;
  final int pulangAwalCount;
  final int totalLateMinutes;
  final double attendanceRatePct;
  final String? notesSummary;

  bool get needsAttention =>
      alpaCount >= 1 || sakitCount >= 2 || terlambatCount >= 2;

  factory WeeklyReportModel.fromJson(Map<String, dynamic> json) {
    return WeeklyReportModel(
      studentId: (json['student_id'] ?? '').toString(),
      nis: (json['nis'] ?? '').toString(),
      nisn: json['nisn']?.toString(),
      studentName: (json['student_name'] ?? '').toString(),
      gender: json['gender']?.toString(),
      classId: (json['class_id'] ?? '').toString(),
      classCode: (json['class_code'] ?? '').toString(),
      className: (json['class_name'] ?? '').toString(),
      gradeLevel: (json['grade_level'] as num?)?.toInt() ?? 1,
      phase: (json['phase'] ?? '').toString(),
      academicYearId: (json['academic_year_id'] ?? '').toString(),
      academicYearName: (json['academic_year_name'] ?? '').toString(),
      semester: (json['semester'] as num?)?.toInt() ?? 1,
      weekStart: (json['week_start'] ?? '').toString(),
      weekEnd: (json['week_end'] ?? '').toString(),
      isoYear: (json['iso_year'] as num?)?.toInt() ?? 0,
      isoWeek: (json['iso_week'] as num?)?.toInt() ?? 0,
      totalRecordedDays: (json['total_recorded_days'] as num?)?.toInt() ?? 0,
      hadirCount: (json['hadir_count'] as num?)?.toInt() ?? 0,
      terlambatCount: (json['terlambat_count'] as num?)?.toInt() ?? 0,
      sakitCount: (json['sakit_count'] as num?)?.toInt() ?? 0,
      izinCount: (json['izin_count'] as num?)?.toInt() ?? 0,
      alpaCount: (json['alpa_count'] as num?)?.toInt() ?? 0,
      pulangAwalCount: (json['pulang_awal_count'] as num?)?.toInt() ?? 0,
      totalLateMinutes: (json['total_late_minutes'] as num?)?.toInt() ?? 0,
      attendanceRatePct: (json['attendance_rate_pct'] as num?)?.toDouble() ?? 0,
      notesSummary: json['notes_summary']?.toString(),
    );
  }
}
