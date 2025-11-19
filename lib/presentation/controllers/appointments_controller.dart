import 'dart:async';

import 'package:get/get.dart';

import '../../domain/entities.dart';
import '../../domain/repositories.dart';

class AppointmentsController extends GetxController {
  final AppointmentRepository _appointments;
  final TherapistRepository _therapists;

  AppointmentsController(this._appointments, this._therapists);

  final filter = 'all'.obs;
  final appointments = <Appointment>[].obs;
  final therapistsById = <String, Therapist>{}.obs;
  final loading = false.obs;
  final error = RxnString();

  StreamSubscription<List<Appointment>>? _apptSub;
  StreamSubscription<List<Therapist>>? _therSub;

  @override
  void onInit() {
    super.onInit();
    _subscribeTherapists();
    _subscribeAppointments();
  }

  void setFilter(String value) {
    if (filter.value == value) return;
    filter.value = value;
    _subscribeAppointments();
  }

  void _subscribeAppointments() {
    _apptSub?.cancel();
    loading.value = true;
    error.value = null;
    final statusKey =
        (filter.value == 'future' || filter.value == 'past') ? 'all' : filter.value;
    _apptSub = _appointments.streamByStatus(statusKey).listen(
      (items) {
        final now = DateTime.now();
        List<Appointment> filtered = items;
        if (filter.value == 'future') {
          filtered = items.where((a) => a.startAt.isAfter(now)).toList();
        } else if (filter.value == 'past') {
          filtered = items.where((a) => a.startAt.isBefore(now)).toList();
        }
        appointments.assignAll(filtered);
        loading.value = false;
      },
      onError: (e) {
        error.value = e.toString();
        loading.value = false;
      },
    );
  }

  void _subscribeTherapists() {
    _therSub?.cancel();
    _therSub = _therapists.streamAll().listen(
      (items) {
        therapistsById.assignAll({for (final t in items) t.id: t});
      },
      onError: (_) {
        // Podríamos guardar un error aparte si queremos mostrarlo.
      },
    );
  }

  Future<void> deleteAppointment(String id) async {
    try {
      await _appointments.delete(id);
    } catch (e) {
      // Guardamos un mensaje genérico; el UI ya tiene un banner de error.
      error.value = 'Error al eliminar la cita.';
    }
  }

  @override
  void onClose() {
    _apptSub?.cancel();
    _therSub?.cancel();
    super.onClose();
  }
}
