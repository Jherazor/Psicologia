import 'package:get/get.dart';

import 'data/repositories.dart';
import 'domain/repositories.dart';
import 'presentation/controllers/appointments_controller.dart';
import 'presentation/controllers/home_controller.dart';
import 'presentation/controllers/profile_controller.dart';

void setupDependencies() {
  // Repositorios hexagonales (puertos -> adaptadores Firestore)
  Get.lazyPut<AppointmentRepository>(() => AppointmentRepo(), fenix: true);
  Get.lazyPut<TherapistRepository>(() => TherapistRepo(), fenix: true);

  // Controladores GetX
  Get.lazyPut<AppointmentsController>(
    () => AppointmentsController(
      Get.find<AppointmentRepository>(),
      Get.find<TherapistRepository>(),
    ),
    fenix: true,
  );

  Get.lazyPut<HomeController>(
    () => HomeController(
      Get.find<AppointmentRepository>(),
    ),
    fenix: true,
  );

  Get.lazyPut<ProfileController>(
    () => ProfileController(
      Get.find<AppointmentRepository>(),
      UserProfileRepo(),
    ),
    fenix: true,
  );
}
