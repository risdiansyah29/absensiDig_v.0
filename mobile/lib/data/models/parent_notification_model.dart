/// Model baris tabel `public.parent_notifications`.
class ParentNotificationModel {
  const ParentNotificationModel({
    required this.id,
    required this.studentId,
    this.parentId,
    this.attendanceId,
    required this.notificationType,
    required this.channel,
    this.recipientPhone,
    required this.title,
    required this.messageBody,
    required this.status,
    this.triggeredBy,
    this.sentAt,
    this.errorMessage,
    this.createdAt,
    this.studentName,
    this.className,
    this.actorName,
  });

  final String id;
  final String studentId;
  final String? parentId;
  final String? attendanceId;
  final String notificationType;
  final String channel;
  final String? recipientPhone;
  final String title;
  final String messageBody;
  final String status;
  final String? triggeredBy;
  final String? sentAt;
  final String? errorMessage;
  final String? createdAt;
  final String? studentName;
  final String? className;
  final String? actorName;

  factory ParentNotificationModel.fromJson(Map<String, dynamic> json) {
    final studentMap = json['students'] is Map<String, dynamic>
        ? json['students'] as Map<String, dynamic>
        : null;
    final classMap = studentMap?['classes'] is Map<String, dynamic>
        ? studentMap!['classes'] as Map<String, dynamic>
        : null;
    final actorMap = json['actor'] is Map<String, dynamic>
        ? json['actor'] as Map<String, dynamic>
        : null;

    return ParentNotificationModel(
      id: (json['id'] ?? '').toString(),
      studentId: (json['student_id'] ?? '').toString(),
      parentId: json['parent_id']?.toString(),
      attendanceId: json['attendance_id']?.toString(),
      notificationType: (json['notification_type'] ?? 'general').toString(),
      channel: (json['channel'] ?? 'whatsapp').toString(),
      recipientPhone: json['recipient_phone']?.toString(),
      title: (json['title'] ?? '').toString(),
      messageBody: (json['message_body'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      triggeredBy: json['triggered_by']?.toString(),
      sentAt: json['sent_at']?.toString(),
      errorMessage: json['error_message']?.toString(),
      createdAt: json['created_at']?.toString(),
      studentName: studentMap?['full_name']?.toString(),
      className: classMap?['name']?.toString(),
      actorName: actorMap?['full_name']?.toString(),
    );
  }
}
