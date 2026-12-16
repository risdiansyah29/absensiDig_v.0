import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/school_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_translator.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/monthly_report_model.dart';
import '../../data/models/student_model.dart';
import '../../data/repositories/attendance_repository.dart';
import '../../state/auth_provider.dart';

class _ParentHealthSummary {
  const _ParentHealthSummary({
    required this.sickDaysCount,
    required this.latestHealthNotes,
    required this.latestUksStatus,
    required this.latestUksNotes,
    this.latestSickDate,
  });

  final int sickDaysCount;
  final String latestHealthNotes;
  final String latestUksStatus;
  final String latestUksNotes;
  final String? latestSickDate;
}

/// Ringkasan Raport Bulanan untuk Orang Tua (`orang_tua`).
/// Menghitung rekap bulanan dan catatan kesehatan UKS langsung dari `attendances`
/// milik anaknya sendiri (selaras dengan `src/modules/RaportModule.jsx`).
class ParentRaportScreen extends StatefulWidget {
  const ParentRaportScreen({super.key});

  @override
  State<ParentRaportScreen> createState() => _ParentRaportScreenState();
}

class _ParentRaportScreenState extends State<ParentRaportScreen> {
  final _attendanceRepo = AttendanceRepository();

  String _selectedMonth = Formatters.getCurrentYearMonthJakarta();
  String _selectedChildId = '';
  bool _loading = false;
  String? _error;
  List<MonthlyReportModel> _summaries = const [];
  Map<String, _ParentHealthSummary> _healthByStudentId = const {};
  String _lastChildSignature = '';

  List<({String id, String label})> _recentMonths() {
    final now = Formatters.nowJakarta();
    return List.generate(6, (i) {
      final dt = DateTime(now.year, now.month - i, 1);
      final id = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
      return (id: id, label: Formatters.formatMonthYearIndo(id));
    });
  }

