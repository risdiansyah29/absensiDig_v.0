import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_service.dart';
import '../core/utils/error_translator.dart';
import '../data/models/class_model.dart';
import '../data/models/profile_model.dart';
import '../data/models/student_model.dart';
import '../data/repositories/auth_repository.dart';

/// State autentikasi dan profil aktif (`profiles`, `class_teachers`, `student_parents`).
/// Selaras dengan `src/context/AuthContext.jsx`.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository() {
    _bootstrap();
  }

  final AuthRepository _repository;
  StreamSubscription<AuthState>? _authSub;

  Session? _session;
  ProfileModel? _profile;
  List<ClassModel> _assignedClasses = const [];
  List<StudentModel> _linkedChildren = const [];

  bool _initialized = false;
  bool _loading = false;
  String _error = '';

  Session? get session => _session;
  ProfileModel? get profile => _profile;
  List<ClassModel> get assignedClasses => _assignedClasses;
  List<StudentModel> get linkedChildren => _linkedChildren;

  bool get initialized => _initialized;
  bool get loading => _loading;
  String get error => _error;
  bool get isAuthenticated => _session != null && _profile != null;

  Future<void> _bootstrap() async {
    if (!SupabaseService.isReady) {
      _initialized = true;
      notifyListeners();
      return;
    }

    _authSub = _repository.onAuthStateChange.listen((authState) {
      final nextSession = authState.session;
      if (authState.event == AuthChangeEvent.signedOut || nextSession == null) {
        _clearUserState();
        notifyListeners();
      } else if (nextSession.user.id != _profile?.id) {
        _session = nextSession;
        loadCurrentUser(nextSession);
      } else {
        _session = nextSession;
      }
    });

    final initialSession = _repository.currentSession;
    _session = initialSession;
    if (initialSession != null) {
      await loadCurrentUser(initialSession);
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> loadCurrentUser(Session currentSession) async {
    _loading = true;
    _error = '';
    notifyListeners();

    try {
      final ctx = await _repository.loadUserContext(currentSession.user.id);
      _session = currentSession;
      _profile = ctx.profile;
      _assignedClasses = ctx.assignedClasses;
      _linkedChildren = ctx.linkedChildren;
      _error = '';
    } catch (err) {
      _clearUserState();
      _error = ErrorTranslator.translate(err, 'Gagal memuat profil akun.');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (!SupabaseService.isReady) {
      _error = SupabaseService.initError;
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = '';
    notifyListeners();

    try {
      final res = await _repository.signInWithPassword(
        email: email,
        password: password,
      );
      final nextSession = res.session;
      if (nextSession == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      final ctx = await _repository.loadUserContext(nextSession.user.id);
      _session = nextSession;
      _profile = ctx.profile;
      _assignedClasses = ctx.assignedClasses;
      _linkedChildren = ctx.linkedChildren;
      _error = '';
      _loading = false;
      notifyListeners();
      return true;
    } catch (err) {
      _clearUserState();
      _error = ErrorTranslator.translate(err, 'Gagal masuk ke akun.');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      await _repository.signOut();
    } finally {
      _clearUserState();
      _error = '';
      notifyListeners();
    }
  }

  void clearError() {
    if (_error.isEmpty) return;
    _error = '';
    notifyListeners();
  }

  void _clearUserState() {
    _session = null;
    _profile = null;
    _assignedClasses = const [];
    _linkedChildren = const [];
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
