// =============================
// lib/shared/fake_data.dart
// =============================
// Mock muy simple para poder navegar las vistas.
import 'dart:math';

class FakeDB {
  static final _rng = Random();
  static final _therapists = <Therapist>[
    Therapist(id: 't1', name: 'Dra. Gómez', campus: 'Norte'),
    Therapist(id: 't2', name: 'Dr. Pérez', campus: 'Centro'),
    Therapist(id: 't3', name: 'Dra. Ruiz', campus: 'Sur'),
  ];

  static final _appointments = <Appointment>[];

  static User currentUser() => const User(
    uid: 'u1',
    name: 'Estudiante Demo',
    email: 'demo@unilibre.edu.co',
  );

  static List<Therapist> therapists() => List.unmodifiable(_therapists);

  static List<Appointment> appointmentsForCurrentUser({String filter = 'all'}) {
    final list =
        _appointments.where((a) => a.patientId == currentUser().uid).toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
    if (filter == 'all') return list;
    return list.where((a) => a.status == filter).toList();
  }

  static List<Appointment> nextAppointmentsForCurrentUser({int limit = 3}) {
    final now = DateTime.now();
    final list = appointmentsForCurrentUser()
        .where((a) => a.startAt.isAfter(now))
        .take(limit)
        .toList();
    return list;
  }

  static bool createAppointment({
    required String therapistId,
    required DateTime date,
    required dynamic start,
    required dynamic end,
  }) {
    // start/end pueden venir como TimeOfDay; convertir a DateTime del mismo día.
    DateTime toDT(dynamic t) {
      if (t is DateTime) return t;
      final h = t.hour as int;
      final m = t.minute as int;
      return DateTime(date.year, date.month, date.day, h, m);
    }

    final startAt = toDT(start);
    final endAt = toDT(end);

    // Validación simple: no solapar con otra del mismo terapeuta.
    final hasConflict = _appointments.any(
      (a) =>
          a.therapistId == therapistId &&
          a.startAt.isBefore(endAt) &&
          startAt.isBefore(a.endAt),
    );
    if (hasConflict) return false;

    final therapist = _therapists.firstWhere((t) => t.id == therapistId);

    _appointments.add(
      Appointment(
        id: 'a${_rng.nextInt(999999)}',
        patientId: currentUser().uid,
        therapistId: therapistId,
        therapistName: therapist.name,
        campus: therapist.campus,
        startAt: startAt,
        endAt: endAt,
        status: 'requested',
      ),
    );
    return true;
  }

  static Appointment? getAppointment(String id) => _appointments
      .cast<Appointment?>()
      .firstWhere((a) => a!.id == id, orElse: () => null);

  static void updateStatus(String id, String newStatus) {
    final idx = _appointments.indexWhere((a) => a.id == id);
    if (idx != -1) {
      _appointments[idx] = _appointments[idx].copyWith(status: newStatus);
    }
  }
}

class User {
  final String uid;
  final String name;
  final String email;
  const User({required this.uid, required this.name, required this.email});
}

class Therapist {
  final String id;
  final String name;
  final String campus;
  const Therapist({required this.id, required this.name, required this.campus});
}

class Appointment {
  final String id;
  final String patientId;
  final String therapistId;
  final String therapistName;
  final String campus;
  final DateTime startAt;
  final DateTime endAt;
  final String status; // requested | confirmed | completed | cancelled

  Appointment({
    required this.id,
    required this.patientId,
    required this.therapistId,
    required this.therapistName,
    required this.campus,
    required this.startAt,
    required this.endAt,
    required this.status,
  });

  Appointment copyWith({String? status}) => Appointment(
    id: id,
    patientId: patientId,
    therapistId: therapistId,
    therapistName: therapistName,
    campus: campus,
    startAt: startAt,
    endAt: endAt,
    status: status ?? this.status,
  );

  String get dateLabel =>
      '${startAt.year}-${startAt.month.toString().padLeft(2, '0')}-${startAt.day.toString().padLeft(2, '0')}';
  String get startLabel =>
      '${startAt.hour.toString().padLeft(2, '0')}:${startAt.minute.toString().padLeft(2, '0')}';
  String get endLabel =>
      '${endAt.hour.toString().padLeft(2, '0')}:${endAt.minute.toString().padLeft(2, '0')}';
}
