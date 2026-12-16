import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/auth/unsupported_role_screen.dart';
import '../../features/parent/parent_shell.dart';
import '../../features/teacher/teacher_shell.dart';
import '../../state/auth_provider.dart';

class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String teacher = '/teacher';
  static const String parent = '/parent';
  static const String unsupportedRole = '/unsupported-role';
}

/// Konfigurasi GoRouter berbasis status autentikasi dan peran pengguna (`tim_kelas` vs `orang_tua`).
GoRouter createAppRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: authProvider,
    redirect: (context, state) {
      if (!authProvider.initialized) {
        return AppRoutes.login;
      }

      final location = state.matchedLocation;
      final isLoggedIn = authProvider.isAuthenticated;

      if (!isLoggedIn) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      final profile = authProvider.profile!;
      if (profile.isTeacher) {
        return location == AppRoutes.teacher ? null : AppRoutes.teacher;
      }
      if (profile.isParent) {
        return location == AppRoutes.parent ? null : AppRoutes.parent;
      }
      return location == AppRoutes.unsupportedRole
          ? null
          : AppRoutes.unsupportedRole;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.teacher,
        builder: (context, state) => const TeacherShell(),
      ),
      GoRoute(
        path: AppRoutes.parent,
        builder: (context, state) => const ParentShell(),
      ),
      GoRoute(
        path: AppRoutes.unsupportedRole,
        builder: (context, state) => const UnsupportedRoleScreen(),
      ),
    ],
  );
}
