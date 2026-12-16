import 'package:absensi_binekas_mobile/app.dart';
import 'package:absensi_binekas_mobile/core/config/env.dart';
import 'package:absensi_binekas_mobile/core/constants/school_config.dart';
import 'package:absensi_binekas_mobile/core/theme/app_theme.dart';
import 'package:absensi_binekas_mobile/core/utils/formatters.dart';
import 'package:absensi_binekas_mobile/core/utils/whatsapp_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Env validation rejects secret key and empty config', () {
    expect(Env.validateConfig('', ''), isNotEmpty);
    expect(
      Env.validateConfig('https://abc.supabase.co', 'sb_secret_123'),
      contains('sb_secret_'),
    );
    expect(
      Env.validateConfig('https://abc.supabase.co', 'sb_publishable_123'),
      isEmpty,
    );
  });

  test('AttendanceStatus normalizes Indonesian inputs', () {
    expect(AttendanceStatus.fromString('hadir'), AttendanceStatus.hadir);
    expect(AttendanceStatus.fromString('Alfa'), AttendanceStatus.alpa);
    expect(AttendanceStatus.fromString('Pulang Awal'), AttendanceStatus.pulangAwal);
    expect(AttendanceStatus.fromString('Telat'), AttendanceStatus.terlambat);
  });

  test('WhatsAppHelper normalizes Indonesian phone numbers', () {
    expect(WhatsAppHelper.normalizePhone('0812-3456-7890'), '6281234567890');
    expect(WhatsAppHelper.normalizePhone('81234567890'), '6281234567890');
    expect(WhatsAppHelper.normalizePhone('-'), isNull);
  });

  test('Formatters computes late minutes accurately', () {
    expect(Formatters.calcLateMinutes('07:00', '07:15'), 15);
    expect(Formatters.calcLateMinutes('07:00', '06:55'), 0);
  });

  testWidgets('App renders login screen and supports theme toggle', (
    tester,
  ) async {
    await tester.pumpWidget(const BinekasMobileApp());
    await tester.pumpAndSettle();

    expect(find.text('Portal Kehadiran'), findsOneWidget);
    expect(find.text('Masuk Portal'), findsOneWidget);

    final toggleBtn = find.byIcon(Icons.dark_mode_outlined);
    if (toggleBtn.evaluate().isNotEmpty) {
      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    }

    expect(AppSemanticColors.dark.canvas, const Color(0xFF0B1120));
  });
}
