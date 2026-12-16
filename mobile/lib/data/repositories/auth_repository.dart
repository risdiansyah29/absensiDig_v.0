import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_service.dart';
import '../../core/utils/error_translator.dart';
import '../models/class_model.dart';
import '../models/profile_model.dart';
import '../models/student_model.dart';

class LoadedUserContext {
  const LoadedUserContext({
    required this.profile,
    this.assignedClasses = const [],
    this.linkedChildren = const [],
  });

  final ProfileModel profile;
  final List<ClassModel> assignedClasses;
  final List<StudentModel> linkedChildren;
}

/// Repository autentikasi dan pemuatan profil + relasi peran.
/// Selaras dengan `src/context/AuthContext.jsx`.
class AuthRepository {
  SupabaseClient get _client => SupabaseService.requireClient();

  Session? get currentSession => SupabaseService.maybeClient?.auth.currentSession;

  Stream<AuthState> get onAuthStateChange {
    final client = SupabaseService.maybeClient;
    if (client == null) return const Stream.empty();
    return client.auth.onAuthStateChange;
  }

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      return await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } catch (err) {
      throw Exception(ErrorTranslator.translate(err, 'Gagal masuk ke sistem.'));
    }
  }

  Future<void> signOut() async {
    final client = SupabaseService.maybeClient;
    if (client == null) return;
    await client.auth.signOut();
  }

  Future<LoadedUserContext> loadUserContext(String userId) async {
    try {
      final profileRow = await _client
          .from('profiles')
          .select('id, full_name, email, phone, role, nip, unit, avatar_url, is_active')
          .eq('id', userId)
          .single();

      final profile = ProfileModel.fromJson(profileRow);

      if (!profile.isActive) {
        await _client.auth.signOut();
        throw Exception(
          'Akun Anda saat ini nonaktif. Hubungi Tim IT Sekolah Binekas.',
        );
      }

      var assignedClasses = <ClassModel>[];
      var linkedChildren = <StudentModel>[];

      if (profile.isTeacher) {
        final ctRows = await _client
            .from('class_teachers')
            .select(
              'id, is_homeroom, classes:class_id (id, code, name, grade_level, phase, school_start_time, school_end_time, academic_year_id)',
            )
            .eq('teacher_id', userId);

        assignedClasses = (ctRows as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .where((row) => row['classes'] is Map<String, dynamic>)
            .map(
              (row) => ClassModel.fromJson(
                row['classes'] as Map<String, dynamic>,
                isHomeroom: row['is_homeroom'] == true,
              ),
            )
            .toList();
      } else if (profile.isParent) {
        final spRows = await _client
            .from('student_parents')
            .select(
              'id, relationship, is_primary_contact, receive_whatsapp, '
              'students:student_id ('
              'id, nis, nisn, full_name, gender, birth_date, class_id, medical_notes, '
              'classes:class_id (id, code, name, grade_level, phase, school_start_time, school_end_time)'
              ')',
            )
            .eq('parent_id', userId);

        linkedChildren = (spRows as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .where((row) => row['students'] is Map<String, dynamic>)
            .map(
              (row) => StudentModel.fromJson(
                row['students'] as Map<String, dynamic>,
                relationship: row['relationship']?.toString(),
                isPrimaryContact: row['is_primary_contact'] == true,
                receiveWhatsApp: row['receive_whatsapp'] != false,
              ),
            )
            .toList();
      }

      return LoadedUserContext(
        profile: profile,
        assignedClasses: assignedClasses,
        linkedChildren: linkedChildren,
      );
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal memuat profil pengguna.'),
      );
    }
  }
}
