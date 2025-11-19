import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities.dart';
import '../../domain/repositories.dart';
import '../../data/repositories.dart';

class HomeController extends GetxController {
  final AppointmentRepository _appointments;

  HomeController(this._appointments);

  final greetingName = RxnString();

  final appointments = <Appointment>[].obs;
  final loading = false.obs;
  final error = RxnString();

  final searchCtrl = TextEditingController();

  StreamSubscription<List<Appointment>>? _apptSub;

  @override
  void onInit() {
    super.onInit();
    _initGreeting();
    _subscribeAppointments();
  }

  Future<void> _initGreeting() async {
    final user = FirebaseAuth.instance.currentUser;
    String? baseName;
    if (user != null && !user.isAnonymous) {
      final name = user.displayName?.trim();
      if (name != null && name.isNotEmpty) {
        baseName = name;
      }
    }
    greetingName.value = baseName;

    try {
      final profile = await UserProfileRepo().getCurrent();
      if (profile == null) return;
      final name = profile.displayName.trim();
      if (name.isNotEmpty) {
        greetingName.value = name;
      }
    } catch (_) {
      // Si falla, mantenemos el nombre base
    }
  }

  void _subscribeAppointments() {
    _apptSub?.cancel();
    loading.value = true;
    error.value = null;

    _apptSub = _appointments.streamUpcoming(limit: 4).listen(
      (items) {
        appointments.assignAll(items);
        loading.value = false;
      },
      onError: (e) {
        error.value = e.toString();
        loading.value = false;
      },
    );
  }

  @override
  void onClose() {
    _apptSub?.cancel();
    searchCtrl.dispose();
    super.onClose();
  }
}
