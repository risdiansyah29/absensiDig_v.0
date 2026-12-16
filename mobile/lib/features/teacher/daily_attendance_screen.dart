import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/school_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_translator.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../../data/models/attendance_model.dart';
import '../../data/models/class_model.dart';
import '../../data/models/student_model.dart';
import '../../state/school_provider.dart';

/// Halaman Input Kehadiran Harian Manual untuk Guru / Wali Kelas (`tim_kelas`).
/// Menggunakan palet tonal lembut (UI/UX Pro Max) serta mendukung Light & Dark Mode.
class DailyAttendanceScreen extends StatefulWidget {
  const DailyAttendanceScreen({super.key});

  @override
  State<DailyAttendanceScreen> createState() => _DailyAttendanceScreenState();
}

class _DailyAttendanceScreenState extends State<DailyAttendanceScreen> {
  String _selectedClassId = 'semua';
  String _searchQuery = '';
  bool _filtersExpanded = false;
  bool _statsExpanded = false;
  String? _savingStudentId;
  String? _sendingNotifId;
  bool _bulkSaving = false;
  late String _nowWibHHmm;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _nowWibHHmm = Formatters.currentWibHHmm();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      final next = Formatters.currentWibHHmm();
      if (next != _nowWibHHmm) {
        setState(() => _nowWibHHmm = next);
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final c = AppSemanticColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? c.sakit : c.brandTeal,
      ),
    );
  }

  ClassModel? _resolveClass(SchoolProvider school, StudentModel student) {
    return school.classes.where((cls) => cls.id == student.classId).firstOrNull ??
        student.studentClass;
  }

  bool _isOutsidePresentWindow({
    required bool isToday,
    required String nowHHmm,
    required String startHHmm,
  }) {
    if (!isToday) return false;
    final nowMin = Formatters.hhmmToMinutes(nowHHmm);
    final startMin = Formatters.hhmmToMinutes(startHHmm);
    final openMin = (startMin - 60).clamp(0, 1439);
    return nowMin < openMin || nowMin > startMin;
  }

  String _presentOpenHHmm(String startHHmm) =>
      Formatters.addMinutesToHHmm(startHHmm, -60);

  ({bool isWeekend, bool isFutureDate, bool isDateBlocked, String? reason})
      _getDateLockInfo(String dateIso) {
    final todayIso = Formatters.getTodayJakartaIso();
    final isFuture = dateIso.compareTo(todayIso) > 0;
    final parsed = Formatters.parseIsoDate(dateIso);
    final isWeekend = parsed != null &&
        (parsed.weekday == DateTime.saturday ||
            parsed.weekday == DateTime.sunday);
    if (isFuture) {
      return (
        isWeekend: isWeekend,
        isFutureDate: true,
        isDateBlocked: true,
        reason:
            'Tanggal masa mendatang: Absensi belum dapat diisi sebelum waktunya tiba.',
      );
    }
    if (isWeekend) {
      return (
        isWeekend: true,
        isFutureDate: false,
        isDateBlocked: true,
        reason:
            'Akhir pekan (Sabtu/Minggu): Bukan hari sekolah efektif, pencatatan absensi dinonaktifkan.',
      );
    }
    return (
      isWeekend: false,
      isFutureDate: false,
      isDateBlocked: false,
      reason: null,
    );
  }

  Future<void> _pickDate(SchoolProvider school) async {
    final today = Formatters.nowJakarta();
    final maxDate = DateTime(today.year, today.month, today.day);
    final initial =
        Formatters.parseIsoDate(school.selectedDate) ?? maxDate;
    final clampedInitial = initial.isAfter(maxDate) ? maxDate : initial;
    final picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: DateTime(2024, 1, 1),
      lastDate: maxDate,
    );
    if (picked != null) {
      await school.setSelectedDate(Formatters.formatIsoDate(picked));
    }
  }

  Future<void> _handleSelectStatus(
    SchoolProvider school,
    StudentModel student,
    AttendanceStatus nextStatus,
  ) async {
    final dateLock = _getDateLockInfo(school.selectedDate);
    if (dateLock.isDateBlocked) {
      _showSnack(dateLock.reason!, isError: true);
      return;
    }

    final cls = _resolveClass(school, student);
    final studentHoliday = school.holidayForPhase(cls?.phase);
    if (nextStatus == AttendanceStatus.alpa && studentHoliday != null) {
      _showSnack(
        'Tidak dapat menandai Alpa pada hari libur kalender akademik (${studentHoliday.title}).',
        isError: true,
      );
      return;
    }

    final startHHmm = cls?.startHHmm ?? '07:00';
    final endHHmm = cls?.endHHmm ?? '14:00';
    final isToday = school.selectedDate == Formatters.getTodayJakartaIso();
    final blockedByWindow = _isOutsidePresentWindow(
      isToday: isToday,
      nowHHmm: _nowWibHHmm,
      startHHmm: startHHmm,
    );

    if (nextStatus == AttendanceStatus.hadir && blockedByWindow) {
      final openHHmm = _presentOpenHHmm(startHHmm);
      final isBeforeOpen = Formatters.hhmmToMinutes(_nowWibHHmm) <
          Formatters.hhmmToMinutes(openHHmm);
      _showSnack(
        isBeforeOpen
            ? 'Absen Hadir hari ini baru dibuka pukul $openHHmm–$startHHmm WIB.'
            : 'Tombol Hadir dinonaktifkan karena melewati jam masuk ($startHHmm WIB).',
        isError: true,
      );
      return;
    }

    final existing = school.dailyRecordsByStudentId[student.id];
    final nowHHmm = _nowWibHHmm;

    String nextCheckInHHmm = '';
    String nextCheckOutHHmm = '';
    int nextLate = 0;

    final existingInHHmm = Formatters.extractWibTimeInput(existing?.checkInTime);
    final existingOutHHmm =
        Formatters.extractWibTimeInput(existing?.checkOutTime);

    if (nextStatus == AttendanceStatus.hadir) {
      nextCheckInHHmm =
          existingInHHmm.isNotEmpty ? existingInHHmm : startHHmm;
      nextCheckOutHHmm =
          existingOutHHmm.isNotEmpty ? existingOutHHmm : endHHmm;
    } else if (nextStatus == AttendanceStatus.terlambat) {
      if (existing?.status != AttendanceStatus.terlambat &&
          (existingInHHmm.isEmpty ||
              Formatters.hhmmToMinutes(existingInHHmm) <=
                  Formatters.hhmmToMinutes(startHHmm))) {
        nextCheckInHHmm = Formatters.hhmmToMinutes(nowHHmm) >
                Formatters.hhmmToMinutes(startHHmm)
            ? nowHHmm
            : Formatters.addMinutesToHHmm(startHHmm, 5);
      } else {
        nextCheckInHHmm = existingInHHmm;
      }
      nextLate = Formatters.calcLateMinutes(startHHmm, nextCheckInHHmm);
      nextCheckOutHHmm =
          existingOutHHmm.isNotEmpty ? existingOutHHmm : endHHmm;
    } else if (nextStatus == AttendanceStatus.pulangAwal) {
      nextCheckInHHmm =
          existingInHHmm.isNotEmpty ? existingInHHmm : startHHmm;
      nextCheckOutHHmm = existingOutHHmm.isNotEmpty
          ? existingOutHHmm
          : (Formatters.hhmmToMinutes(nowHHmm) >
                  Formatters.hhmmToMinutes(startHHmm)
              ? nowHHmm
              : endHHmm);
    }

    final isStatusChanged =
        existing != null && existing.status != nextStatus;

    setState(() => _savingStudentId = student.id);
    final res = await school.saveAttendance(
      student: student,
      status: nextStatus,
      lateMinutes: nextLate,
      checkInTime: nextCheckInHHmm.isNotEmpty
          ? Formatters.combineDateAndWibTime(
              school.selectedDate,
              nextCheckInHHmm,
            )
          : null,
      checkOutTime: nextCheckOutHHmm.isNotEmpty
          ? Formatters.combineDateAndWibTime(
              school.selectedDate,
              nextCheckOutHHmm,
            )
          : null,
      notes: isStatusChanged ? '' : existing?.notes,
      healthNotes: isStatusChanged
          ? ''
          : (nextStatus == AttendanceStatus.sakit
              ? existing?.healthNotes
              : ''),
      correctionReason: isStatusChanged
          ? 'Perubahan status ${existing.status.label} ke ${nextStatus.label}'
          : null,
    );
    if (!mounted) return;
    setState(() => _savingStudentId = null);

    if (!res.ok) {
      _showSnack(res.error ?? 'Gagal menyimpan status.', isError: true);
    }
  }

  Future<void> _handleMarkAllPresent(
    SchoolProvider school,
    List<StudentModel> eligibleStudents, {
    required String scopeLabel,
  }) async {
    if (_getDateLockInfo(school.selectedDate).isDateBlocked) return;
    if (eligibleStudents.isEmpty || _bulkSaving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai Semua Hadir?'),
        content: Text(
          'Tandai ${eligibleStudents.length} siswa di $scopeLabel pada '
          '${Formatters.formatShortDateIndo(school.selectedDate)} sebagai Hadir?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tandai Hadir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _bulkSaving = true);
    final res = await school.markClassPresent(eligibleStudents);
    if (!mounted) return;
    setState(() => _bulkSaving = false);

    if (res.ok) {
      _showSnack('${res.count} siswa berhasil ditandai Hadir.');
    } else {
      _showSnack(res.error ?? 'Gagal menandai hadir massal.', isError: true);
    }
  }

  Future<void> _handleSendWa(
    SchoolProvider school,
    StudentModel student,
    AttendanceModel record,
  ) async {
    final parentContact = WhatsAppHelper.resolveStudentParentContact(student);
    final detailNote = record.status == AttendanceStatus.sakit
        ? (record.healthNotes?.isNotEmpty == true
            ? record.healthNotes
            : record.notes)
        : (record.notes?.isNotEmpty == true
            ? record.notes
            : record.healthNotes);

    final message =
        'Yth. ${parentContact.parentName}, Orang Tua/Wali ${student.fullName} '
        '(${student.studentClass?.name ?? 'SD Binekas'}), pada '
        '${Formatters.formatDateIndo(school.selectedDate)} ananda tercatat '
        'dengan status ${record.status.label}.'
        '${detailNote != null && detailNote.isNotEmpty ? ' Catatan: $detailNote' : ''}';

    setState(() => _sendingNotifId = student.id);
    try {
      final res = await school.sendParentNotification(
        studentId: student.id,
        parentId: parentContact.parentId,
        attendanceId: record.id,
        notificationType: SchoolConfig.notificationTypeForStatus(record.status),
        channel: 'whatsapp',
        recipientPhone: parentContact.phone,
        title: 'Pemberitahuan Kehadiran — ${student.fullName}',
        messageBody: message,
        metadata: {
          'attendance_date': school.selectedDate,
          'status': record.status.value,
        },
      );
      if (!mounted) return;
      _showSnack('Notifikasi dicatat (${res.mode}).');
      if (res.whatsappUrl != null) {
        final uri = Uri.tryParse(res.whatsappUrl!);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (err) {
      _showSnack(ErrorTranslator.translate(err), isError: true);
    } finally {
      if (mounted) setState(() => _sendingNotifId = null);
    }
  }

  Future<void> _openDetailSheet(
    SchoolProvider school,
    StudentModel student,
    AttendanceModel? existing,
  ) async {
    final cls = _resolveClass(school, student);
    final startHHmm = cls?.startHHmm ?? '07:00';
    final endHHmm = cls?.endHHmm ?? '14:00';
    final dateLock = _getDateLockInfo(school.selectedDate);
    final isToday = school.selectedDate == Formatters.getTodayJakartaIso();
    final isPastCheckInCutoff = isToday &&
        Formatters.hhmmToMinutes(_nowWibHHmm) >
            Formatters.hhmmToMinutes(startHHmm);
    final blockedPresentWindow = _isOutsidePresentWindow(
      isToday: isToday,
      nowHHmm: _nowWibHHmm,
      startHHmm: startHHmm,
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AttendanceDetailSheet(
        school: school,
        student: student,
        className: cls?.name ?? '-',
        startHHmm: startHHmm,
        endHHmm: endHHmm,
        existing: existing,
        isToday: isToday,
        isDateBlocked: dateLock.isDateBlocked,
        hasActiveHoliday: school.holidayForPhase(cls?.phase) != null,
        blockedPresentWindow: blockedPresentWindow,
        isPastCheckInCutoff: isPastCheckInCutoff,
      ),
    );

    if (saved == true && mounted) {
      _showSnack('Detail kehadiran ${student.fullName} berhasil disimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final school = context.watch<SchoolProvider>();
    final classes = school.classes;

    final classOrder = <String, int>{
      for (var i = 0; i < classes.length; i++) classes[i].id: i,
    };
    final classCounts = <String, int>{};
    for (final s in school.students) {
      classCounts[s.classId] = (classCounts[s.classId] ?? 0) + 1;
    }

    final effectiveClassId = classes.length == 1
        ? classes.first.id
        : (classes.any((cls) => cls.id == _selectedClassId)
            ? _selectedClassId
            : 'semua');

    final activeClass = effectiveClassId == 'semua'
        ? (classes.length == 1 ? classes.first : null)
        : classes.where((cls) => cls.id == effectiveClassId).firstOrNull;

    final scopedStudents = school.students.where((s) {
      if (effectiveClassId != 'semua' && s.classId != effectiveClassId) {
        return false;
      }
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return s.fullName.toLowerCase().contains(q) ||
          s.nis.toLowerCase().contains(q) ||
          (s.nisn?.contains(q) ?? false);
    }).toList()
      ..sort((a, b) {
        final ca = classOrder[a.classId] ?? 9999;
        final cb = classOrder[b.classId] ?? 9999;
        if (ca != cb) return ca.compareTo(cb);
        return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
      });

    final recordMap = school.dailyRecordsByStudentId;
    final recordedCount =
        scopedStudents.where((s) => recordMap[s.id] != null).length;
    final totalCount = scopedStudents.length;
    final pct = totalCount > 0 ? ((recordedCount / totalCount) * 100).round() : 0;

    int countStatus(AttendanceStatus st) =>
        scopedStudents.where((s) => recordMap[s.id]?.status == st).length;

    final dateLock = _getDateLockInfo(school.selectedDate);
    final isToday = school.selectedDate == Formatters.getTodayJakartaIso();
    final nowHHmm = _nowWibHHmm;

    final visibleHolidays = <String, dynamic>{};
    if (activeClass != null) {
      final h = school.holidayForPhase(activeClass.phase);
      if (h != null) {
        visibleHolidays['${h.title}|${h.appliesToPhase ?? ''}'] = h;
      }
    } else {
      for (final cls in classes) {
        final h = school.holidayForPhase(cls.phase);
        if (h != null) {
          visibleHolidays['${h.title}|${h.appliesToPhase ?? ''}'] = h;
        }
      }
    }
    final holidayList = visibleHolidays.values.toList();

    final eligiblePresent = dateLock.isDateBlocked
        ? <StudentModel>[]
        : scopedStudents.where((s) {
            final cls = _resolveClass(school, s);
            if (school.holidayForPhase(cls?.phase) != null) return false;
            final start = cls?.startHHmm ?? '07:00';
            return !_isOutsidePresentWindow(
              isToday: isToday,
              nowHHmm: nowHHmm,
              startHHmm: start,
            );
          }).toList();

    final hasActiveSearch = _searchQuery.trim().isNotEmpty;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          school.refreshMasterData(),
          school.refreshDailyAttendance(),
        ]);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(school),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: c.brandTeal.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.calendar_today,
                                    size: 16,
                                    color: c.brandTealText,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        activeClass?.name ??
                                            'Semua Kelas (${classes.length})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: c.ink,
                                        ),
                                      ),
                                      Text(
                                        '${Formatters.formatShortDateIndo(school.selectedDate)}'
                                        '${activeClass != null ? ' • ${activeClass.startHHmm}–${activeClass.endHHmm}' : ''}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: c.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cari Siswa',
                        onPressed: () => setState(
                          () => _filtersExpanded = !_filtersExpanded,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor:
                              (_filtersExpanded || hasActiveSearch)
                                  ? c.brandTeal.withValues(alpha: 0.14)
                                  : c.softSurface,
                        ),
                        icon: Icon(
                          _filtersExpanded ? Icons.close : Icons.search,
                          size: 20,
                          color: (_filtersExpanded || hasActiveSearch)
                              ? c.brandTealText
                              : c.mutedInk,
                        ),
                      ),
                      const SizedBox(width: 4),
                      FilledButton.icon(
                        onPressed: (_bulkSaving || eligiblePresent.isEmpty)
                            ? null
                            : () => _handleMarkAllPresent(
                                  school,
                                  eligiblePresent,
                                  scopeLabel: activeClass != null
                                      ? 'kelas ${activeClass.name}'
                                      : 'semua ${classes.length} kelas',
                                ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: _bulkSaving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.done_all, size: 16),
                        label: const Text(
                          'Semua Hadir',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (classes.length > 1) ...[
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _ClassQuickChip(
                            label: 'Semua (${school.students.length})',
                            selected: effectiveClassId == 'semua',
                            onTap: () =>
                                setState(() => _selectedClassId = 'semua'),
                          ),
                          for (final cls in classes) ...[
                            const SizedBox(width: 6),
                            _ClassQuickChip(
                              label:
                                  '${cls.name} (${classCounts[cls.id] ?? 0})',
                              selected: effectiveClassId == cls.id,
                              onTap: () =>
                                  setState(() => _selectedClassId = cls.id),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () =>
                        setState(() => _statsExpanded = !_statsExpanded),
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              'Progres: $recordedCount/$totalCount ($pct%)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: c.brandTealText,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _statsExpanded
                                  ? 'Tutup rincian'
                                  : 'Rincian status',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: c.mutedInk,
                              ),
                            ),
                            Icon(
                              _statsExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 16,
                              color: c.mutedInk,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value:
                                totalCount > 0 ? recordedCount / totalCount : 0,
                            minHeight: 6,
                            backgroundColor: c.border,
                            color: pct == 100 ? c.hadir : c.brandTeal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_statsExpanded) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: AttendanceStatus.values.map((st) {
                        final accent = st.accentColor(c);
                        final textClr = st.textColor(c);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${st.shortLabel}: ${countStatus(st)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: textClr,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  if (_filtersExpanded) ...[
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: const InputDecoration(
                        hintText: 'Cari nama siswa atau NIS...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (dateLock.isDateBlocked) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.terlambat.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: c.terlambat.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.event_busy,
                    color: c.terlambatText,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dateLock.reason!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.terlambatText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isToday &&
              holidayList.isEmpty &&
              scopedStudents.isNotEmpty &&
              eligiblePresent.isEmpty) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final sampleStart = activeClass?.startHHmm ??
                    _resolveClass(school, scopedStudents.first)?.startHHmm ??
                    '07:00';
                final openHHmm = _presentOpenHHmm(sampleStart);
                final isBeforeOpen = Formatters.hhmmToMinutes(nowHHmm) <
                    Formatters.hhmmToMinutes(openHHmm);
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.izin.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: c.izin.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        color: c.izinText,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isBeforeOpen
                              ? 'Absen Hadir hari ini baru dibuka pukul $openHHmm–$sampleStart WIB (saat ini $nowHHmm WIB).'
                              : 'Batas jam Hadir hari ini ($sampleStart WIB) sudah lewat; silakan gunakan status Telat / Sakit / Izin / Alpa.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.izinText,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          if (holidayList.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.terlambat.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: c.terlambat.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: c.terlambatText,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      holidayList
                          .map(
                            (h) => h.appliesToPhase != null
                                ? 'Libur ${SchoolConfig.phaseShortLabels[h.appliesToPhase] ?? h.appliesToPhase}: ${h.title}'
                                : 'Hari Libur Kalender Akademik: ${h.title}',
                          )
                          .followedBy(const ['Status Alpa dinonaktifkan.'])
                          .join(' • '),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.terlambatText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),
          if (school.masterLoading || school.dailyLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (classes.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.class_outlined,
                      size: 32,
                      color: c.mutedInk,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Belum ada kelas yang ditugaskan ke akun ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Hubungi Admin IT untuk menautkan akses kelas Anda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: c.mutedInk),
                    ),
                  ],
                ),
              ),
            )
          else if (scopedStudents.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Tidak ada siswa yang sesuai filter.',
                    style: TextStyle(color: c.mutedInk),
                  ),
                ),
              ),
            )
          else
            ...() {
              final isGroupedMultiClass =
                  effectiveClassId == 'semua' && classes.length > 1;
              final widgets = <Widget>[];
              String? currentGroupClassId;
              var rowNumber = 0;

              for (final student in scopedStudents) {
                final cls = _resolveClass(school, student);
                if (isGroupedMultiClass &&
                    student.classId != currentGroupClassId) {
                  currentGroupClassId = student.classId;
                  rowNumber = 0;
                  final groupStudents = scopedStudents
                      .where((s) => s.classId == currentGroupClassId)
                      .toList();
                  final groupRecorded = groupStudents
                      .where((s) => recordMap[s.id] != null)
                      .length;
                  widgets.add(
                    Padding(
                      padding: EdgeInsets.only(
                        top: widgets.isEmpty ? 2 : 10,
                        bottom: 6,
                      ),
                      child: InkWell(
                        onTap: () => setState(
                          () => _selectedClassId = currentGroupClassId!,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: c.softSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: c.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.class_outlined,
                                size: 14,
                                color: c.brandTealText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cls?.name ?? 'Kelas',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: c.ink,
                                ),
                              ),
                              if (cls != null) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '${cls.startHHmm}–${cls.endHHmm}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: c.mutedInk,
                                  ),
                                ),
                              ],
                              const Spacer(),
                              Text(
                                '$groupRecorded/${groupStudents.length}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: c.brandTealText,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right,
                                size: 15,
                                color: c.mutedInk,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }

                rowNumber += 1;
                final index = rowNumber - 1;
                final rec = recordMap[student.id];
                final isSaving = _savingStudentId == student.id;
                final isSending = _sendingNotifId == student.id;
                final startHHmm = cls?.startHHmm ?? '07:00';
                final studentHoliday = school.holidayForPhase(cls?.phase);
                final isOutsidePresentWindow = _isOutsidePresentWindow(
                  isToday: isToday,
                  nowHHmm: nowHHmm,
                  startHHmm: startHHmm,
                );
                final parentContact =
                    WhatsAppHelper.resolveStudentParentContact(student);

                final inHHmm = Formatters.extractWibTimeInput(rec?.checkInTime);
                final outHHmm = Formatters.extractWibTimeInput(rec?.checkOutTime);

                String? timeSummary;
                if (inHHmm.isNotEmpty && outHHmm.isNotEmpty) {
                  timeSummary = '$inHHmm–$outHHmm WIB';
                } else if (inHHmm.isNotEmpty) {
                  timeSummary = 'Masuk $inHHmm WIB';
                } else if (outHHmm.isNotEmpty) {
                  timeSummary = 'Pulang $outHHmm WIB';
                }

                final metaParts = <String>[
                  'NIS ${student.nis}',
                  ?timeSummary,
                  if (rec?.status == AttendanceStatus.terlambat &&
                      (rec?.lateMinutes ?? 0) > 0)
                    'Telat ${rec!.lateMinutes} mnt',
                ];

                final gender = student.gender?.trim().toUpperCase();
                final hasGender = gender == 'L' || gender == 'P';

                String? footerText;
                Color footerColor = c.mutedInk;
                FontWeight footerWeight = FontWeight.w500;
                if (rec?.correctionReason != null &&
                    rec!.correctionReason!.isNotEmpty) {
                  footerText = 'Koreksi: ${rec.correctionReason}';
                } else if (rec?.healthNotes != null &&
                    rec!.healthNotes!.isNotEmpty) {
                  footerText = 'UKS: ${rec.healthNotes}';
                  footerColor = c.sakitText;
                } else if (rec?.notes != null && rec!.notes!.isNotEmpty) {
                  footerText = 'Catatan: ${rec.notes}';
                } else if (parentContact.hasPhone) {
                  footerText =
                      'WA: ${parentContact.parentName} (${parentContact.phone})';
                  footerColor = c.brandTealText;
                  footerWeight = FontWeight.w600;
                } else if (rec?.status == AttendanceStatus.alpa ||
                    rec?.status == AttendanceStatus.terlambat) {
                  footerText = 'No. WA belum terdaftar';
                  footerColor = c.terlambatText;
                  footerWeight = FontWeight.w600;
                }

                final canSendWa =
                    rec != null && rec.status != AttendanceStatus.hadir;
                final showFooterRow = footerText != null || canSendWa;

                widgets.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          '${index + 1}. ${student.fullName}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: c.ink,
                                          ),
                                        ),
                                      ),
                                      if (hasGender) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5.5,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (gender == 'L'
                                                    ? c.izin
                                                    : c.sakit)
                                                .withValues(alpha: 0.13),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            gender!,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: gender == 'L'
                                                  ? c.izinText
                                                  : c.sakitText,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (isSaving)
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: rec != null
                                          ? rec.status
                                              .accentColor(c)
                                              .withValues(alpha: 0.14)
                                          : c.softSurface,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      rec?.status.label ?? 'Belum',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: rec != null
                                            ? rec.status.textColor(c)
                                            : c.mutedInk,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    metaParts.join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: c.mutedInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Material(
                                  color: c.softSurface,
                                  borderRadius: BorderRadius.circular(7),
                                  child: InkWell(
                                    onTap: () =>
                                        _openDetailSheet(school, student, rec),
                                    borderRadius: BorderRadius.circular(7),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(color: c.border),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.edit_note_rounded,
                                            size: 14,
                                            color: c.brandTealText,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            'Detail',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: c.brandTealText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                for (var i = 0;
                                    i < AttendanceStatus.values.length;
                                    i++) ...[
                                  if (i > 0) const SizedBox(width: 4),
                                  Expanded(
                                    child: _CompactStatusButton(
                                      status: AttendanceStatus.values[i],
                                      selected: rec?.status ==
                                          AttendanceStatus.values[i],
                                      disabled: dateLock.isDateBlocked ||
                                          isSaving ||
                                          (AttendanceStatus.values[i] ==
                                                  AttendanceStatus.alpa &&
                                              studentHoliday != null) ||
                                          (AttendanceStatus.values[i] ==
                                                  AttendanceStatus.hadir &&
                                              isOutsidePresentWindow),
                                      onTap: () => _handleSelectStatus(
                                        school,
                                        student,
                                        AttendanceStatus.values[i],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (showFooterRow) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: footerText != null
                                        ? Text(
                                            footerText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: footerColor,
                                              fontWeight: footerWeight,
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                  if (canSendWa) ...[
                                    const SizedBox(width: 8),
                                    Material(
                                      color:
                                          c.terlambat.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(7),
                                      child: InkWell(
                                        onTap: isSending
                                            ? null
                                            : () => _handleSendWa(
                                                  school,
                                                  student,
                                                  rec,
                                                ),
                                        borderRadius: BorderRadius.circular(7),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (isSending)
                                                const SizedBox(
                                                  width: 11,
                                                  height: 11,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                  ),
                                                )
                                              else
                                                Icon(
                                                  Icons.send_rounded,
                                                  size: 12,
                                                  color: c.terlambatText,
                                                ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Kirim WA',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: c.terlambatText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              return widgets;
            }(),
        ],
      ),
    );
  }
}

/// Bottom sheet detail & koreksi kehadiran siswa.
/// Controller dikelola di [State.dispose] agar baru dibersihkan setelah
/// animasi tutup bottom sheet selesai sepenuhnya.
class _AttendanceDetailSheet extends StatefulWidget {
  final SchoolProvider school;
  final StudentModel student;
  final String className;
  final String startHHmm;
  final String endHHmm;
  final AttendanceModel? existing;
  final bool isToday;
  final bool isDateBlocked;
  final bool hasActiveHoliday;
  final bool blockedPresentWindow;
  final bool isPastCheckInCutoff;

  const _AttendanceDetailSheet({
    required this.school,
    required this.student,
    required this.className,
    required this.startHHmm,
    required this.endHHmm,
    required this.existing,
    required this.isToday,
    required this.isDateBlocked,
    required this.hasActiveHoliday,
    required this.blockedPresentWindow,
    required this.isPastCheckInCutoff,
  });

  @override
  State<_AttendanceDetailSheet> createState() => _AttendanceDetailSheetState();
}

class _AttendanceDetailSheetState extends State<_AttendanceDetailSheet> {
  late final TextEditingController _checkInCtrl;
  late final TextEditingController _checkOutCtrl;
  late final TextEditingController _lateCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _healthCtrl;
  late final TextEditingController _reasonCtrl;

  late AttendanceStatus _selectedStatus;
  late final String _initialIn;
  late final String _initialOut;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final nowHHmm = Formatters.currentWibHHmm();
    _initialIn = Formatters.extractWibTimeInput(existing?.checkInTime);
    _initialOut = Formatters.extractWibTimeInput(existing?.checkOutTime);

    _selectedStatus = existing?.status ??
        (widget.blockedPresentWindow
            ? (widget.isPastCheckInCutoff
                ? AttendanceStatus.terlambat
                : AttendanceStatus.izin)
            : AttendanceStatus.hadir);

    final hasPresentLikeInitial = _selectedStatus == AttendanceStatus.hadir ||
        _selectedStatus == AttendanceStatus.terlambat ||
        _selectedStatus == AttendanceStatus.pulangAwal;

    _checkInCtrl = TextEditingController(
      text: _initialIn.isNotEmpty
          ? _initialIn
          : (!hasPresentLikeInitial
              ? ''
              : _selectedStatus == AttendanceStatus.terlambat
                  ? (Formatters.hhmmToMinutes(nowHHmm) >
                          Formatters.hhmmToMinutes(widget.startHHmm)
                      ? nowHHmm
                      : Formatters.addMinutesToHHmm(widget.startHHmm, 5))
                  : widget.startHHmm),
    );
    _checkOutCtrl = TextEditingController(
      text: _initialOut.isNotEmpty
          ? _initialOut
          : (hasPresentLikeInitial ? widget.endHHmm : ''),
    );
    _lateCtrl = TextEditingController(
      text: existing != null
          ? '${existing.lateMinutes}'
          : (_selectedStatus == AttendanceStatus.terlambat
              ? '${Formatters.calcLateMinutes(widget.startHHmm, _checkInCtrl.text)}'
              : '0'),
    );
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');
    _healthCtrl = TextEditingController(text: existing?.healthNotes ?? '');
    _reasonCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _checkInCtrl.dispose();
    _checkOutCtrl.dispose();
    _lateCtrl.dispose();
    _notesCtrl.dispose();
    _healthCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _applyAutoTimesForStatus(AttendanceStatus st) {
    final nowHHmm = Formatters.currentWibHHmm();
    if (st == AttendanceStatus.hadir) {
      _checkInCtrl.text = widget.startHHmm;
      _checkOutCtrl.text = widget.endHHmm;
      _lateCtrl.text = '0';
    } else if (st == AttendanceStatus.terlambat) {
      final existing = widget.existing;
      final existingMins = existing?.status == AttendanceStatus.terlambat &&
              existing!.lateMinutes > 0
          ? existing.lateMinutes
          : null;
      if (existingMins != null && _initialIn.isNotEmpty) {
        _checkInCtrl.text = _initialIn;
        _lateCtrl.text = '$existingMins';
      } else {
        final autoIn = Formatters.hhmmToMinutes(nowHHmm) >
                Formatters.hhmmToMinutes(widget.startHHmm)
            ? nowHHmm
            : Formatters.addMinutesToHHmm(widget.startHHmm, 5);
        _checkInCtrl.text = autoIn;
        _lateCtrl.text =
            '${Formatters.calcLateMinutes(widget.startHHmm, autoIn)}';
      }
      _checkOutCtrl.text = widget.endHHmm;
    } else if (st == AttendanceStatus.pulangAwal) {
      _checkInCtrl.text = widget.startHHmm;
      if (widget.existing?.status == AttendanceStatus.pulangAwal &&
          _initialOut.isNotEmpty) {
        _checkOutCtrl.text = _initialOut;
      } else {
        _checkOutCtrl.text =
            Formatters.hhmmToMinutes(nowHHmm) >
                    Formatters.hhmmToMinutes(widget.startHHmm)
                ? nowHHmm
                : Formatters.addMinutesToHHmm(widget.endHHmm, -60);
      }
      _lateCtrl.text = '0';
    } else {
      _checkInCtrl.clear();
      _checkOutCtrl.clear();
      _lateCtrl.text = '0';
    }
  }

  Future<void> _pickTimeField(
    TextEditingController ctrl, {
    required bool isCheckIn,
  }) async {
    final parts = ctrl.text.trim().split(':');
    final initHour = int.tryParse(parts.isNotEmpty ? parts[0] : '7') ?? 7;
    final initMinute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initHour.clamp(0, 23),
        minute: initMinute.clamp(0, 59),
      ),
      builder: (ctx, child) {
        return MediaQuery(
          data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) return;

    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      ctrl.text = formatted;
      if (isCheckIn && _selectedStatus == AttendanceStatus.terlambat) {
        _lateCtrl.text =
            '${Formatters.calcLateMinutes(widget.startHHmm, formatted)}';
      }
    });
  }

  Future<void> _handleSave() async {
    if (_saving || widget.isDateBlocked) return;
    FocusScope.of(context).unfocus();

    final hasTimes = _selectedStatus == AttendanceStatus.hadir ||
        _selectedStatus == AttendanceStatus.terlambat ||
        _selectedStatus == AttendanceStatus.pulangAwal;

    final cleanIn = hasTimes ? _checkInCtrl.text.trim() : '';
    final cleanOut = hasTimes ? _checkOutCtrl.text.trim() : '';

    if (cleanIn.isNotEmpty &&
        cleanOut.isNotEmpty &&
        Formatters.hhmmToMinutes(cleanOut) <
            Formatters.hhmmToMinutes(cleanIn)) {
      setState(() {
        _errorText =
            'Jam pulang ($cleanOut) tidak boleh lebih awal dari jam masuk ($cleanIn).';
      });
      return;
    }

    final lateMins = _selectedStatus == AttendanceStatus.terlambat
        ? (int.tryParse(_lateCtrl.text.trim()) ??
            Formatters.calcLateMinutes(widget.startHHmm, cleanIn))
        : 0;

    setState(() {
      _saving = true;
      _errorText = null;
    });

    final res = await widget.school.saveAttendance(
      student: widget.student,
      status: _selectedStatus,
      lateMinutes: lateMins,
      checkInTime: cleanIn.isNotEmpty
          ? Formatters.combineDateAndWibTime(
              widget.school.selectedDate,
              cleanIn,
            )
          : null,
      checkOutTime: cleanOut.isNotEmpty
          ? Formatters.combineDateAndWibTime(
              widget.school.selectedDate,
              cleanOut,
            )
          : null,
      notes: _notesCtrl.text,
      healthNotes: _healthCtrl.text,
      correctionReason: _reasonCtrl.text,
    );

    if (!mounted) return;
    if (res.ok) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _errorText = res.error ?? 'Gagal menyimpan detail kehadiran.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final nowHHmm = Formatters.currentWibHHmm();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.student.fullName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        '${widget.className} • NIS ${widget.student.nis}',
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _saving
                      ? null
                      : () {
                          FocusScope.of(context).unfocus();
                          Navigator.pop(context, false);
                        },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AttendanceStatus.values.map((st) {
                final blockedByHoliday =
                    st == AttendanceStatus.alpa && widget.hasActiveHoliday;
                final blockedByCutoff = st == AttendanceStatus.hadir &&
                    widget.blockedPresentWindow;
                final disabled = widget.isDateBlocked ||
                    _saving ||
                    blockedByHoliday ||
                    blockedByCutoff;
                final active = _selectedStatus == st;
                final accent = st.accentColor(c);
                final textClr = st.textColor(c);

                return ChoiceChip(
                  label: Text(st.label),
                  selected: active,
                  showCheckmark: false,
                  onSelected: disabled
                      ? null
                      : (_) => setState(() {
                            _selectedStatus = st;
                            _errorText = null;
                            _applyAutoTimesForStatus(st);
                          }),
                  backgroundColor: c.card,
                  selectedColor: accent.withValues(alpha: 0.14),
                  side: BorderSide(
                    color:
                        active ? accent.withValues(alpha: 0.6) : c.border,
                    width: active ? 1.4 : 1,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active
                        ? textClr
                        : disabled
                            ? c.mutedInk.withValues(alpha: 0.5)
                            : c.ink,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            if (_selectedStatus == AttendanceStatus.sakit ||
                _selectedStatus == AttendanceStatus.izin ||
                _selectedStatus == AttendanceStatus.alpa) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.softSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: c.mutedInk,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Status ${_selectedStatus.label} tidak mencatat jam masuk & jam pulang (otomatis dikosongkan).',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.mutedInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_selectedStatus == AttendanceStatus.hadir) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.hadir.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: c.hadir.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_clock_outlined,
                      size: 18,
                      color: c.hadirText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Jam Hadir Otomatis: Masuk ${widget.startHHmm} WIB • Pulang ${widget.endHHmm} WIB',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.hadirText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: _selectedStatus == AttendanceStatus.terlambat
                        ? c.terlambatText
                        : c.brandTealText,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _selectedStatus == AttendanceStatus.terlambat
                          ? 'Sesuaikan Jam Datang / Menit Terlambat (Jadwal ${widget.startHHmm}–${widget.endHHmm})'
                          : 'Sesuaikan Jam Pulang Awal (Jadwal ${widget.startHHmm}–${widget.endHHmm})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _selectedStatus == AttendanceStatus.terlambat
                            ? c.terlambatText
                            : c.brandTealText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _checkInCtrl,
                      readOnly: true,
                      enabled: _selectedStatus == AttendanceStatus.terlambat,
                      onTap: _selectedStatus == AttendanceStatus.terlambat
                          ? () => _pickTimeField(
                                _checkInCtrl,
                                isCheckIn: true,
                              )
                          : null,
                      decoration: InputDecoration(
                        labelText: 'Jam Masuk (WIB)',
                        suffixIcon: Icon(
                          _selectedStatus == AttendanceStatus.terlambat
                              ? Icons.access_time
                              : Icons.lock_outline,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _checkOutCtrl,
                      readOnly: true,
                      enabled: _selectedStatus == AttendanceStatus.pulangAwal,
                      onTap: _selectedStatus == AttendanceStatus.pulangAwal
                          ? () => _pickTimeField(
                                _checkOutCtrl,
                                isCheckIn: false,
                              )
                          : null,
                      decoration: InputDecoration(
                        labelText: 'Jam Pulang (WIB)',
                        suffixIcon: Icon(
                          _selectedStatus == AttendanceStatus.pulangAwal
                              ? Icons.access_time
                              : Icons.lock_outline,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_selectedStatus == AttendanceStatus.terlambat) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in [5, 10, 15, 30, 45])
                      ActionChip(
                        label: Text(
                          '+$m mnt',
                          style: const TextStyle(fontSize: 11),
                        ),
                        onPressed: () {
                          setState(() {
                            _lateCtrl.text = '$m';
                            _checkInCtrl.text = Formatters.addMinutesToHHmm(
                              widget.startHHmm,
                              m,
                            );
                          });
                        },
                      ),
                    if (widget.isToday &&
                        Formatters.hhmmToMinutes(nowHHmm) >
                            Formatters.hhmmToMinutes(widget.startHHmm))
                      ActionChip(
                        label: Text(
                          'Sekarang ($nowHHmm)',
                          style: const TextStyle(fontSize: 11),
                        ),
                        onPressed: () {
                          setState(() {
                            _checkInCtrl.text = nowHHmm;
                            _lateCtrl.text =
                                '${Formatters.calcLateMinutes(widget.startHHmm, nowHHmm)}';
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _lateCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (val) {
                    final mins = int.tryParse(val.trim()) ?? 0;
                    final cleanMins = mins < 0 ? 0 : mins;
                    setState(() {
                      _checkInCtrl.text = Formatters.addMinutesToHHmm(
                        widget.startHHmm,
                        cleanMins,
                      );
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: 'Durasi Terlambat (menit)',
                    helperText: 'Ubah menit atau ketuk Jam Masuk di atas',
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Umum / Keterangan',
              ),
            ),
            if (_selectedStatus == AttendanceStatus.sakit) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _healthCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan Kesehatan (untuk UKS)',
                ),
              ),
            ],
            if (widget.existing != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alasan Koreksi (Audit Log)',
                  hintText: 'Opsional: mis. salah pilih status',
                ),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.sakit.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.sakit.withValues(alpha: 0.35)),
                ),
                child: Text(
                  _errorText!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.sakitText,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed:
                  widget.isDateBlocked || _saving ? null : _handleSave,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Simpan Detail Kehadiran',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol status kehadiran ringkas dalam 1 baris agar sejajar seperti tampilan Web.
class _CompactStatusButton extends StatelessWidget {
  final AttendanceStatus status;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  const _CompactStatusButton({
    required this.status,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final accent = status.accentColor(c);
    final textClr = status.textColor(c);

    final bgColor = selected
        ? accent.withValues(alpha: 0.16)
        : disabled
            ? c.softSurface
            : c.card;

    final borderColor = selected
        ? accent.withValues(alpha: 0.6)
        : disabled
            ? c.border.withValues(alpha: 0.6)
            : c.border;

    final fgColor = selected
        ? textClr
        : disabled
            ? c.mutedInk.withValues(alpha: 0.42)
            : c.mutedInk;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.3 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              status.shortLabel,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: fgColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip cepat pemilih kelas pada header Absensi Harian untuk guru multi-kelas.
class _ClassQuickChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ClassQuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    return Material(
      color: selected ? c.brandTeal.withValues(alpha: 0.15) : c.softSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color:
                  selected ? c.brandTeal.withValues(alpha: 0.6) : c.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? c.brandTealText : c.mutedInk,
            ),
          ),
        ),
      ),
    );
  }
}
