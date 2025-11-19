class Therapist {
  final String id;
  final String name;
  final String campus;
  final List<String> specialties;
  final String? photoUrl;
  final List<String> availability; // slots de disponibilidad habituales

  Therapist({
    required this.id,
    required this.name,
    required this.campus,
    this.specialties = const [],
    this.photoUrl,
    this.availability = const [],
  });
}

enum ApptStatus { requested, confirmed, completed, cancelled }

class Appointment {
  final String id;
  final String userId;
  final String therapistId;
  final String campus;
  final DateTime startAt;
  final DateTime endAt;
  final ApptStatus status;
  final String? therapistName;

  Appointment({
    required this.id,
    required this.userId,
    required this.therapistId,
    required this.campus,
    required this.startAt,
    required this.endAt,
    required this.status,
    this.therapistName,
  });
}

class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String? telefono;
  final String? carrera;
  final String? semestre;
  final String? campus;
  final String? codigoEstudiante;
  final bool notifCitas;
  final bool notifEmail;
  final String idioma;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.telefono,
    this.carrera,
    this.semestre,
    this.campus,
    this.codigoEstudiante,
    this.notifCitas = true,
    this.notifEmail = true,
    this.idioma = 'es',
    this.createdAt,
    this.updatedAt,
  });
}
