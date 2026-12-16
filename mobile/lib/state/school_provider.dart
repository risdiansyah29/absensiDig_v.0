import 'package:flutter/foundation.dart';

import '../core/constants/national_holidays.dart';
import '../core/constants/school_config.dart';
import '../core/utils/error_translator.dart';
import '../core/utils/formatters.dart';
import '../data/models/academic_calendar_model.dart';
import '../data/models/academic_year_model.dart';
import '../data/models/attendance_model.dart';
import '../data/models/class_model.dart';
import '../data/models/profile_model.dart';
import '../data/models/student_model.dart';
import '../data/repositories/attendance_repository.dart';
import '../data/repositories/master_data_repository.dart';
import '../data/repositories/notification_repository.dart';

/// State master data, kalender, dan presensi harian sekolah.
/// Selaras dengan `src/context/SchoolContext.jsx`.
class SchoolProvider extends ChangeNotifier {
  SchoolProvider({
    MasterDataRepository? masterRepo,
    AttendanceRepository? attendanceRepo,
    NotificationRepository? notificationRepo,
  })  : _masterRepo = masterRepo ?? MasterDataRepository(),
        _attendanceRepo = attendanceRepo ?? AttendanceRepository(),
        _notificationRepo = notificationRepo ?? NotificationRepository();

  final MasterDataRepository _masterRepo;
  final AttendanceRepository _attendanceRepo;
  final NotificationRepository _notificationRepo;

  String? _loadedUserId;
  ProfileModel? _profile;

  List<AcademicYearModel> _academicYears = const [];
  String _selectedAcademicYearId = '';
  AcademicYearModel? _activeAcademicYear;
  List<ClassModel> _classes = const [];
  List<StudentModel> _students = const [];
  List<AcademicCalendarEvent> _rawCalendarEvents = const [];

  String _selectedDate = Formatters.getTodayJakartaIso();
  List<AttendanceModel> _dailyRows = const [];

  bool _masterLoading = false;
  bool _dailyLoading = false;
  String? _lastError;
  int _dataVersion = 0;

  List<AcademicYearModel> get academicYears => _academicYears;
  String get selectedAcademicYearId => _selectedAcademicYearId;
  AcademicYearModel? get activeAcademicYear => _activeAcademicYear;
  List<ClassModel> get classes => _classes;
  List<StudentModel> get students => _students;
  String get selectedDate => _selectedDate;
  List<AttendanceModel> get dailyRows => _dailyRows;
  bool get masterLoading => _masterLoading;
  bool get dailyLoading => _dailyLoading;
  String? get lastError => _lastError;
  int get dataVersion => _dataVersion;

  Map<String, AttendanceModel> get dailyRecordsByStudentId {
    final map = <String, AttendanceModel>{};
    for (final row in _dailyRows) {
      map[row.studentId] = row;
    }
    return map;
  }

  List<AcademicCalendarEvent> get calendarEvents =>
      NationalHolidays.mergeWithDbEvents(
        _rawCalendarEvents,
        _activeAcademicYear,
      );

  AcademicCalendarEvent? holidayForPhase(String? phase) =>
      NationalHolidays.findHolidayForDate(
        calendarEvents,
        _selectedDate,
        phase: phase,
      );

  AcademicCalendarEvent? get activeHoliday => holidayForPhase(null);

  void syncWithAuth(ProfileModel? profile) {
    final nextId = profile?.id;
    _profile = profile;

    if (nextId == null) {
      if (_loadedUserId != null) {
        _reset();
        notifyListeners();
      }
      return;
    }

    if (_loadedUserId != nextId) {
      _loadedUserId = nextId;
      _selectedAcademicYearId = '';
      _selectedDate = Formatters.getTodayJakartaIso();
      refreshMasterData();
      if (profile!.isTeacher) {
        refreshDailyAttendance();
      }
    }
  }

