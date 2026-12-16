import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/school_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/academic_calendar_model.dart';
import '../../state/school_provider.dart';

/// Kalender Akademik (mode baca untuk Guru & Orang Tua).
/// Menampilkan grid kalender bulanan interaktif (Sen–Min) dan daftar agenda
/// gabungan `public.academic_calendar` + libur nasional Indonesia.
class AcademicCalendarScreen extends StatefulWidget {
  const AcademicCalendarScreen({super.key});

  @override
  State<AcademicCalendarScreen> createState() => _AcademicCalendarScreenState();
}

class _AcademicCalendarScreenState extends State<AcademicCalendarScreen> {
  static const List<String> _weekdayHeaders = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  late int _year;
  late int _month;
  String? _selectedIsoDate;
  bool _holidaysOnly = false;

  @override
  void initState() {
    super.initState();
    final now = Formatters.nowJakarta();
    _year = now.year;
    _month = now.month;
    _selectedIsoDate = Formatters.formatIsoDate(now);
  }

  String get _currentYearMonth =>
      '$_year-${_month.toString().padLeft(2, '0')}';

  void _shiftMonth(int delta) {
    final next = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = next.year;
      _month = next.month;
      _selectedIsoDate = null;
    });
  }

  List<({int? day, String? iso, bool isWeekend})> _buildGridCells() {
    final firstDay = DateTime(_year, _month, 1);
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final mondayOffset = firstDay.weekday - 1;

    final cells = <({int? day, String? iso, bool isWeekend})>[];
    for (var i = 0; i < mondayOffset; i++) {
      cells.add((day: null, iso: null, isWeekend: false));
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final dt = DateTime(_year, _month, d);
      final iso = '$_currentYearMonth-${d.toString().padLeft(2, '0')}';
      final isWeekend =
          dt.weekday == DateTime.saturday || dt.weekday == DateTime.sunday;
      cells.add((day: d, iso: iso, isWeekend: isWeekend));
    }
    while (cells.length % 7 != 0) {
      cells.add((day: null, iso: null, isWeekend: false));
    }
    return cells;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final school = context.watch<SchoolProvider>();
    final allEvents = _holidaysOnly
        ? school.calendarEvents.where((e) => !e.isSchoolDay).toList()
        : school.calendarEvents;

    final eventsByDate = <String, List<AcademicCalendarEvent>>{};
    for (final ev in allEvents) {
      eventsByDate.putIfAbsent(ev.eventDate, () => []).add(ev);
    }

    final monthEvents = allEvents
        .where((e) => e.eventDate.startsWith(_currentYearMonth))
        .toList();

    final displayedEvents = _selectedIsoDate != null &&
            (eventsByDate[_selectedIsoDate!]?.isNotEmpty ?? false)
        ? eventsByDate[_selectedIsoDate!]!
        : monthEvents;

    final cells = _buildGridCells();
    final todayIso = Formatters.getTodayJakartaIso();

    return RefreshIndicator(
      onRefresh: school.refreshMasterData,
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
                      IconButton(
                        onPressed: () => _shiftMonth(-1),
                        icon: const Icon(Icons.chevron_left),
                        tooltip: 'Bulan sebelumnya',
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              Formatters.formatMonthYearIndo(_currentYearMonth),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: c.ink,
                              ),
                            ),
                            if (school.activeAcademicYear != null)
                              Text(
                                school.activeAcademicYear!.displayLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: c.mutedInk,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _shiftMonth(1),
                        icon: const Icon(Icons.chevron_right),
                        tooltip: 'Bulan berikutnya',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _weekdayHeaders.map((label) {
                      final isWeekendHeader = label == 'Sab' || label == 'Min';
                      return Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isWeekendHeader
                                  ? c.sakitText
                                  : c.mutedInk,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cells.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      childAspectRatio: 1,
                    ),
                    itemBuilder: (ctx, idx) {
                      final cell = cells[idx];
                      if (cell.day == null || cell.iso == null) {
                        return const SizedBox.shrink();
                      }
                      final dayEvents = eventsByDate[cell.iso!] ?? const [];
                      final hasHoliday = dayEvents.any((e) => !e.isSchoolDay);
                      final isSelected = _selectedIsoDate == cell.iso;
                      final isToday = todayIso == cell.iso;

                      Color? bgColor;
                      if (isSelected) {
                        bgColor = c.brandTeal.withValues(alpha: 0.16);
                      } else if (hasHoliday) {
                        bgColor = c.sakit.withValues(alpha: 0.1);
                      } else if (cell.isWeekend) {
                        bgColor = c.softSurface;
                      }

                      return InkWell(
                        onTap: () {
                          setState(() {
                            _selectedIsoDate =
                                _selectedIsoDate == cell.iso ? null : cell.iso;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? c.brandTeal
                                  : isToday
                                      ? c.brandTealText
                                      : c.border.withValues(alpha: 0.7),
                              width: isSelected || isToday ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${cell.day}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isToday || isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: hasHoliday || cell.isWeekend
                                      ? c.sakitText
                                      : c.ink,
                                ),
                              ),
                              if (dayEvents.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: dayEvents.take(3).map((ev) {
                                    return Container(
                                      width: 5,
                                      height: 5,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: SchoolConfig.calendarEventColor(
                                          ev.eventType,
                                          c,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        label: const Text(
                          'Hari Libur Saja',
                          style: TextStyle(fontSize: 12),
                        ),
                        selected: _holidaysOnly,
                        onSelected: (v) => setState(() => _holidaysOnly = v),
                        selectedColor: c.terlambat.withValues(alpha: 0.16),
                      ),
                      if (_selectedIsoDate != null)
                        ActionChip(
                          label: Text(
                            'Tgl: ${Formatters.formatShortDateIndo(_selectedIsoDate)} (Reset)',
                            style: const TextStyle(fontSize: 11),
                          ),
                          onPressed: () =>
                              setState(() => _selectedIsoDate = null),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _selectedIsoDate != null &&
                    (eventsByDate[_selectedIsoDate!]?.isNotEmpty ?? false)
                ? 'Agenda ${Formatters.formatShortDateIndo(_selectedIsoDate)}'
                : 'Agenda ${Formatters.formatMonthYearIndo(_currentYearMonth)} (${displayedEvents.length})',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (school.masterLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (displayedEvents.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'Tidak ada agenda pada ${Formatters.formatMonthYearIndo(_currentYearMonth)}.',
                    style: TextStyle(fontSize: 12, color: c.mutedInk),
                  ),
                ),
              ),
            )
          else
            ...displayedEvents.map((ev) {
              final accent = SchoolConfig.calendarEventColor(ev.eventType, c);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: 46,
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      Formatters.formatDateIndo(ev.eventDate),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: c.mutedInk,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      SchoolConfig.calendarEventLabel(
                                        ev.eventType,
                                      ),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ev.title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                              if (ev.description != null &&
                                  ev.description!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  ev.description!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.mutedInk,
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
              );
            }),
        ],
      ),
    );
  }
}
