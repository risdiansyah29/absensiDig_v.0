import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/school_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_translator.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/academic_year_model.dart';
import '../../data/models/monthly_report_model.dart';
import '../../data/repositories/report_repository.dart';
import '../../state/school_provider.dart';

/// Halaman Rekapitulasi Bulanan untuk Guru / Wali Kelas (`tim_kelas`).
/// Mengkonsumsi `public.v_monthly_attendance_report` dengan filter Bulan, Fase, Kelas, & Pencarian.
class MonthlyRecapScreen extends StatefulWidget {
  const MonthlyRecapScreen({super.key});

  @override
  State<MonthlyRecapScreen> createState() => _MonthlyRecapScreenState();
}

class _MonthlyRecapScreenState extends State<MonthlyRecapScreen> {
  final _repo = ReportRepository();

  String _selectedMonth = Formatters.getCurrentYearMonthJakarta();
  String _selectedPhase = 'semua';
  String _selectedClassId = 'semua';
  String _searchQuery = '';
  bool _loading = false;
  String? _error;
  List<MonthlyReportModel> _rows = const [];
  int _lastDataVersion = -1;
  String _lastAyId = '';

  List<({String id, String label})> _buildMonthOptions(AcademicYearModel? ay) {
    if (ay != null) {
      final match = RegExp(r'^(\d{4})[\/-](\d{4})$').firstMatch(ay.name.trim());
      if (match != null) {
        final startYear = int.parse(match.group(1)!);
        final endYear = int.parse(match.group(2)!);
        final sem = ay.semester == 2 ? 2 : 1;
        final monthNums = sem == 1 ? [12, 11, 10, 9, 8, 7] : [6, 5, 4, 3, 2, 1];
        final calYear = sem == 1 ? startYear : endYear;
        return monthNums.map((mn) {
          final id = '$calYear-${mn.toString().padLeft(2, '0')}';
          return (id: id, label: Formatters.formatMonthYearIndo(id));
        }).toList();
      }
    }

    final now = Formatters.nowJakarta();
    return List.generate(6, (i) {
      final dt = DateTime(now.year, now.month - i, 1);
      final id = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
      return (id: id, label: Formatters.formatMonthYearIndo(id));
    });
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.fetchMonthlyReport(
        yearMonth: _selectedMonth,
        phase: _selectedPhase,
        classId: _selectedClassId,
      );
      if (!mounted) return;
      setState(() => _rows = data);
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
    final school = context.watch<SchoolProvider>();
    final ay = school.activeAcademicYear;
    final options = _buildMonthOptions(ay);
    if (!options.any((m) => m.id == _selectedMonth) && options.isNotEmpty) {
      _selectedMonth = options.first.id;
    }

    final ayId = ay?.id ?? '';
    if (_lastDataVersion != school.dataVersion || _lastAyId != ayId) {
      _lastDataVersion = school.dataVersion;
      _lastAyId = ayId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadReport();
      });
    }
  }

  void _onPhaseChanged(String phase, SchoolProvider school) {
    var nextClass = _selectedClassId;
    if (phase != 'semua' && nextClass != 'semua') {
      final cls = school.classes.where((c) => c.id == nextClass).firstOrNull;
      if (cls != null && cls.phase != phase) {
        nextClass = 'semua';
      }
    }
    setState(() {
      _selectedPhase = phase;
      _selectedClassId = nextClass;
    });
    _loadReport();
  }

  void _onClassChanged(String classId, SchoolProvider school) {
    var nextPhase = _selectedPhase;
    if (classId != 'semua') {
      final cls = school.classes.where((c) => c.id == classId).firstOrNull;
      if (cls != null && nextPhase != 'semua' && nextPhase != cls.phase) {
        nextPhase = cls.phase;
      }
    }
    setState(() {
      _selectedClassId = classId;
      _selectedPhase = nextPhase;
    });
    _loadReport();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final school = context.watch<SchoolProvider>();
    final monthOptions = _buildMonthOptions(school.activeAcademicYear);

    final scopedClasses = _selectedPhase == 'semua'
        ? school.classes
        : school.classes.where((cls) => cls.phase == _selectedPhase).toList();

    final filtered = _rows.where((row) {
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return row.studentName.toLowerCase().contains(q) ||
          row.nis.toLowerCase().contains(q) ||
          row.className.toLowerCase().contains(q);
    }).toList();

    final avgRate = filtered.isEmpty
        ? 0.0
        : filtered.fold<double>(0, (s, r) => s + r.attendanceRatePct) /
            filtered.length;
    final lateAlertsCount =
        filtered.where((r) => r.isLateThresholdReached).length;

    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedMonth,
                          decoration: const InputDecoration(
                            labelText: 'Bulan',
                            prefixIcon: Icon(Icons.date_range, size: 18),
                            prefixIconConstraints: BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            contentPadding: EdgeInsets.fromLTRB(8, 12, 6, 12),
                          ),
                          items: monthOptions
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(
                                    m.label,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedMonth = val);
                              _loadReport();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 5,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedPhase,
                          decoration: const InputDecoration(
                            labelText: 'Fase',
                            prefixIcon: Icon(Icons.layers_outlined, size: 18),
                            prefixIconConstraints: BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            contentPadding: EdgeInsets.fromLTRB(8, 12, 6, 12),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: 'semua',
                              child: Text(
                                'Semua Fase',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                            ...SchoolConfig.phaseShortLabels.entries.map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(
                                  e.value,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) _onPhaseChanged(val, school);
                          },
                        ),
                      ),
                    ],
                  ),
                  if (scopedClasses.length > 1) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: scopedClasses
                              .any((cls) => cls.id == _selectedClassId)
                          ? _selectedClassId
                          : 'semua',
                      decoration: const InputDecoration(
                        labelText: 'Kelas',
                        prefixIcon: Icon(Icons.class_outlined),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'semua',
                          child: Text(
                            'Semua Kelas',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        ...scopedClasses.map(
                          (cls) => DropdownMenuItem(
                            value: cls.id,
                            child: Text(
                              cls.name,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) _onClassChanged(val, school);
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: const InputDecoration(
                      hintText: 'Cari nama siswa atau NIS...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _KpiBadge(
                        '${filtered.length} Siswa',
                        c.brandTeal,
                        c.brandTealText,
                      ),
                      _KpiBadge(
                        'Rata-rata ${avgRate.toStringAsFixed(0)}%',
                        c.hadir,
                        c.hadirText,
                      ),
                      if (lateAlertsCount > 0)
                        _KpiBadge(
                          '$lateAlertsCount Telat >=3x',
                          c.terlambat,
                          c.terlambatText,
                        ),
                    ],
                  ),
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
                padding: const EdgeInsets.all(20),
                child: Text(
                  _error!,
                  style: TextStyle(color: c.sakitText),
                ),
              ),
            )
          else if (filtered.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Belum ada rekap bulanan tercatat pada periode ini.',
                    style: TextStyle(color: c.mutedInk),
                  ),
                ),
              ),
            )
          else
            ...filtered.map((row) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.studentName,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                  Text(
                                    '${row.className} • ${SchoolConfig.phaseShortLabels[row.phase] ?? row.phase} • ${row.effectiveSchoolDays} hari efektif',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: c.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
                                '${row.attendanceRatePct.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: c.hadirText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _StatPill('Hadir', row.hadirCount, c.hadir, c.hadirText),
                            _StatPill(
                              'Telat',
                              row.terlambatCount,
                              c.terlambat,
                              c.terlambatText,
                            ),
                            _StatPill('Sakit', row.sakitCount, c.sakit, c.sakitText),
                            _StatPill('Izin', row.izinCount, c.izin, c.izinText),
                            _StatPill('Alpa', row.alpaCount, c.alpa, c.alpaText),
                            _StatPill(
                              'Pulang',
                              row.pulangAwalCount,
                              c.pulangAwal,
                              c.pulangAwalText,
                            ),
                          ],
                        ),
                        if (row.isLateThresholdReached) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Peringatan: terlambat >= 3x bulan ini',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.terlambatText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _KpiBadge extends StatelessWidget {
  const _KpiBadge(this.label, this.accent, this.textColor);

  final String label;
  final Color accent;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill(this.label, this.count, this.accent, this.textColor);

  final String label;
  final int count;
  final Color accent;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
