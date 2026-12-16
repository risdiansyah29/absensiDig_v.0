import '../../data/models/student_model.dart';

class ResolvedParentContact {
  const ResolvedParentContact({
    this.parentId,
    required this.parentName,
    this.phone,
    required this.hasPhone,
    required this.receiveWhatsApp,
    required this.source,
  });

  final String? parentId;
  final String parentName;
  final String? phone;
  final bool hasPhone;
  final bool receiveWhatsApp;
  final String source; // 'student_parents' | 'emergency_contact' | 'none'
}

/// Helper normalisasi & URL WhatsApp, selaras dengan `src/utils/whatsapp.js`.
class WhatsAppHelper {
  WhatsAppHelper._();

  static String? normalizePhone(String? rawPhone) {
    if (rawPhone == null) return null;
    final trimmed = rawPhone.trim();
    if (trimmed.isEmpty || trimmed == '-') return null;

    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty || digits.length < 8) return null;

    if (digits.startsWith('0')) {
      return '62${digits.substring(1)}';
    }
    if (digits.startsWith('8')) {
      return '62$digits';
    }
    return digits;
  }

  static ResolvedParentContact resolveStudentParentContact(StudentModel? student) {
    if (student == null) {
      return const ResolvedParentContact(
        parentId: null,
        parentName: 'Orang Tua / Wali',
        phone: null,
        hasPhone: false,
        receiveWhatsApp: true,
        source: 'none',
      );
    }

    final links = student.parentLinks;
    final withPhone = <({StudentParentLink link, String phone})>[];
    for (final link in links) {
      final normalized = normalizePhone(link.parentPhone);
      if (normalized != null) {
        withPhone.add((link: link, phone: normalized));
      }
    }

    ({StudentParentLink link, String phone})? matched;
    for (final item in withPhone) {
      if (item.link.receiveWhatsApp && item.link.isPrimaryContact) {
        matched = item;
        break;
      }
    }
    matched ??= withPhone.where((item) => item.link.receiveWhatsApp).firstOrNull;
    matched ??= withPhone.firstOrNull;

    if (matched != null) {
      return ResolvedParentContact(
        parentId: matched.link.parentId,
        parentName: matched.link.parentName ??
            student.emergencyContactName ??
            'Orang Tua / Wali',
        phone: matched.phone,
        hasPhone: true,
        receiveWhatsApp: matched.link.receiveWhatsApp,
        source: 'student_parents',
      );
    }

    final primaryLink =
        links.where((l) => l.isPrimaryContact).firstOrNull ?? links.firstOrNull;
    final fallbackPhone = normalizePhone(student.emergencyContactPhone);

    return ResolvedParentContact(
      parentId: primaryLink?.parentId,
      parentName: primaryLink?.parentName ??
          student.emergencyContactName ??
          'Orang Tua / Wali',
      phone: fallbackPhone,
      hasPhone: fallbackPhone != null,
      receiveWhatsApp: primaryLink?.receiveWhatsApp ?? true,
      source: fallbackPhone != null ? 'emergency_contact' : 'none',
    );
  }

  static String? buildWhatsAppUrl(String? phone, [String message = '']) {
    final normalized = normalizePhone(phone);
    if (normalized == null) return null;
    final text = message.trim();
    if (text.isEmpty) return 'https://wa.me/$normalized';
    return 'https://wa.me/$normalized?text=${Uri.encodeComponent(text)}';
  }
}
