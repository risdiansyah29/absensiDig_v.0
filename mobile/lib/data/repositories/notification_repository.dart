import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_service.dart';
import '../../core/utils/error_translator.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../models/parent_notification_model.dart';
import '../models/student_model.dart';

class SendNotificationResult {
  const SendNotificationResult({
    required this.mode,
    this.recipientPhone,
    this.whatsappUrl,
  });

  final String mode; // 'gateway' | 'dry_run' | 'whatsapp_web' | 'portal'
  final String? recipientPhone;
  final String? whatsappUrl;
}

/// Repository notifikasi orang tua (`public.parent_notifications` + Edge Function
/// `send-parent-notification` dengan fallback tautan `wa.me`).
/// Selaras dengan `src/services/notificationService.js`.
class NotificationRepository {
  SupabaseClient get _client => SupabaseService.requireClient();

  static bool _edgeFunctionMarkedUnavailable = false;

  Future<List<ParentNotificationModel>> fetchParentNotifications({
    String? studentId,
    int limit = 50,
  }) async {
    try {
      var filter = _client.from('parent_notifications').select(
        'id, student_id, parent_id, attendance_id, notification_type, channel, '
        'recipient_phone, title, message_body, status, triggered_by, sent_at, '
        'error_message, created_at, '
        'students:student_id (id, nis, full_name, class_id, classes:class_id(id, name)), '
        'actor:triggered_by (id, full_name, role)',
      );

      if (studentId != null && studentId.isNotEmpty) {
        filter = filter.eq('student_id', studentId);
      }

      final rows = await filter
          .order('created_at', ascending: false)
          .limit(limit);

      return (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(ParentNotificationModel.fromJson)
          .toList();
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(
          err,
          'Gagal memuat riwayat notifikasi orang tua.',
        ),
      );
    }
  }

  Future<({String? recipientPhone, String? parentId})> _resolveRecipientFromDb(
    String studentId,
    String? initialPhone,
    String? initialParentId,
  ) async {
    var resolvedPhone = WhatsAppHelper.normalizePhone(initialPhone);
    var resolvedParentId = initialParentId;

    if (resolvedPhone != null && resolvedParentId != null) {
      return (recipientPhone: resolvedPhone, parentId: resolvedParentId);
    }

    final spRows = await _client
        .from('student_parents')
        .select(
          'id, parent_id, is_primary_contact, receive_whatsapp, '
          'profiles:parent_id (id, full_name, phone)',
        )
        .eq('student_id', studentId)
        .order('is_primary_contact', ascending: false);

    final studentRow = await _client
        .from('students')
        .select('id, emergency_contact_name, emergency_contact_phone')
        .eq('id', studentId)
        .maybeSingle();

    final mergedMap = <String, dynamic>{
      ...?studentRow,
      'student_parents': spRows,
    };

    final contact = WhatsAppHelper.resolveStudentParentContact(
      StudentModel.fromJson(mergedMap),
    );

    resolvedParentId ??= contact.parentId;
    resolvedPhone ??= contact.phone;

    return (recipientPhone: resolvedPhone, parentId: resolvedParentId);
  }

  Future<SendNotificationResult> sendParentNotification({
    required String studentId,
    String? parentId,
    String? attendanceId,
    required String notificationType,
    String channel = 'whatsapp',
    String? recipientPhone,
    required String title,
    required String messageBody,
    Map<String, dynamic> metadata = const {},
  }) async {
    final resolved = await _resolveRecipientFromDb(
      studentId,
      recipientPhone,
      parentId,
    );

    if (channel == 'whatsapp' && resolved.recipientPhone == null) {
      throw Exception(
        'Nomor WhatsApp orang tua untuk siswa ini belum terdaftar. '
        'Pastikan nomor WA sudah diisi dan siswa ditautkan pada Manajemen Akun Orang Tua.',
      );
    }

    final payload = <String, dynamic>{
      'student_id': studentId,
      'parent_id': resolved.parentId,
      'attendance_id': attendanceId,
      'notification_type': notificationType,
      'channel': channel,
      'recipient_phone': resolved.recipientPhone,
      'title': title,
      'message_body': messageBody,
      'metadata': metadata,
    };

    if (!_edgeFunctionMarkedUnavailable) {
      try {
        final response = await _client.functions.invoke(
          'send-parent-notification',
          body: payload,
        );
        final data = response.data;
        if (data is Map<String, dynamic>) {
          if (data['ok'] == false && data['error'] != null) {
            throw Exception(data['error'].toString());
          }
          final notif = data['notification'] is Map<String, dynamic>
              ? data['notification'] as Map<String, dynamic>
              : null;
          final finalPhone = WhatsAppHelper.normalizePhone(
            notif?['recipient_phone']?.toString() ?? resolved.recipientPhone,
          );
          final mode = (data['mode'] ?? 'dry_run').toString();
          final waUrl = (channel == 'whatsapp' &&
                  mode != 'gateway' &&
                  finalPhone != null)
              ? WhatsAppHelper.buildWhatsAppUrl(finalPhone, messageBody)
              : null;

          return SendNotificationResult(
            mode: mode,
            recipientPhone: finalPhone,
            whatsappUrl: waUrl,
          );
        }
      } catch (err) {
        if (!ErrorTranslator.isEdgeFunctionUnavailable(err)) {
          throw Exception(
            ErrorTranslator.translate(
              err,
              'Gagal mengirim notifikasi ke orang tua.',
            ),
          );
        }
        _edgeFunctionMarkedUnavailable = true;
      }
    }

    // Fallback langsung ke `public.parent_notifications` + tautan `wa.me`
    try {
      final currentUser = _client.auth.currentUser;
      final waUrl = (channel == 'whatsapp' && resolved.recipientPhone != null)
          ? WhatsAppHelper.buildWhatsAppUrl(resolved.recipientPhone, messageBody)
          : null;
      final deliveryMode = waUrl != null ? 'whatsapp_web' : 'portal';
      final nowIso = DateTime.now().toUtc().toIso8601String();

      await _client.from('parent_notifications').insert(<String, dynamic>{
        'student_id': studentId,
        'parent_id': resolved.parentId,
        'attendance_id': attendanceId,
        'notification_type': notificationType,
        'channel': channel,
        'recipient_phone': resolved.recipientPhone,
        'title': title,
        'message_body': messageBody,
        'status': 'sent',
        'triggered_by': currentUser?.id,
        'sent_at': nowIso,
        'metadata': <String, dynamic>{
          ...metadata,
          'delivery_mode': deliveryMode,
          'processed_at': nowIso,
        },
      });

      return SendNotificationResult(
        mode: deliveryMode,
        recipientPhone: resolved.recipientPhone,
        whatsappUrl: waUrl,
      );
    } catch (err) {
      throw Exception(
        ErrorTranslator.translate(err, 'Gagal menyimpan notifikasi orang tua.'),
      );
    }
  }
}
