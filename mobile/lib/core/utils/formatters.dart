/// Helper format tanggal, jam WIB (`Asia/Jakarta`, UTC+7), dan perhitungan menit terlambat.
/// Selaras dengan `src/utils/formatters.js` pada aplikasi web.
class Formatters {
  Formatters._();

  static const Duration wibOffset = Duration(hours: 7);

  static const List<String> _weekdaysIndo = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _monthsLongIndo = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShortIndo = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Mengembalikan DateTime saat ini dalam zona waktu WIB (UTC+7).
  static DateTime nowJakarta() {
    return DateTime.now().toUtc().add(wibOffset);
  }

  /// Tanggal hari ini di Jakarta dalam format `YYYY-MM-DD`.
  static String getTodayJakartaIso() {
    final dt = nowJakarta();
    return formatIsoDate(dt);
  }

  static String getCurrentYearMonthJakarta() {
    return getTodayJakartaIso().substring(0, 7);
  }

  static String formatIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseIsoDate(String? isoDate) {
    if (isoDate == null || isoDate.trim().isEmpty) return null;
    final clean = isoDate.trim();
    final short = clean.length >= 10 ? clean.substring(0, 10) : clean;
    final parts = short.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Contoh: `Senin, 12 Oktober 2026`
  static String formatDateIndo(String? isoDate) {
    final dt = parseIsoDate(isoDate);
    if (dt == null) return isoDate?.isNotEmpty == true ? isoDate! : '-';
    final dayName = _weekdaysIndo[dt.weekday - 1];
    final monthName = _monthsLongIndo[dt.month - 1];
    return '$dayName, ${dt.day} $monthName ${dt.year}';
  }

  /// Contoh: `12 Okt 2026`
  static String formatShortDateIndo(String? isoDate) {
    final dt = parseIsoDate(isoDate);
    if (dt == null) return isoDate?.isNotEmpty == true ? isoDate! : '-';
    final monthName = _monthsShortIndo[dt.month - 1];
    return '${dt.day} $monthName ${dt.year}';
  }

  /// Contoh input `2026-10` -> `Oktober 2026`
  static String formatMonthYearIndo(String? yearMonth) {
    if (yearMonth == null || yearMonth.length < 7) return yearMonth ?? '-';
    final parts = yearMonth.split('-');
    if (parts.length < 2) return yearMonth;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y == null || m == null || m < 1 || m > 12) return yearMonth;
    return '${_monthsLongIndo[m - 1]} $y';
  }

  static String formatTimeWib(String? isoTimestamp) {
    final hhmm = extractWibTimeInput(isoTimestamp);
    if (hhmm.isEmpty) return '-';
    return '$hhmm WIB';
  }

  static String formatDateTimeWib(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(isoTimestamp.trim());
    if (parsed == null) return isoTimestamp;
    final wib = parsed.toUtc().add(wibOffset);
    final monthName = _monthsShortIndo[wib.month - 1];
    final hh = wib.hour.toString().padLeft(2, '0');
    final mm = wib.minute.toString().padLeft(2, '0');
    return '${wib.day} $monthName ${wib.year}, $hh:$mm WIB';
  }

  static String extractWibTimeInput(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.trim().isEmpty) return '';
    final parsed = DateTime.tryParse(isoTimestamp.trim());
    if (parsed == null) return '';
    final wib = parsed.toUtc().add(wibOffset);
    final hh = wib.hour.toString().padLeft(2, '0');
    final mm = wib.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String currentWibHHmm() {
    final wib = nowJakarta();
    return '${wib.hour.toString().padLeft(2, '0')}:${wib.minute.toString().padLeft(2, '0')}';
  }

  static String? combineDateAndWibTime(String? isoDate, String? timeHHmm) {
    if (isoDate == null || isoDate.isEmpty || timeHHmm == null || timeHHmm.isEmpty) {
      return null;
    }
    final cleanTime = timeHHmm.length == 5 ? '$timeHHmm:00' : timeHHmm;
    return '${isoDate}T$cleanTime+07:00';
  }

  static int hhmmToMinutes(String? hhmm) {
    if (hhmm == null || hhmm.isEmpty) return 0;
    final parts = hhmm.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '0') ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    return h * 60 + m;
  }

  static int calcLateMinutes(String? startHHmm, String? checkInHHmm) {
    if (startHHmm == null ||
        startHHmm.isEmpty ||
        checkInHHmm == null ||
        checkInHHmm.isEmpty) {
      return 0;
    }
    final diff = hhmmToMinutes(checkInHHmm) - hhmmToMinutes(startHHmm);
    return diff > 0 ? diff : 0;
  }

  static String addMinutesToHHmm(String hhmm, int minutesToAdd) {
    final base = hhmmToMinutes(hhmm);
    final total = (base + minutesToAdd).clamp(0, 23 * 60 + 59);
    final h = (total ~/ 60).toString().padLeft(2, '0');
    final m = (total % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String getInitials(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'SB';
    if (parts.length == 1) {
      final first = parts.first;
      return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
