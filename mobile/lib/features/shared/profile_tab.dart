import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/school_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/auth_provider.dart';
import '../../state/school_provider.dart';
import '../../state/theme_provider.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final auth = context.watch<AuthProvider>();
    final school = context.watch<SchoolProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final profile = auth.profile;

    if (profile == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: c.brandTeal.withValues(alpha: 0.14),
                  child: Text(
                    Formatters.getInitials(profile.fullName),
                    style: TextStyle(
                      fontSize: 18,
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
                        profile.fullName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.brandTeal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          SchoolConfig.formatRoleLabel(profile.role),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: c.brandTealText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.email,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tampilan Aplikasi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined, size: 16),
                        label: Text('Sistem', style: TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                        label: Text('Terang', style: TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                        label: Text('Gelap', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                    selected: {themeProvider.mode},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) {
                        themeProvider.setThemeMode(set.first);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (school.academicYears.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tahun Ajaran & Semester Aktif',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: school.selectedAcademicYearId.isNotEmpty
                        ? school.selectedAcademicYearId
                        : null,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.school_outlined),
                    ),
                    items: school.academicYears
                        .map(
                          (ay) => DropdownMenuItem<String>(
                            value: ay.id,
                            child: Text(
                              ay.displayLabel,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        school.changeAcademicYear(val);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        if (profile.isTeacher) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kelas Diampu',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (auth.assignedClasses.isEmpty)
                    Text(
                      'Belum ada penugasan kelas di database.',
                      style: TextStyle(fontSize: 12, color: c.mutedInk),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: auth.assignedClasses
                          .map(
                            (cls) => Chip(
                              label: Text(
                                '${cls.name} (${cls.startHHmm}–${cls.endHHmm} WIB)',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (profile.isParent) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ananda Tertaut',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (auth.linkedChildren.isEmpty)
                    Text(
                      'Belum ada siswa tertaut ke akun orang tua ini.',
                      style: TextStyle(fontSize: 12, color: c.mutedInk),
                    )
                  else
                    ...auth.linkedChildren.map(
                      (child) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: c.izin.withValues(alpha: 0.14),
                          child: Text(
                            Formatters.getInitials(child.fullName),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.izinText,
                            ),
                          ),
                        ),
                        title: Text(
                          child.fullName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        subtitle: Text(
                          '${child.studentClass?.name ?? "-"} • NIS ${child.nis}',
                          style: TextStyle(fontSize: 12, color: c.mutedInk),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => auth.signOut(),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.sakitText,
            side: BorderSide(color: c.sakit.withValues(alpha: 0.4)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.logout),
          label: const Text(
            'Keluar dari Akun',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
