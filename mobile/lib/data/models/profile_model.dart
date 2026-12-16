/// Model baris tabel `public.profiles`.
class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    required this.role,
    this.nip,
    this.unit,
    this.avatarUrl,
    required this.isActive,
  });

  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String role;
  final String? nip;
  final String? unit;
  final String? avatarUrl;
  final bool isActive;

  bool get isTeacher => role == 'tim_kelas';
  bool get isParent => role == 'orang_tua';

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      role: (json['role'] ?? 'orang_tua').toString(),
      nip: json['nip']?.toString(),
      unit: json['unit']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      isActive: json['is_active'] == true,
    );
  }
}
