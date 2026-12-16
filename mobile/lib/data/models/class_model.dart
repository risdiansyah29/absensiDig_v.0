/// Model baris tabel `public.classes` (plus `is_homeroom` jika di-join dari `class_teachers`).
class ClassModel {
  const ClassModel({
    required this.id,
    this.academicYearId,
    required this.code,
    required this.name,
    required this.gradeLevel,
    required this.phase,
    required this.schoolStartTime,
    required this.schoolEndTime,
    this.isActive = true,
    this.isHomeroom = false,
  });

  final String id;
  final String? academicYearId;
  final String code;
  final String name;
  final int gradeLevel;
  final String phase;
  final String schoolStartTime;
  final String schoolEndTime;
  final bool isActive;
  final bool isHomeroom;

  String get startHHmm =>
      schoolStartTime.length >= 5 ? schoolStartTime.substring(0, 5) : '07:00';

  String get endHHmm =>
      schoolEndTime.length >= 5 ? schoolEndTime.substring(0, 5) : '14:00';

  factory ClassModel.fromJson(
    Map<String, dynamic> json, {
    bool isHomeroom = false,
  }) {
    return ClassModel(
      id: (json['id'] ?? '').toString(),
      academicYearId: json['academic_year_id']?.toString(),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      gradeLevel: (json['grade_level'] as num?)?.toInt() ?? 1,
      phase: (json['phase'] ?? 'fase_a').toString(),
      schoolStartTime: (json['school_start_time'] ?? '07:00:00').toString(),
      schoolEndTime: (json['school_end_time'] ?? '14:00:00').toString(),
      isActive: json['is_active'] != false,
      isHomeroom: isHomeroom || json['is_homeroom'] == true,
    );
  }
}
