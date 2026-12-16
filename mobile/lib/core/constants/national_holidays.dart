import '../../data/models/academic_calendar_model.dart';
import '../../data/models/academic_year_model.dart';

class NationalHolidayEntry {
  const NationalHolidayEntry({
    required this.eventDate,
    required this.title,
    required this.eventType,
    required this.description,
  });

  final String eventDate;
  final String title;
  final String eventType;
  final String description;

  AcademicCalendarEvent toCalendarEvent([String? academicYearId]) {
    return AcademicCalendarEvent(
      id: 'national-$eventDate-$eventType',
      academicYearId: academicYearId,
      eventDate: eventDate,
      title: title,
      description: description,
      eventType: eventType,
      isSchoolDay: false,
      appliesToPhase: null,
      isNationalBuiltin: true,
    );
  }
}

/// Daftar Hari Libur Nasional & Cuti Bersama RI (SKB 3 Menteri) 2025–2027.
/// Selaras dengan `src/constants/nationalHolidays.js`.
class NationalHolidays {
  NationalHolidays._();

  static const List<NationalHolidayEntry> entries = [
    // 2025
    NationalHolidayEntry(eventDate: '2025-01-01', title: 'Tahun Baru 2025 Masehi', eventType: 'libur_nasional', description: 'Hari Libur Nasional Tahun Baru 2025 Masehi (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-01-27', title: 'Isra Mikraj Nabi Muhammad SAW', eventType: 'libur_nasional', description: 'Hari Libur Nasional Isra Mikraj Nabi Muhammad SAW (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-01-28', title: 'Cuti Bersama Tahun Baru Imlek 2576 Kongzili', eventType: 'cuti_bersama', description: 'Cuti Bersama Tahun Baru Imlek 2576 Kongzili (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-01-29', title: 'Tahun Baru Imlek 2576 Kongzili', eventType: 'libur_nasional', description: 'Hari Libur Nasional Tahun Baru Imlek 2576 Kongzili (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-03-28', title: 'Cuti Bersama Hari Suci Nyepi (Tahun Baru Saka 1947)', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Suci Nyepi 1947 (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-03-29', title: 'Hari Suci Nyepi (Tahun Baru Saka 1947)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Suci Nyepi Tahun Baru Saka 1947 (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-03-31', title: 'Hari Raya Idulfitri 1446 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Idulfitri 1446 H Hari Pertama (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-04-01', title: 'Hari Raya Idulfitri 1446 Hijriah (Hari Kedua)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Idulfitri 1446 H Hari Kedua (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-04-02', title: 'Cuti Bersama Hari Raya Idulfitri 1446 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1446 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-04-03', title: 'Cuti Bersama Hari Raya Idulfitri 1446 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1446 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-04-04', title: 'Cuti Bersama Hari Raya Idulfitri 1446 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1446 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-04-07', title: 'Cuti Bersama Hari Raya Idulfitri 1446 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1446 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-04-18', title: 'Wafat Yesus Kristus', eventType: 'libur_nasional', description: 'Hari Libur Nasional Wafat Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-04-20', title: 'Kebangkitan Yesus Kristus (Paskah)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kebangkitan Yesus Kristus / Paskah (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-05-01', title: 'Hari Buruh Internasional', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Buruh Internasional (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-05-12', title: 'Hari Raya Waisak 2569 BE', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Waisak 2569 BE (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-05-13', title: 'Cuti Bersama Hari Raya Waisak 2569 BE', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Waisak 2569 BE (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-05-29', title: 'Kenaikan Yesus Kristus', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kenaikan Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-06-01', title: 'Hari Lahir Pancasila', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Lahir Pancasila (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-06-06', title: 'Hari Raya Iduladha 1446 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Iduladha 1446 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-06-09', title: 'Cuti Bersama Hari Raya Iduladha 1446 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Iduladha 1446 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-06-27', title: 'Tahun Baru Islam 1447 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional Tahun Baru Islam 1447 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-08-17', title: 'Proklamasi Kemerdekaan Republik Indonesia', eventType: 'libur_nasional', description: 'Hari Libur Nasional HUT ke-80 Kemerdekaan RI (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-08-18', title: 'Cuti Bersama HUT ke-80 Kemerdekaan RI', eventType: 'cuti_bersama', description: 'Cuti Bersama Peringatan Proklamasi Kemerdekaan RI (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-09-05', title: 'Maulid Nabi Muhammad SAW', eventType: 'libur_nasional', description: 'Hari Libur Nasional Maulid Nabi Muhammad SAW (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-12-25', title: 'Kelahiran Yesus Kristus (Natal)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kelahiran Yesus Kristus / Natal (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2025-12-26', title: 'Cuti Bersama Kelahiran Yesus Kristus (Natal)', eventType: 'cuti_bersama', description: 'Cuti Bersama Kelahiran Yesus Kristus / Natal (SKB 3 Menteri).'),
    // 2026
    NationalHolidayEntry(eventDate: '2026-01-01', title: 'Tahun Baru 2026 Masehi', eventType: 'libur_nasional', description: 'Hari Libur Nasional Tahun Baru 2026 Masehi (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-01-16', title: 'Isra Mikraj Nabi Muhammad SAW', eventType: 'libur_nasional', description: 'Hari Libur Nasional Isra Mikraj Nabi Muhammad SAW (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-02-16', title: 'Cuti Bersama Tahun Baru Imlek 2577 Kongzili', eventType: 'cuti_bersama', description: 'Cuti Bersama Tahun Baru Imlek 2577 Kongzili (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-02-17', title: 'Tahun Baru Imlek 2577 Kongzili', eventType: 'libur_nasional', description: 'Hari Libur Nasional Tahun Baru Imlek 2577 Kongzili (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-03-18', title: 'Cuti Bersama Hari Suci Nyepi (Tahun Baru Saka 1948)', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Suci Nyepi 1948 (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-03-19', title: 'Hari Suci Nyepi (Tahun Baru Saka 1948)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Suci Nyepi Tahun Baru Saka 1948 (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-03-20', title: 'Cuti Bersama Hari Raya Idulfitri 1447 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1447 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-03-21', title: 'Hari Raya Idulfitri 1447 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Idulfitri 1447 H Hari Pertama (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-03-22', title: 'Hari Raya Idulfitri 1447 Hijriah (Hari Kedua)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Idulfitri 1447 H Hari Kedua (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-03-23', title: 'Cuti Bersama Hari Raya Idulfitri 1447 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1447 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-03-24', title: 'Cuti Bersama Hari Raya Idulfitri 1447 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1447 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-04-03', title: 'Wafat Yesus Kristus', eventType: 'libur_nasional', description: 'Hari Libur Nasional Wafat Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-04-05', title: 'Kebangkitan Yesus Kristus (Paskah)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kebangkitan Yesus Kristus / Paskah (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-05-01', title: 'Hari Buruh Internasional', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Buruh Internasional (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-05-14', title: 'Kenaikan Yesus Kristus', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kenaikan Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-05-15', title: 'Cuti Bersama Kenaikan Yesus Kristus', eventType: 'cuti_bersama', description: 'Cuti Bersama Kenaikan Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-05-27', title: 'Hari Raya Iduladha 1447 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Iduladha 1447 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-05-28', title: 'Cuti Bersama Hari Raya Iduladha 1447 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Iduladha 1447 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-05-31', title: 'Hari Raya Waisak 2570 BE', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Waisak 2570 BE (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-06-01', title: 'Hari Lahir Pancasila', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Lahir Pancasila (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-06-16', title: 'Tahun Baru Islam 1448 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional 1 Muharam Tahun Baru Islam 1448 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-08-17', title: 'Proklamasi Kemerdekaan Republik Indonesia', eventType: 'libur_nasional', description: 'Hari Libur Nasional HUT ke-81 Kemerdekaan Republik Indonesia (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-08-25', title: 'Maulid Nabi Muhammad SAW', eventType: 'libur_nasional', description: 'Hari Libur Nasional Maulid Nabi Muhammad SAW (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-12-24', title: 'Cuti Bersama Kelahiran Yesus Kristus (Natal)', eventType: 'cuti_bersama', description: 'Cuti Bersama Kelahiran Yesus Kristus / Natal (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2026-12-25', title: 'Kelahiran Yesus Kristus (Natal)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kelahiran Yesus Kristus / Natal (SKB 3 Menteri).'),
    // 2027
    NationalHolidayEntry(eventDate: '2027-01-01', title: 'Tahun Baru 2027 Masehi', eventType: 'libur_nasional', description: 'Hari Libur Nasional Tahun Baru 2027 Masehi (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-01-05', title: 'Isra Mikraj Nabi Muhammad SAW 1448 H', eventType: 'libur_nasional', description: 'Hari Libur Nasional Isra Mikraj Nabi Muhammad SAW 1448 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-02-05', title: 'Cuti Bersama Tahun Baru Imlek 2578 Kongzili', eventType: 'cuti_bersama', description: 'Cuti Bersama Tahun Baru Imlek 2578 Kongzili (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-02-06', title: 'Tahun Baru Imlek 2578 Kongzili', eventType: 'libur_nasional', description: 'Hari Libur Nasional Tahun Baru Imlek 2578 Kongzili (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-08', title: 'Hari Suci Nyepi (Tahun Baru Saka 1949)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Suci Nyepi Tahun Baru Saka 1949 (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-09', title: 'Cuti Bersama Hari Raya Idulfitri 1448 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1448 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-10', title: 'Hari Raya Idulfitri 1448 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Idulfitri 1448 H Hari Pertama (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-11', title: 'Hari Raya Idulfitri 1448 Hijriah (Hari Kedua)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Idulfitri 1448 H Hari Kedua (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-12', title: 'Cuti Bersama Hari Raya Idulfitri 1448 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1448 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-15', title: 'Cuti Bersama Hari Raya Idulfitri 1448 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Idulfitri 1448 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-25', title: 'Cuti Bersama Wafat Yesus Kristus', eventType: 'cuti_bersama', description: 'Cuti Bersama Wafat Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-26', title: 'Wafat Yesus Kristus', eventType: 'libur_nasional', description: 'Hari Libur Nasional Wafat Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-03-28', title: 'Kebangkitan Yesus Kristus (Paskah)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kebangkitan Yesus Kristus / Paskah (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-05-01', title: 'Hari Buruh Internasional', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Buruh Internasional (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-05-06', title: 'Kenaikan Yesus Kristus', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kenaikan Yesus Kristus (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-05-17', title: 'Hari Raya Iduladha 1448 Hijriah', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Iduladha 1448 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-05-18', title: 'Cuti Bersama Hari Raya Iduladha 1448 H', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Iduladha 1448 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-05-19', title: 'Cuti Bersama Hari Raya Waisak 2571 BE', eventType: 'cuti_bersama', description: 'Cuti Bersama Hari Raya Waisak 2571 BE (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-05-20', title: 'Hari Raya Waisak 2571 BE', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Raya Waisak 2571 BE (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-06-01', title: 'Hari Lahir Pancasila', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Lahir Pancasila (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-06-06', title: '1 Muharam Tahun Baru Islam 1449 H', eventType: 'libur_nasional', description: 'Hari Libur Nasional 1 Muharam Tahun Baru Islam 1449 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-08-15', title: 'Maulid Nabi Muhammad SAW 1449 H', eventType: 'libur_nasional', description: 'Hari Libur Nasional Maulid Nabi Muhammad SAW 1449 H (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-08-17', title: 'Proklamasi Kemerdekaan Republik Indonesia', eventType: 'libur_nasional', description: 'Hari Libur Nasional HUT ke-82 Kemerdekaan Republik Indonesia (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-12-24', title: 'Cuti Bersama Kelahiran Yesus Kristus (Natal)', eventType: 'cuti_bersama', description: 'Cuti Bersama Kelahiran Yesus Kristus / Natal (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-12-25', title: 'Kelahiran Yesus Kristus (Natal)', eventType: 'libur_nasional', description: 'Hari Libur Nasional Kelahiran Yesus Kristus / Natal (SKB 3 Menteri).'),
    NationalHolidayEntry(eventDate: '2027-12-26', title: 'Hari Kedua Kelahiran Yesus Kristus', eventType: 'libur_nasional', description: 'Hari Libur Nasional Hari Kedua Kelahiran Yesus Kristus (SKB 3 Menteri).'),
  ];

  static ({String start, String end})? getAcademicYearFullSpan(AcademicYearModel? ay) {
    if (ay == null) return null;
    final match = RegExp(r'^(\d{4})[\/-](\d{4})$').firstMatch(ay.name.trim());
    String? start = match != null ? '${match.group(1)}-07-01' : ay.startDate;
    String? end = match != null ? '${match.group(2)}-06-30' : ay.endDate;

    if (ay.startDate != null && (start == null || ay.startDate!.compareTo(start) < 0)) {
      start = ay.startDate;
    }
    if (ay.endDate != null && (end == null || ay.endDate!.compareTo(end) > 0)) {
      end = ay.endDate;
    }
    if (start == null || end == null) return null;
    return (start: start, end: end);
  }

  static List<AcademicCalendarEvent> mergeWithDbEvents(
    List<AcademicCalendarEvent> dbEvents,
    AcademicYearModel? academicYear,
  ) {
    final result = List<AcademicCalendarEvent>.from(dbEvents);
    final span = getAcademicYearFullSpan(academicYear);

    for (final nat in entries) {
      if (span != null &&
          (nat.eventDate.compareTo(span.start) < 0 ||
              nat.eventDate.compareTo(span.end) > 0)) {
        continue;
      }

      final natTitleLower = nat.title.trim().toLowerCase();
      final alreadyExists = result.any((ev) {
        if (ev.eventDate != nat.eventDate) return false;
        if (ev.title.trim().toLowerCase() == natTitleLower) return true;
        return ev.eventType == 'libur_nasional' || ev.eventType == 'cuti_bersama';
      });

      if (!alreadyExists) {
        result.add(nat.toCalendarEvent(academicYear?.id));
      }
    }

    result.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    return result;
  }

  static AcademicCalendarEvent? findHolidayForDate(
    List<AcademicCalendarEvent> events,
    String dateIso, {
    String? phase,
  }) {
    if (dateIso.isEmpty) return null;
    for (final ev in events) {
      if (ev.eventDate == dateIso &&
          !ev.isSchoolDay &&
          (ev.appliesToPhase == null || phase == null || ev.appliesToPhase == phase)) {
        return ev;
      }
    }
    for (final nat in entries) {
      if (nat.eventDate == dateIso) {
        return nat.toCalendarEvent();
      }
    }
    return null;
  }
}
