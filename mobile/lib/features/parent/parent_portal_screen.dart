import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/school_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_translator.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/attendance_model.dart';
import '../../data/models/parent_notification_model.dart';
import '../../data/models/student_model.dart';
import '../../data/models/weekly_report_model.dart';
import '../../data/repositories/attendance_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/report_repository.dart';
import '../../state/auth_provider.dart';

/// Portal Orang Tua / Wali (`orang_tua`).
/// Selaras dengan `src/modules/ParentPortalModule.jsx`.
class ParentPortalScreen extends StatefulWidget {
  const ParentPortalScreen({super.key});

  @override
  State<ParentPortalScreen> createState() => _ParentPortalScreenState();
}

class _ParentPortalScreenState extends State<ParentPortalScreen> {
  final _attendanceRepo = AttendanceRepository();
  final _reportRepo = ReportRepository();
  final _notifRepo = NotificationRepository();

  String _selectedChildId = '';
  bool _loading = false;
  String? _error;

  List<AttendanceModel> _dailyHistory = const [];
  List<WeeklyReportModel> _weeklyReports = const [];
  List<ParentNotificationModel> _notifications = const [];
  String _loadedChildId = '';

  Future<void> _loadChildData(String studentId) async {
    setState(() {
      _loading = true;
      _error = null;
      _loadedChildId = studentId;
    });

    try {
      final results = await Future.wait([
        _attendanceRepo.fetchDailyAttendance(studentId: studentId),
        _reportRepo.fetchWeeklyReport(studentId: studentId),
        _notifRepo.fetchParentNotifications(studentId: studentId, limit: 20),
      ]);

      if (!mounted) return;
      setState(() {
        _dailyHistory = results[0] as List<AttendanceModel>;
        _weeklyReports = results[1] as List<WeeklyReportModel>;
        _notifications = results[2] as List<ParentNotificationModel>;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = ErrorTranslator.translate(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final children = context.watch<AuthProvider>().linkedChildren;
    if (children.isEmpty) return;

    if (_selectedChildId.isEmpty ||
        !children.any((c) => c.id == _selectedChildId)) {
      _selectedChildId = children.first.id;
    }

    if (_loadedChildId != _selectedChildId) {
      final targetId = _selectedChildId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadChildData(targetId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final auth = context.watch<AuthProvider>();
    final children = auth.linkedChildren;

    if (children.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_off_outlined,
                    size: 40,
                    color: c.mutedInk,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum Ada Data Siswa Tertaut',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Akun (${auth.profile?.email ?? "-"}) belum ditautkan ke data siswa. Hubungi Admin Sekolah / Tim IT SD Binekas.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: c.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final StudentModel activeChild = children
            .where((ch) => ch.id == _selectedChildId)
            .firstOrNull ??
        children.first;

    return RefreshIndicator(
      onRefresh: () => _loadChildData(activeChild.id),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (children.length > 1) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: children.map((child) {
                final selected = child.id == activeChild.id;
                return ChoiceChip(
                  label: Text(child.fullName),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _selectedChildId = child.id);
                    _loadChildData(child.id);
                  },
                  selectedColor: c.brandTeal.withValues(alpha: 0.16),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],

          // Kartu profil anak
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: c.brandTeal.withValues(alpha: 0.14),
                    child: Text(
                      Formatters.getInitials(activeChild.fullName),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: c.brandTealText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeChild.fullName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${activeChild.studentClass?.name ?? "-"} • '
                          '${SchoolConfig.formatPhaseLabel(activeChild.studentClass?.phase)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.izinText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'NIS: ${activeChild.nis}'
                          '${activeChild.nisn != null ? ' • NISN: ${activeChild.nisn}' : ''}',
                          style: TextStyle(
                            fontSize: 11,
                            color: c.mutedInk,
                          ),
                        ),
                        if (activeChild.medicalNotes != null &&
                            activeChild.medicalNotes!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Catatan Kesehatan: ${activeChild.medicalNotes}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.sakitText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error!,
                  style: TextStyle(color: c.sakitText),
                ),
              ),
            )
          else ...[
            Text(
              'Ringkasan Laporan Mingguan',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            if (_weeklyReports.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Belum ada ringkasan mingguan tercatat.',
                    style: TextStyle(fontSize: 12, color: c.mutedInk),
                  ),
                ),
              )
            else
              ..._weeklyReports.take(4).map(
                    (wk) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${Formatters.formatShortDateIndo(wk.weekStart)} – ${Formatters.formatShortDateIndo(wk.weekEnd)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                  Text(
                                    '${wk.attendanceRatePct.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: c.hadirText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Hadir: ${wk.hadirCount} • Telat: ${wk.terlambatCount} • '
                                'Sakit: ${wk.sakitCount} • Izin: ${wk.izinCount} • '
                                'Alpa: ${wk.alpaCount} • Pulang: ${wk.pulangAwalCount}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

            const SizedBox(height: 16),
            Text(
              'Riwayat Kehadiran Harian',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            if (_dailyHistory.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Belum ada riwayat harian.',
                    style: TextStyle(fontSize: 12, color: c.mutedInk),
                  ),
                ),
              )
            else
              ..._dailyHistory.take(15).map(
                    (row) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  Formatters.formatShortDateIndo(
                                    row.attendanceDate,
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: row.status
                                      .accentColor(c)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  row.status.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: row.status.textColor(c),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (row.checkInTime != null ||
                                  row.checkOutTime != null)
                                Text(
                                  'Masuk: ${Formatters.formatTimeWib(row.checkInTime)}'
                                  '${row.checkOutTime != null ? ' • Pulang: ${Formatters.formatTimeWib(row.checkOutTime)}' : ''}'
                                  '${row.lateMinutes > 0 ? ' (+${row.lateMinutes} mnt)' : ''}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: c.mutedInk,
                                  ),
                                ),
                              if ((row.healthNotes ?? row.notes)?.isNotEmpty ==
                                  true)
                                Text(
                                  row.healthNotes?.isNotEmpty == true
                                      ? row.healthNotes!
                                      : row.notes!,
                                  style: TextStyle(fontSize: 12, color: c.ink),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

            const SizedBox(height: 16),
            Text(
              'Pesan & Notifikasi Sekolah',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            if (_notifications.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Belum ada pemberitahuan yang dikirimkan ke akun Anda.',
                    style: TextStyle(fontSize: 12, color: c.mutedInk),
                  ),
                ),
              )
            else
              ..._notifications.map(
                (n) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  n.title,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                              Text(
                                n.channel.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: c.brandTealText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            n.messageBody,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.ink,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            Formatters.formatDateTimeWib(
                              n.sentAt ?? n.createdAt,
                            ),
                            style: TextStyle(
                              fontSize: 11,
                              color: c.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
