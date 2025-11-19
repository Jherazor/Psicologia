import 'entities.dart';

abstract class TherapistRepository {
  Stream<List<Therapist>> streamAll();
  Future<Therapist?> getById(String id);
}

abstract class AppointmentRepository {
  Stream<List<Appointment>> streamUpcoming({int limit = 5});
  Stream<List<Appointment>> streamByStatus(String filter);
  Future<Appointment?> getById(String id);
  Future<String> create({
    required String therapistId,
    required String campus,
    required DateTime startAt,
    required DateTime endAt,
  });
  Future<void> updateStatus(String id, ApptStatus status);
  Future<void> delete(String id);
}
