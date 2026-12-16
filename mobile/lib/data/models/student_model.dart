import 'class_model.dart';

class StudentParentLink {
  const StudentParentLink({
    required this.id,
    this.parentId,
    this.relationship,
    required this.isPrimaryContact,
    required this.receiveWhatsApp,
    this.parentName,
    this.parentPhone,
    this.parentEmail,
  });

  final String id;
  final String? parentId;
  final String? relationship;
  final bool isPrimaryContact;
  final bool receiveWhatsApp;
  final String? parentName;
  final String? parentPhone;
  final String? parentEmail;

  factory StudentParentLink.fromJson(Map<String, dynamic> json) {
    final profileMap = json['profiles'] is Map<String, dynamic>
        ? json['profiles'] as Map<String, dynamic>
        : null;
    return StudentParentLink(
      id: (json['id'] ?? '').toString(),
      parentId: (json['parent_id'] ?? profileMap?['id'])?.toString(),
      relationship: json['relationship']?.toString(),
      isPrimaryContact: json['is_primary_contact'] == true,
      receiveWhatsApp: json['receive_whatsapp'] != false,
      parentName: profileMap?['full_name']?.toString(),
      parentPhone: profileMap?['phone']?.toString(),
      parentEmail: profileMap?['email']?.toString(),
    );
  }
}

/// Model baris tabel `public.students` beserta relasi `classes` & `student_parents`.
class StudentModel {
  const StudentModel({
    required this.id,
    required this.nis,
    this.nisn,
    required this.fullName,
    this.gender,
    this.birthDate,
    required this.classId,
    this.medicalNotes,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.isActive = true,
    this.studentClass,
    this.parentLinks = const [],
    this.relationship,
    this.isPrimaryContact = false,
    this.receiveWhatsApp = true,
  });

  final String id;
  final String nis;
  final String? nisn;
  final String fullName;
  final String? gender;
  final String? birthDate;
  final String classId;
  final String? medicalNotes;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final bool isActive;
  final ClassModel? studentClass;
  final List<StudentParentLink> parentLinks;

  // Field tambahan saat dimuat dari relasi `student_parents` (role `orang_tua`)
  final String? relationship;
  final bool isPrimaryContact;
  final bool receiveWhatsApp;

  factory StudentModel.fromJson(
    Map<String, dynamic> json, {
    String? relationship,
    bool isPrimaryContact = false,
    bool receiveWhatsApp = true,
  }) {
    final classMap = json['classes'] is Map<String, dynamic>
        ? json['classes'] as Map<String, dynamic>
        : null;

    final rawParents = json['student_parents'];
    final parentList = rawParents is List
        ? rawParents
            .whereType<Map<String, dynamic>>()
            .map(StudentParentLink.fromJson)
            .toList()
        : <StudentParentLink>[];

    return StudentModel(
      id: (json['id'] ?? '').toString(),
      nis: (json['nis'] ?? '').toString(),
      nisn: json['nisn']?.toString(),
      fullName: (json['full_name'] ?? '').toString(),
      gender: json['gender']?.toString(),
      birthDate: json['birth_date']?.toString(),
      classId: (json['class_id'] ?? '').toString(),
      medicalNotes: json['medical_notes']?.toString(),
      emergencyContactName: json['emergency_contact_name']?.toString(),
      emergencyContactPhone: json['emergency_contact_phone']?.toString(),
      isActive: json['is_active'] != false,
      studentClass: classMap != null ? ClassModel.fromJson(classMap) : null,
      parentLinks: parentList,
      relationship: relationship,
      isPrimaryContact: isPrimaryContact,
      receiveWhatsApp: receiveWhatsApp,
    );
  }
}
