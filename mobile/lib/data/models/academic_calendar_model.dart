/// Model baris tabel `public.academic_calendar` serta hari libur nasional bawaan.
class AcademicCalendarEvent {
  const AcademicCalendarEvent({
    required this.id,
    this.academicYearId,
    required this.eventDate,
    required this.title,
    this.description,
    required this.eventType,
    required this.isSchoolDay,
    this.appliesToPhase,
    this.isNationalBuiltin = false,
  });

  final String id;
  final String? academicYearId;
  final String eventDate;
  final String title;
  final String? description;
  final String eventType;
  final bool isSchoolDay;
  final String? appliesToPhase;
  final bool isNationalBuiltin;

  factory AcademicCalendarEvent.fromJson(Map<String, dynamic> json) {
    return AcademicCalendarEvent(
      id: (json['id'] ?? '').toString(),
      academicYearId: json['academic_year_id']?.toString(),
      eventDate: (json['event_date'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      eventType: (json['event_type'] ?? 'libur_sekolah').toString(),
      isSchoolDay: json['is_school_day'] == true,
      appliesToPhase: json['applies_to_phase']?.toString(),
      isNationalBuiltin: false,
    );
  }
}
