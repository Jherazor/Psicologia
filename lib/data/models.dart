import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/entities.dart';

export '../domain/entities.dart';

Therapist therapistFromJson(Map<String, dynamic> j, String id) => Therapist(
      id: id,
      name: (j['name'] ?? '') as String,
      campus: (j['campus'] ?? '') as String,
      specialties: (j['specialties'] as List?)?.cast<String>() ?? const [],
      photoUrl: j['photoUrl'] as String?,
      availability: (j['availability'] as List?)?.cast<String>() ?? const [],
    );

Map<String, dynamic> therapistToJson(Therapist t) => {
      'name': t.name,
      'campus': t.campus,
      'specialties': t.specialties,
      'photoUrl': t.photoUrl,
      if (t.availability.isNotEmpty) 'availability': t.availability,
    };

Appointment appointmentFromJson(Map<String, dynamic> j, String id) {
  final start = j['startAt'];
  final end = j['endAt'];
  return Appointment(
    id: id,
    userId: (j['userId'] ?? '') as String,
    therapistId: (j['therapistId'] ?? '') as String,
    campus: (j['campus'] ?? '') as String,
    startAt: start is Timestamp ? start.toDate() : DateTime.now(),
    endAt: end is Timestamp ? end.toDate() : DateTime.now(),
    status: _statusFrom(j['status'] as String?),
    therapistName: j['therapistName'] as String?,
  );
}

Map<String, dynamic> appointmentToJson(Appointment a) => {
      'userId': a.userId,
      'therapistId': a.therapistId,
      'campus': a.campus,
      'startAt': Timestamp.fromDate(a.startAt),
      'endAt': Timestamp.fromDate(a.endAt),
      'status': a.status.name,
      if (a.therapistName != null) 'therapistName': a.therapistName,
      'updatedAt': FieldValue.serverTimestamp(),
    };

ApptStatus _statusFrom(String? s) => ApptStatus.values.firstWhere(
      (e) => e.name == (s ?? ''),
      orElse: () => ApptStatus.requested,
    );

UserProfile userProfileFromJson(Map<String, dynamic> j, String uid) {
  final created = j['createdAt'];
  final updated = j['updatedAt'];
  return UserProfile(
    uid: uid,
    email: (j['email'] ?? '') as String,
    displayName: (j['displayName'] ?? '') as String,
    photoUrl: j['photoUrl'] as String?,
    telefono: j['telefono'] as String?,
    carrera: j['carrera'] as String?,
    semestre: j['semestre'] as String?,
    campus: j['campus'] as String?,
    codigoEstudiante: j['codigoEstudiante'] as String?,
    notifCitas: (j['notifCitas'] as bool?) ?? true,
    notifEmail: (j['notifEmail'] as bool?) ?? true,
    idioma: (j['idioma'] ?? 'es') as String,
    createdAt: created is Timestamp ? created.toDate() : null,
    updatedAt: updated is Timestamp ? updated.toDate() : null,
  );
}

Map<String, dynamic> userProfileToJson(UserProfile u) => {
      'email': u.email,
      'displayName': u.displayName,
      if (u.photoUrl != null) 'photoUrl': u.photoUrl,
      if (u.telefono != null) 'telefono': u.telefono,
      if (u.carrera != null) 'carrera': u.carrera,
      if (u.semestre != null) 'semestre': u.semestre,
      if (u.campus != null) 'campus': u.campus,
      if (u.codigoEstudiante != null) 'codigoEstudiante': u.codigoEstudiante,
      'notifCitas': u.notifCitas,
      'notifEmail': u.notifEmail,
      'idioma': u.idioma,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
