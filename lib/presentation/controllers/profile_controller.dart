import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../domain/entities.dart';
import '../../domain/repositories.dart';
import '../../data/repositories.dart';

class ProfileController extends GetxController {
  final AppointmentRepository _appointments;
  final UserProfileRepo _profileRepo;

  ProfileController(this._appointments, this._profileRepo);

  final user = Rxn<User>();
  final profile = Rxn<UserProfile>();
  final loadingProfile = false.obs;
  final profileError = RxnString();

  final upcomingCount = 0.obs;
  final completedCount = 0.obs;
  final pendingCount = 0.obs;

  final nextAppointment = Rxn<Appointment>();

  StreamSubscription<List<Appointment>>? _apptSub;

  @override
  void onInit() {
    super.onInit();
    user.value = FirebaseAuth.instance.currentUser;
    _loadProfile();
    _subscribeAppointments();
  }

  Future<void> _loadProfile() async {
    final u = user.value;
    if (u == null || u.isAnonymous) {
      profile.value = null;
      loadingProfile.value = false;
      profileError.value = null;
      return;
    }
    loadingProfile.value = true;
    profileError.value = null;
    try {
      final p = await _profileRepo.getCurrent();
      profile.value = p;
    } catch (e) {
      profileError.value = 'Error cargando perfil: $e';
    } finally {
      loadingProfile.value = false;
    }
  }

  void _subscribeAppointments() {
    _apptSub?.cancel();
    _apptSub = _appointments.streamByStatus('all').listen((items) {
      final now = DateTime.now();

      final upcoming = items.where((a) {
        return a.startAt.isAfter(now) &&
            (a.status == ApptStatus.requested || a.status == ApptStatus.confirmed);
      }).length;

      final completed =
          items.where((a) => a.status == ApptStatus.completed).length;

      final pending =
          items.where((a) => a.status == ApptStatus.requested).length;

      upcomingCount.value = upcoming;
      completedCount.value = completed;
      pendingCount.value = pending;

      final futureAppts = items.where((a) => a.startAt.isAfter(now)).toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));
      nextAppointment.value = futureAppts.isNotEmpty ? futureAppts.first : null;
    });
  }

  Future<void> saveProfile(UserProfile updated) async {
    await _profileRepo.saveCurrent(updated);
    profile.value = updated;
    profileError.value = null;
  }

  Future<void> updateDisplayName(String newName) async {
    final auth = FirebaseAuth.instance;
    final u = auth.currentUser;
    if (u == null) return;
    await u.updateDisplayName(newName);
    await u.reload();
    user.value = auth.currentUser;
  }

  @override
  void onClose() {
    _apptSub?.cancel();
    super.onClose();
  }
}
