/// Model baris tabel `public.academic_years`.
class AcademicYearModel {
  const AcademicYearModel({
    required this.id,
    required this.code,
    required this.name,
    required this.semester,
    this.startDate,
    this.endDate,
    required this.isActive,
  });

  final String id;
  final String code;
  final String name;
  final int semester;
  final String? startDate;
  final String? endDate;
  final bool isActive;

  String get displayLabel => '$name • Sem $semester';

  factory AcademicYearModel.fromJson(Map<String, dynamic> json) {
    return AcademicYearModel(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      semester: (json['semester'] as num?)?.toInt() ?? 1,
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      isActive: json['is_active'] == true,
    );
  }
}