  Future<void> refreshMasterData() async {
    if (_profile == null) return;
    _masterLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _masterRepo.fetchAllAcademicYears(),
        _masterRepo.fetchActiveAcademicYear(),
      ]);
      final ayList = results[0] as List<AcademicYearModel>;
      final ayActive = results[1] as AcademicYearModel?;

      _academicYears = ayList;
      final resolvedAy = ayList
              .where((y) => y.id == _selectedAcademicYearId)
              .firstOrNull ??
          ayActive ??
          ayList.firstOrNull;
      _activeAcademicYear = resolvedAy;
      if (_selectedAcademicYearId.isEmpty && resolvedAy != null) {
        _selectedAcademicYearId = resolvedAy.id;
      }

      final dataResults = await Future.wait([
        _masterRepo.fetchClasses(),
        _masterRepo.fetchStudents(includeParents: _profile!.role != 'uks'),
        _masterRepo.fetchAcademicCalendar(resolvedAy?.id),
      ]);

      _classes = dataResults[0] as List<ClassModel>;
      _students = dataResults[1] as List<StudentModel>;
      _rawCalendarEvents = dataResults[2] as List<AcademicCalendarEvent>;
    } catch (err) {
      _lastError = ErrorTranslator.translate(err, 'Gagal memuat master data.');
    } finally {
      _masterLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshDailyAttendance() async {
    if (_profile == null || !_profile!.isTeacher) {
      _dailyRows = const [];
      notifyListeners();
      return;
    }

    _dailyLoading = true;
    notifyListeners();

    try {
      _dailyRows = await _attendanceRepo.fetchDailyAttendance(
        date: _selectedDate,
        academicYearId: _activeAcademicYear?.id,
      );
    } catch (err) {
      _lastError =
          ErrorTranslator.translate(err, 'Gagal memuat presensi harian.');
    } finally {
      _dailyLoading = false;
      notifyListeners();
    }
  }

  Future<void> setSelectedDate(String dateIso) async {
    if (dateIso == _selectedDate) return;
    _selectedDate = dateIso;
    notifyListeners();
    await refreshDailyAttendance();
  }

  Future<void> changeAcademicYear(String yearId) async {
    _selectedAcademicYearId = yearId;
    final nextAy = _academicYears.where((y) => y.id == yearId).firstOrNull;
    if (nextAy != null) {
      _activeAcademicYear = nextAy;
      final start = nextAy.startDate;
      final end = nextAy.endDate;
      if (start != null && end != null) {
        final today = Formatters.getTodayJakartaIso();
        if (today.compareTo(start) >= 0 && today.compareTo(end) <= 0) {
          _selectedDate = today;
        } else if (today.compareTo(end) > 0) {
          _selectedDate = end;
        } else {
          _selectedDate = start;
        }
      }
    }
    notifyListeners();
    await Future.wait([
      refreshMasterData(),
      if (_profile?.isTeacher == true) refreshDailyAttendance(),
    ]);
  }

  Future<({bool ok, AttendanceModel? data, String? error})> saveAttendance({
    required StudentModel student,
    required AttendanceStatus status,
    int lateMinutes = 0,
    String? checkInTime,
    String? checkOutTime,
    String? notes,
    String? healthNotes,
    String? correctionReason,
  }) async {
    try {
      final existing = dailyRecordsByStudentId[student.id];
      final academicYearId =
          _activeAcademicYear?.id ?? student.studentClass?.academicYearId ?? '';
      if (academicYearId.isEmpty) {
        throw Exception('Tahun ajaran aktif tidak ditemukan.');
      }

      final reason = (correctionReason != null && correctionReason.trim().isNotEmpty)
          ? correctionReason.trim()
          : (existing != null
              ? 'Koreksi status/catatan oleh ${_profile?.fullName ?? 'Wali Kelas'}'
              : null);

      final saved = await _attendanceRepo.saveSingleAttendance(
        attendanceId: existing?.id,
        studentId: student.id,
        classId: student.classId,
        academicYearId: academicYearId,
        attendanceDate: _selectedDate,
        status: status,
        checkInTime: checkInTime,
        checkOutTime: checkOutTime,
        lateMinutes: lateMinutes,
        inputMethod: existing?.inputMethod ?? 'manual',
        notes: notes,
        healthNotes: healthNotes,
        correctionReason: reason,
        updateOnly: existing != null,
      );

      final merged = AttendanceModel(
        id: saved.id,
        studentId: saved.studentId,
        classId: saved.classId,
        academicYearId: saved.academicYearId,
        attendanceDate: saved.attendanceDate,
        status: saved.status,
        checkInTime: saved.checkInTime,
        checkOutTime: saved.checkOutTime,
        lateMinutes: saved.lateMinutes,
        inputMethod: saved.inputMethod,
        notes: saved.notes,
        healthNotes: saved.healthNotes,
        uksFollowupStatus: saved.uksFollowupStatus,
        uksFollowupNotes: saved.uksFollowupNotes,
        recordedBy: saved.recordedBy,
        updatedBy: saved.updatedBy,
        correctionReason: saved.correctionReason,
        createdAt: saved.createdAt,
        updatedAt: saved.updatedAt,
        studentName: existing?.studentName ?? student.fullName,
        studentNis: existing?.studentNis ?? student.nis,
        className: existing?.className ?? student.studentClass?.name,
      );

      final updatedList = List<AttendanceModel>.from(_dailyRows);
      final idx = updatedList.indexWhere((r) => r.studentId == student.id);
      if (idx == -1) {
        updatedList.insert(0, merged);
      } else {
        updatedList[idx] = merged;
      }
      _dailyRows = updatedList;
      _dataVersion += 1;
      notifyListeners();

      return (ok: true, data: merged, error: null);
    } catch (err) {
      return (
        ok: false,
        data: null,
        error: ErrorTranslator.translate(err, 'Gagal menyimpan status kehadiran.'),
      );
    }
  }

  Future<({bool ok, int count, String? error})> markClassPresent(
    List<StudentModel> targetStudents,
  ) async {
    if (targetStudents.isEmpty) {
      return (ok: false, count: 0, error: 'Tidak ada siswa yang bisa ditandai Hadir.');
    }

    try {
      final records = targetStudents.map((s) {
        final existing = dailyRecordsByStudentId[s.id];
        final cls = _classes.where((c) => c.id == s.classId).firstOrNull ??
            s.studentClass;
        final startHHmm = cls?.startHHmm ?? '07:00';
        final endHHmm = cls?.endHHmm ?? '14:00';
        final academicYearId =
            _activeAcademicYear?.id ?? cls?.academicYearId ?? '';

        return BulkAttendanceRecordInput(
          studentId: s.id,
          classId: s.classId,
          academicYearId: academicYearId,
          attendanceDate: _selectedDate,
          status: AttendanceStatus.hadir,
          checkInTime: existing?.checkInTime ??
              Formatters.combineDateAndWibTime(_selectedDate, startHHmm),
          checkOutTime: existing?.checkOutTime ??
              Formatters.combineDateAndWibTime(_selectedDate, endHHmm),
          lateMinutes: 0,
          notes: (existing != null && existing.status == AttendanceStatus.hadir)
              ? existing.notes
              : null,
          healthNotes: null,
          correctionReason:
              existing != null ? 'Penandaan Hadir Massal Kelas' : null,
        );
      }).toList();

      await _attendanceRepo.bulkUpsertAttendance(records);
      await refreshDailyAttendance();
      _dataVersion += 1;
      notifyListeners();
      return (ok: true, count: targetStudents.length, error: null);
    } catch (err) {
      return (
        ok: false,
        count: 0,
        error: ErrorTranslator.translate(err, 'Gagal menyimpan absensi massal.'),
      );
    }
  }

  Future<SendNotificationResult> sendParentNotification({
    required String studentId,
    String? parentId,
    String? attendanceId,
    required String notificationType,
    String channel = 'whatsapp',
    String? recipientPhone,
    required String title,
    required String messageBody,
    Map<String, dynamic> metadata = const {},
  }) async {
    final res = await _notificationRepo.sendParentNotification(
      studentId: studentId,
      parentId: parentId,
      attendanceId: attendanceId,
      notificationType: notificationType,
      channel: channel,
      recipientPhone: recipientPhone,
      title: title,
      messageBody: messageBody,
      metadata: metadata,
    );
    _dataVersion += 1;
    notifyListeners();
    return res;
  }

  void _reset() {
    _loadedUserId = null;
    _profile = null;
    _academicYears = const [];
    _selectedAcademicYearId = '';
    _activeAcademicYear = null;
    _classes = const [];
    _students = const [];
    _rawCalendarEvents = const [];
    _dailyRows = const [];
    _lastError = null;
  }
}