  Future<void> _loadRaport(List<StudentModel> children) async {
    if (children.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final parts = _selectedMonth.split('-');
      final yNum = int.parse(parts[0]);
      final mNum = int.parse(parts[1]);
      final lastDay = DateTime(yNum, mNum + 1, 0).day;
      final startIso = '$_selectedMonth-01';
      final endIso = '$_selectedMonth-${lastDay.toString().padLeft(2, '0')}';

      final dailyRows = await _attendanceRepo.fetchDailyAttendance(
        startDate: startIso,
        endDate: endIso,
      );

      final summaries = <MonthlyReportModel>[];
      final healthMap = <String, _ParentHealthSummary>{};

      for (final child in children) {
        final rows = dailyRows.where((r) => r.studentId == child.id).toList();
        final hadir =
            rows.where((r) => r.status == AttendanceStatus.hadir).length;
        final terlambat =
            rows.where((r) => r.status == AttendanceStatus.terlambat).length;
        final sakit =
            rows.where((r) => r.status == AttendanceStatus.sakit).length;
        final izin =
            rows.where((r) => r.status == AttendanceStatus.izin).length;
        final alpa =
            rows.where((r) => r.status == AttendanceStatus.alpa).length;
        final pulangAwal =
            rows.where((r) => r.status == AttendanceStatus.pulangAwal).length;
        final totalLate = rows.fold<int>(0, (sum, r) => sum + r.lateMinutes);
        final totalRecorded = rows.length;
        final present = hadir + terlambat + pulangAwal;
        final pct = totalRecorded > 0 ? (present / totalRecorded) * 100 : 100.0;

        summaries.add(
          MonthlyReportModel(
            studentId: child.id,
            nis: child.nis,
            nisn: child.nisn,
            studentName: child.fullName,
            gender: child.gender,
            classId: child.classId,
            className: child.studentClass?.name ?? '-',
            phase: child.studentClass?.phase ?? '-',
            yearMonth: _selectedMonth,
            effectiveSchoolDays: 22,
            totalRecordedDays: totalRecorded,
            hadirCount: hadir,
            terlambatCount: terlambat,
            sakitCount: sakit,
            izinCount: izin,
            alpaCount: alpa,
            pulangAwalCount: pulangAwal,
            totalLateMinutes: totalLate,
            attendanceRatePct: pct,
            isLateThresholdReached: terlambat >= 3,
          ),
        );

        final sickRows = rows
            .where(
              (r) =>
                  r.status == AttendanceStatus.sakit ||
                  (r.healthNotes != null && r.healthNotes!.trim().isNotEmpty),
            )
            .toList();
        final latestSick = sickRows.firstOrNull;
        healthMap[child.id] = _ParentHealthSummary(
          sickDaysCount:
              sickRows.where((r) => r.status == AttendanceStatus.sakit).length,
          latestHealthNotes: latestSick?.healthNotes ?? '',
          latestUksStatus: latestSick?.uksFollowupStatus ?? 'tidak_perlu',
          latestUksNotes: latestSick?.uksFollowupNotes ?? '',
          latestSickDate: latestSick?.attendanceDate,
        );
      }

      if (!mounted) return;
      setState(() {
        _summaries = summaries;
        _healthByStudentId = healthMap;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = ErrorTranslator.translate(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  ({String label, Color accent, Color textColor}) _badgeMeta(
    double pct,
    AppSemanticColors c,
  ) {
    if (pct >= 90) {
      return (label: 'Sangat Baik', accent: c.hadir, textColor: c.hadirText);
    }
    if (pct >= 80) {
      return (label: 'Baik', accent: c.terlambat, textColor: c.terlambatText);
    }
    return (label: 'Perlu Perhatian', accent: c.sakit, textColor: c.sakitText);
  }

  String _buildRemark(MonthlyReportModel row) {
    if (row.alpaCount > 0) {
      return 'Terdapat ${row.alpaCount} hari ketidakhadiran tanpa keterangan. Wali kelas mendorong koordinasi aktif bersama orang tua agar kehadiran ananda tetap terjaga.';
    }
    if (row.terlambatCount >= 3) {
      return 'Ananda tercatat ${row.terlambatCount} kali keterlambatan (${row.totalLateMinutes} menit). Perlu pembiasaan berangkat lebih awal bersama orang tua.';
    }
    if (row.sakitCount >= 2) {
      return 'Ananda sempat berhalangan hadir karena alasan kesehatan (${row.sakitCount} hari). Semoga kondisi ananda semakin pulih.';
    }
    if (row.totalRecordedDays == 0) {
      return 'Belum ada catatan kehadiran pada bulan ini.';
    }
    return 'Ananda menunjukkan kedisiplinan, tanggung jawab, dan kehadiran yang sangat baik sepanjang bulan ini.';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final children = context.watch<AuthProvider>().linkedChildren;
    if (children.isNotEmpty &&
        (_selectedChildId.isEmpty ||
            !children.any((ch) => ch.id == _selectedChildId))) {
      _selectedChildId = children.first.id;
    }

    final signature = children.map((ch) => ch.id).join(',');
    if (children.isNotEmpty && _lastChildSignature != signature) {
      _lastChildSignature = signature;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadRaport(children);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final children = context.watch<AuthProvider>().linkedChildren;
    final months = _recentMonths();

    final activeSummary = _summaries
            .where((s) => s.studentId == _selectedChildId)
            .firstOrNull ??
        _summaries.firstOrNull;
    final activeHealth = activeSummary != null
        ? _healthByStudentId[activeSummary.studentId]
        : null;

    return RefreshIndicator(
      onRefresh: () => _loadRaport(children),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Raport Kehadiran & Kesehatan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedMonth,
                    decoration: const InputDecoration(
                      labelText: 'Periode Bulan',
                      prefixIcon: Icon(Icons.date_range),
                    ),
                    items: months
                        .map(
                          (m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(
                              m.label,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedMonth = val);
                        _loadRaport(children);
                      }
                    },
                  ),
                  if (children.length > 1) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: children.map((ch) {
                        final selected = ch.id == _selectedChildId;
                        return ChoiceChip(
                          label: Text(ch.fullName),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedChildId = ch.id),
                          selectedColor: c.brandTeal.withValues(alpha: 0.16),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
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
          else if (activeSummary == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Belum ada data siswa tertaut.',
                    style: TextStyle(color: c.mutedInk),
                  ),
                ),
              ),
            )
          else ...[
            Builder(
              builder: (context) {
                final meta = _badgeMeta(activeSummary.attendanceRatePct, c);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            _AttendanceRing(
                              pct: activeSummary.attendanceRatePct,
                              strokeColor: meta.accent,
                              trackColor: c.border,
                              inkColor: c.ink,
                              mutedColor: c.mutedInk,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeSummary.studentName,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: c.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${activeSummary.className} • NIS ${activeSummary.nis}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.mutedInk,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          meta.accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      meta.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: meta.textColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tercatat ${activeSummary.totalRecordedDays} hari pada ${Formatters.formatMonthYearIndo(_selectedMonth)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: c.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.85,
                          children: [
                            _MetricBox(
                              'Hadir',
                              activeSummary.hadirCount,
                              c.hadir,
                              c.hadirText,
                            ),
                            _MetricBox(
                              'Terlambat',
                              activeSummary.terlambatCount,
                              c.terlambat,
                              c.terlambatText,
                            ),
                            _MetricBox(
                              'Sakit',
                              activeSummary.sakitCount,
                              c.sakit,
                              c.sakitText,
                            ),
                            _MetricBox(
                              'Izin',
                              activeSummary.izinCount,
                              c.izin,
                              c.izinText,
                            ),
                            _MetricBox(
                              'Alpa',
                              activeSummary.alpaCount,
                              c.alpa,
                              c.alpaText,
                            ),
                            _MetricBox(
                              'Pulang Awal',
                              activeSummary.pulangAwalCount,
                              c.pulangAwal,
                              c.pulangAwalText,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.softSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: c.border),
                          ),
                          child: Text(
                            _buildRemark(activeSummary),
                            style: TextStyle(
                              fontSize: 12,
                              color: c.mutedInk,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: c.sakit.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.health_and_safety_outlined,
                            color: c.sakitText,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kesehatan & Tindak Lanjut UKS',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.brandTeal.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${activeHealth?.sickDaysCount ?? 0} hari sakit',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.brandTealText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (activeHealth == null ||
                        (activeHealth.sickDaysCount == 0 &&
                            activeHealth.latestHealthNotes.isEmpty &&
                            activeHealth.latestUksNotes.isEmpty))
                      Text(
                        'Tidak ada catatan sakit atau tindak lanjut UKS pada bulan ini.',
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mutedInk,
                        ),
                      )
                    else ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: c.hadir.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Status UKS: ${SchoolConfig.uksFollowupLabel(activeHealth.latestUksStatus)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: c.hadirText,
                              ),
                            ),
                          ),
                          if (activeHealth.latestSickDate != null)
                            Text(
                              'Terakhir: ${Formatters.formatShortDateIndo(activeHealth.latestSickDate)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: c.mutedInk,
                              ),
                            ),
                        ],
                      ),
                      if (activeHealth.latestHealthNotes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Keluhan / Gejala: ${activeHealth.latestHealthNotes}',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.ink,
                          ),
                        ),
                      ],
                      if (activeHealth.latestUksNotes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Tindak Lanjut Petugas UKS: ${activeHealth.latestUksNotes}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.brandTealText,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AttendanceRing extends StatelessWidget {
  const _AttendanceRing({
    required this.pct,
    required this.strokeColor,
    required this.trackColor,
    required this.inkColor,
    required this.mutedColor,
  });

  final double pct;
  final Color strokeColor;
  final Color trackColor;
  final Color inkColor;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    final clamped = pct.clamp(0.0, 100.0);
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(96, 96),
            painter: _RingPainter(
              progress: clamped / 100,
              strokeColor: strokeColor,
              trackColor: trackColor,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${clamped.round()}%',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: inkColor,
                ),
              ),
              Text(
                'Kehadiran',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: mutedColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.strokeColor,
    required this.trackColor,
  });

  final double progress;
  final Color strokeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 12) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;

    final arcPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox(this.label, this.count, this.accent, this.textColor);

  final String label;
  final int count;
  final Color accent;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
