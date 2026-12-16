import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/school_config.dart';
import '../../core/theme/app_theme.dart';
import '../../state/auth_provider.dart';

class UnsupportedRoleScreen extends StatelessWidget {
  const UnsupportedRoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: c.brandTeal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.desktop_windows_outlined,
                          color: c.brandTealText,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Gunakan Portal Web untuk Peran Ini',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Akun Anda (${profile?.fullName ?? "-"}) memiliki peran '
                        '${SchoolConfig.formatRoleLabel(profile?.role)}. '
                        'Aplikasi mobile Flutter khusus untuk Wali Kelas/Guru dan Orang Tua.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: c.mutedInk,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              context.read<AuthProvider>().signOut(),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.logout),
                          label: const Text('Keluar & Ganti Akun'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
