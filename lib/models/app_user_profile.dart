class AppUserProfile {
  final String uid;
  final String? email;

  final String role; // admin | gestor | guarnicao
  final bool ativo;

  final String? nomeGuerra;
  final String? numeroOrdem;

  /// Build do app que o usuário usou por último (ex.: 2 para 1.0.1+2).
  final int versaoApp;

  const AppUserProfile({
    required this.uid,
    required this.role,
    required this.ativo,
    this.email,
    this.nomeGuerra,
    this.numeroOrdem,
    this.versaoApp = 0,
  });

  bool get isAdmin => role == 'admin';
  bool get isGestor => role == 'gestor';
  bool get isGuarnicao => role == 'guarnicao';

  static String normalizeRole(String? r) {
    final v = (r ?? '').toLowerCase().trim();
    if (v == 'admin') return 'admin';
    if (v == 'gestor') return 'gestor';
    return 'guarnicao';
  }

  factory AppUserProfile.fromMap(String uid, Map<String, dynamic> map) {
    return AppUserProfile(
      uid: uid,
      email: map['email'] as String?,
      role: normalizeRole(map['role'] as String?),
      ativo: (map['ativo'] == true),
      nomeGuerra: map['nomeGuerra'] as String?,
      numeroOrdem: map['numeroOrdem'] as String?,
      versaoApp: (map['versaoApp'] as num?)?.toInt() ?? 0,
    );
  }
}
