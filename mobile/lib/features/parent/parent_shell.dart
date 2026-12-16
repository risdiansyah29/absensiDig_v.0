import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/theme_toggle_button.dart';
import '../../state/auth_provider.dart';
import '../shared/academic_calendar_screen.dart';
import '../shared/profile_tab.dart';
import 'parent_portal_screen.dart';
import 'parent_raport_screen.dart';

/// Shell navigasi utama untuk peran Orang Tua / Wali (`orang_tua`).
class ParentShell extends StatefulWidget {
  const ParentShell({super.key});

  @override
  State<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<ParentShell> {
  int _index = 0;

  static const List<Widget> _pages = [
    ParentPortalScreen(),
    ParentRaportScreen(),
    AcademicCalendarScreen(),
    ProfileTab(),
  ];

  static const List<String> _titles = [
    'Portal Keluarga',
    'Raport Kehadiran',
    'Kalender Akademik',
    'Profil Akun',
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
                    profile?.fullName ?? 'Orang Tua / Wali',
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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment),
            label: 'Raport',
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
