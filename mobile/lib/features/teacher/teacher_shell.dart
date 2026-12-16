import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/theme_toggle_button.dart';
import '../../state/auth_provider.dart';
import '../shared/academic_calendar_screen.dart';
import '../shared/profile_tab.dart';
import 'daily_attendance_screen.dart';
import 'monthly_recap_screen.dart';
import 'weekly_report_screen.dart';

/// Shell navigasi utama untuk peran Guru / Wali Kelas (`tim_kelas`).
class TeacherShell extends StatefulWidget {
  const TeacherShell({super.key});

  @override
  State<TeacherShell> createState() => _TeacherShellState();
}

class _TeacherShellState extends State<TeacherShell> {
  int _index = 0;

  static const List<Widget> _pages = [
    DailyAttendanceScreen(),
    MonthlyRecapScreen(),
    WeeklyReportScreen(),
    AcademicCalendarScreen(),
    ProfileTab(),
  ];

  static const List<String> _titles = [
    'Absensi Harian',
    'Rekap Bulanan',
    'Laporan Mingguan',
    'Kalender Akademik',
    'Profil Guru',
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final profile = context.watch<AuthProvider>().profile;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo-binekas.png',
              width: 28,
              height: 28,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titles[_index],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    profile?.fullName ?? 'Wali Kelas / Guru',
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
        actions: const [ThemeToggleButton()],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Harian',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Bulanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_view_week_outlined),
            selectedIcon: Icon(Icons.calendar_view_week),
            label: 'Mingguan',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Kalender',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
