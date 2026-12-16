import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_translator.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../../data/models/parent_notification_model.dart';
import '../../data/models/student_model.dart';
import '../../data/models/weekly_report_model.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/report_repository.dart';
import '../../state/school_provider.dart';

/// Halaman Laporan Mingguan, Pratinjau WhatsApp, dan Riwayat Notifikasi Terkirim
/// untuk Guru (`tim_kelas`). Selaras dengan `src/modules/WeeklyReportModule.jsx`.
class WeeklyReportScreen extends StatefulWidget {
  const WeeklyReportScreen({super.key});

  @override
  State<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends State<WeeklyReportScreen> {
  final _reportRepo = ReportRepository();
  final _notifRepo = NotificationRepository();

  String _selectedClassId = 'semua';
  String _searchQuery = '';
  bool _currentWeekOnly = false;
  bool _loading = false;
  String? _error;
  String? _sendingKey;
  List<WeeklyReportModel> _rows = const [];
  List<ParentNotificationModel> _notifications = const [];
  int _lastDataVersion = -1;

  String _currentWeekStartIso() {
    final now = Formatters.nowJakarta();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return Formatters.formatIsoDate(monday);
  }

  Future<void> _loadWeekly() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _reportRepo.fetchWeeklyReport(
          weekStart: _currentWeekOnly ? _currentWeekStartIso() : null,
          classId: _selectedClassId,
        ),
        _notifRepo.fetchParentNotifications(limit: 20),
      ]);
      if (!mounted) return;
      setState(() {
        _rows = results[0] as List<WeeklyReportModel>;
        _notifications = results[1] as List<ParentNotificationModel>;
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
    final school = context.watch<SchoolProvider>();
    if (_selectedClassId != 'semua' &&
        !school.classes.any((cls) => cls.id == _selectedClassId)) {
      _selectedClassId = 'semua';
    }
    if (_lastDataVersion != school.dataVersion) {
      _lastDataVersion = school.dataVersion;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadWeekly();
      });
    }
  }

  String _buildWeeklyMessage(
    WeeklyReportModel row,
    ResolvedParentContact contact,
  ) {
    final period =
        '${Formatters.formatShortDateIndo(row.weekStart)} – ${Formatters.formatShortDateIndo(row.weekEnd)}';
    return 'Yth. ${contact.parentName}, berikut ringkasan kehadiran mingguan '
        '${row.studentName} (${row.className}) periode $period:\n'
        '• Hadir: ${row.hadirCount} hari\n'
        '• Terlambat: ${row.terlambatCount} hari (${row.totalLateMinutes} mnt)\n'
        '• Sakit: ${row.sakitCount} | Izin: ${row.izinCount} | Alpa: ${row.alpaCount}\n'
        'Persentase kehadiran: ${row.attendanceRatePct.toStringAsFixed(0)}%.';
  }

  Future<void> _sendWeeklyWa(
    SchoolProvider school,
    WeeklyReportModel row,
    StudentModel? student,
  ) async {
    final c = AppSemanticColors.of(context);
    final key = '${row.studentId}-${row.weekStart}';
    final contact = WhatsAppHelper.resolveStudentParentContact(student);
    final message = _buildWeeklyMessage(row, contact);

    setState(() => _sendingKey = key);
    try {
      final res = await school.sendParentNotification(
        studentId: row.studentId,
        parentId: contact.parentId,
        notificationType: 'weekly_report',
        channel: 'whatsapp',
        recipientPhone: contact.phone,
        title: 'Laporan Mingguan — ${row.studentName}',
        messageBody: message,
        metadata: {'week_start': row.weekStart, 'week_end': row.weekEnd},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Laporan mingguan tercatat (${res.mode}).'),
          backgroundColor: c.brandTeal,
        ),
      );
      if (res.whatsappUrl != null) {
        final uri = Uri.tryParse(res.whatsappUrl!);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
      await _loadWeekly();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorTranslator.translate(err)),
          backgroundColor: c.sakit,
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingKey = null);
    }
  }

  Future<void> _openPreviewSheet(
    SchoolProvider school,
    WeeklyReportModel row,
    StudentModel? student,
  ) async {
    final contact = WhatsAppHelper.resolveStudentParentContact(student);
    final message = _buildWeeklyMessage(row, contact);

    final shouldSend = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final c = AppSemanticColors.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pratinjau Pesan Orang Tua',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Penerima: ${contact.parentName} (${contact.phone ?? "Belum terdaftar"})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: c.brandTealText,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.softSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.border),
                ),
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    color: c.ink,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.send),
                label: const Text(
                  'Kirim via WhatsApp & Catat',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (shouldSend == true && mounted) {
      await _sendWeeklyWa(school, row, student);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final school = context.watch<SchoolProvider>();
    final studentMap = <String, StudentModel>{
      for (final s in school.students) s.id: s,
    };

    final filtered = _rows.where((row) {
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return row.studentName.toLowerCase().contains(q) ||
          row.nis.toLowerCase().contains(q) ||
          row.className.toLowerCase().contains(q);
    }).toList();

    final attentionCount = filtered.where((r) => r.needsAttention).length;
    final safeCount = filtered.length - attentionCount;

    return RefreshIndicator(
      onRefresh: _loadWeekly,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua Pekan'),
                        selected: !_currentWeekOnly,
                        onSelected: (_) {
                          setState(() => _currentWeekOnly = false);
                          _loadWeekly();
                        },
                        selectedColor: c.brandTeal.withValues(alpha: 0.16),
                      ),
                      ChoiceChip(
                        label: const Text('Pekan Ini'),
                        selected: _currentWeekOnly,
                        onSelected: (_) {
                          setState(() => _currentWeekOnly = true);
                          _loadWeekly();
                        },
                        selectedColor: c.brandTeal.withValues(alpha: 0.16),
                      ),
                    ],
                  ),
                  if (school.classes.length > 1) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: school.classes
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
                            'Semua Kelas Diampu',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        ...school.classes.map(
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
                        if (val != null) {
                          setState(() => _selectedClassId = val);
                          _loadWeekly();
                        }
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
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _StatusSummaryBadge(
                        '$safeCount Aman',
                        c.hadir,
                        c.hadirText,
                      ),
                      _StatusSummaryBadge(
                        '$attentionCount Perlu Perhatian',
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
                    'Belum ada laporan mingguan tersedia.',
                    style: TextStyle(color: c.mutedInk),
                  ),
                ),
              ),
            )
          else
            ...filtered.map((row) {
              final key = '${row.studentId}-${row.weekStart}';
              final isSending = _sendingKey == key;
              final student = studentMap[row.studentId];
              final badgeAccent =
                  row.needsAttention ? c.terlambat : c.hadir;
              final badgeText =
                  row.needsAttention ? c.terlambatText : c.hadirText;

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
                                    '${row.className} • ${Formatters.formatShortDateIndo(row.weekStart)} – ${Formatters.formatShortDateIndo(row.weekEnd)}',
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
                                color: badgeAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                row.needsAttention
                                    ? 'Perlu Perhatian'
                                    : '${row.attendanceRatePct.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: badgeText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Hadir: ${row.hadirCount} • Telat: ${row.terlambatCount} • Sakit: ${row.sakitCount} • Izin: ${row.izinCount} • Alpa: ${row.alpaCount}',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () =>
                                  _openPreviewSheet(school, row, student),
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'Pratinjau',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: isSending
                                  ? null
                                  : () => _sendWeeklyWa(school, row, student),
                              icon: isSending
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.send, size: 16),
                              label: const Text(
                                'Kirim WA',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

          // Riwayat Pengiriman Notifikasi Orang Tua
          if (_notifications.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 18,
                  color: c.brandTeal,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Riwayat Notifikasi Terkirim',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                ),
                Text(
                  '${_notifications.length} terbaru',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: c.mutedInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._notifications.take(10).map((n) {
              final accent = n.status == 'failed'
                  ? c.sakit
                  : n.status == 'pending'
                      ? c.terlambat
                      : c.hadir;
              final textClr = n.status == 'failed'
                  ? c.sakitText
                  : n.status == 'pending'
                      ? c.terlambatText
                      : c.hadirText;
              final statusLabel = n.status == 'delivered' || n.status == 'sent'
                  ? 'Terkirim'
                  : n.status == 'failed'
                      ? 'Gagal'
                      : 'Menunggu';

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: textClr,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          n.messageBody,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${n.channel.toUpperCase()} • ${n.recipientPhone ?? "-"} • '
                          '${n.actorName ?? "Sistem"} • '
                          '${Formatters.formatDateTimeWib(n.sentAt ?? n.createdAt)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: c.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _StatusSummaryBadge extends StatelessWidget {
  const _StatusSummaryBadge(this.label, this.accent, this.textColor);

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
