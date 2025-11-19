# Arquitectura de la app de Psicología

Este documento describe la arquitectura de la app, basada en **arquitectura hexagonal** (puertos y adaptadores) y **GetX** para gestión de estado y navegación.

La idea principal es:

- **domain/** define el *núcleo del negocio*: entidades y contratos (interfaces de repositorio).
- **data/** implementa esos contratos usando Firestore / Firebase Auth.
- **presentation/** contiene UI (vistas Flutter) y controladores GetX que coordinan la lógica de presentación.
- **di.dart** orquesta la inyección de dependencias, conectando `domain`, `data` y `presentation`.

---

## Estructura de carpetas

- **lib/domain/**
  - `entities.dart`: modelos de dominio (por ejemplo `Appointment`, `Therapist`, etc.).
  - `repositories.dart`: interfaces de repositorios, por ejemplo:
    - `AppointmentRepository`
    - `TherapistRepository`

- **lib/data/**
  - `models.dart`: modelos de datos que se serializan contra Firestore (pueden re-exportar los de dominio si coincide el modelo).
  - `repositories.dart`: implementaciones concretas de los repositorios de `domain`, p. ej.:
    - `FirestoreAppointmentRepository` implementa `AppointmentRepository`.
    - `FirestoreTherapistRepository` implementa `TherapistRepository`.

- **lib/presentation/**
  - `controllers/`: controladores GetX para cada vista de la app.
    - `home_controller.dart`
    - `appointments_controller.dart`
    - `profile_controller.dart`
  - `views/`: pantallas y widgets de UI.
    - `home/home_view.dart`
    - `appointments/appointments_view.dart`
    - `profile/profile_view.dart`
  - `app_shell.dart`: contenedor principal con bottom navigation.

- **lib/di.dart**
  - Registro de repositorios e inyección de controladores con `Get.put` / `Get.lazyPut`.

---

## Flujo de dependencias (hexagonal)

La dependencia siempre va **desde afuera hacia adentro** hacia el dominio, nunca al revés.

- `domain/` **no depende** de `data/` ni de `presentation/`.
- `data/` **depende de** `domain/` para implementar interfaces.
- `presentation/` **depende de** `domain/` (a través de interfaces) y de `data/` sólo indirectamente, vía DI.
- `di.dart` crea las instancias concretas de `data/` y las pasa a los controladores de `presentation/` usando las interfaces de `domain/`.

Esquema simplificado:

```text
UI (views) -> Controllers (GetX) -> Repositorios (interfaces domain/) -> Implementaciones (data/) -> Firestore / Firebase
```

Los controladores sólo conocen las **interfaces** del dominio (`AppointmentRepository`, `TherapistRepository`), no las clases concretas de Firestore.

---

## GetX en la app

### Controladores

Cada pantalla principal tiene un controlador GetX en `lib/presentation/controllers`.

Ejemplos:

- `HomeController`
  - Expone el nombre de usuario y una lista/stream de próximas citas.
  - Maneja el texto de búsqueda de citas.

- `AppointmentsController`
  - Maneja el filtro actual (`all`, `requested`, `confirmed`, `completed`, `cancelled`, `future`, `past`).
  - Escucha el stream de citas desde `AppointmentRepository`.
  - Aplica filtros por estado y por fecha en memoria (para `future` y `past`).
  - Administra el mapa de terapeutas por id (`therapistsById`).
  - Expone estado de carga (`loading`) y errores (`error`).
  - Implementa `deleteAppointment` para eliminar una cita.

- `ProfileController`
  - Orquesta los datos del usuario (Firebase Auth) y del perfil (Firestore).
  - Expone estadísticas de citas y próxima cita.
  - Centraliza la actualización del perfil y nombre para que la vista no tenga lógica de negocio.

### Vistas

Las vistas (por ejemplo `home_view.dart`, `appointments_view.dart`, `profile_view.dart`) son **StatelessWidget** que consumen los controladores vía GetX:

- Obtienen el controlador con `Get.find<NombreController>()`.
- Usan `Obx` para observar variables reactivas (`Rx`, `Rxn`).
- No contienen lógica de negocio, sólo coordinan UI y acciones del usuario.

Ejemplo de patrón típico en UI:

```dart
final controller = Get.find<AppointmentsController>();

Obx(() {
  if (controller.loading.value) {
    return const CircularProgressIndicator();
  }

  final items = controller.appointments;
  // Renderizar lista de citas
});
```

---

## Inyección de dependencias (di.dart)

En `lib/di.dart` se realiza la configuración global de dependencias usando GetX:

- Se crean instancias concretas de repositorios de `data/` y se registran como implementaciones de las interfaces de `domain/`.
- Se crean y registran los controladores, inyectándoles los repositorios necesarios.

Ejemplo conceptual (la implementación concreta puede variar):

```dart
void setupDependencies() {
  // Repositorios
  Get.put<AppointmentRepository>(FirestoreAppointmentRepository());
  Get.put<TherapistRepository>(FirestoreTherapistRepository());

  // Controladores
  Get.put(HomeController(Get.find<AppointmentRepository>()));
  Get.put(AppointmentsController(
    Get.find<AppointmentRepository>(),
    Get.find<TherapistRepository>(),
  ));
  Get.put(ProfileController(
    Get.find<AppointmentRepository>(),
    // otros repos necesarios
  ));
}
```

Esta configuración suele llamarse desde `main.dart` antes de correr la app.

---

## Caso de uso: pantalla "Mis Citas"

### 1. Vista

Archivo: `lib/presentation/views/appointments/appointments_view.dart`.

Responsabilidades:

- Mostrar AppBar "Mis Citas".
- Mostrar filtros como chips:
  - `Todas`, `Solicitadas`, `Confirmadas`, `Completadas`, `Canceladas`.
  - Filtros por fecha: `Próximas` y `Pasadas`.
- Mostrar lista de tarjetas de cita (`_AppointmentCard`).
- Permitir crear nueva cita (FAB y botón en empty state).
- Permitir eliminar cita con confirmación.

La vista no sabe cómo se obtienen las citas; sólo observa el controlador.

### 2. Controlador

Archivo: `lib/presentation/controllers/appointments_controller.dart`.

Responsabilidades:

- Suscribirse a `AppointmentRepository.streamByStatus(...)` usando el filtro actual.
- Convertir filtros `future` y `past` en una consulta general (`all`) y luego filtrar por:
  - `future`: citas con `startAt` en el futuro.
  - `past`: citas con `startAt` en el pasado.
- Mantener un mapa de terapeutas (`therapistsById`) consumiendo `TherapistRepository.streamAll()`.
- Exponer:
  - `appointments` (lista observable).
  - `loading` y `error`.
- Permitir `deleteAppointment(id)` delegando en `AppointmentRepository.delete(id)`.

### 3. Repositorios

Archivo principal: `lib/data/repositories.dart`.

- `FirestoreAppointmentRepository`
  - Implementa `AppointmentRepository`.
  - Se conecta a Firestore para leer/escribir citas.
  - Implementa `streamByStatus(String status)` y `delete(String id)`.

- `FirestoreTherapistRepository`
  - Implementa `TherapistRepository`.
  - Se conecta a Firestore para leer datos de terapeutas.

---

## Caso de uso: pantalla "Inicio" (Home)

### Vista (`home_view.dart`)

- Muestra saludo personalizado (`"Hola, {nombre}"`).
- Muestra subtítulo fijo en español: `"Agenda, confirma y haz seguimiento a tus citas"`.
- Contiene buscador de citas.
- Muestra atajos rápidos y sección de próximas citas.

### Controlador (`home_controller.dart`)

- Obtiene el `displayName` del perfil/usuario para el saludo.
- Expone stream/lista de próximas citas para la sección "Próximas".
- Implementa la lógica de búsqueda delegando en el repositorio.

---

## Caso de uso: pantalla "Perfil"

### Vista (`profile_view.dart`)

- Muestra datos del usuario (nombre, correo, etc.).
- Muestra detalles de perfil guardados en Firestore.
- Muestra estadísticas de citas y próxima cita.
- Permite editar información del perfil.

### Controlador (`profile_controller.dart`)

- Centraliza todos los datos necesarios para el perfil.
- Se conecta a repositorios del dominio para leer/escribir perfil y citas.
- Expone `Rx`/`Rxn` con datos listos para que la vista simplemente los muestre.

---

## Idioma y textos

La app está actualmente pensada para **UI sólo en español**:

- Se eliminó el cambio dinámico de idioma.
- Los textos de navegación y de pantallas (`Inicio`, `Mis citas`, `Perfil`, etc.) son strings fijos en español.

Si en el futuro se quiere volver a soportar multi-idioma, se recomienda:

- Introducir un sistema de localización (`intl`, `flutter_localizations`, o similar).
- Mantener la lógica de negocio intacta en controladores y sólo cambiar los textos en UI.

---

## Resumen

- La app sigue una **arquitectura hexagonal** donde el dominio es independiente de frameworks.
- GetX se usa para:
  - Gestionar estado reactivo (`Rx`, `Obx`).
  - Inyectar dependencias (`Get.put`, `Get.find`).
- Las vistas son simples, reactivas, y delegan toda la lógica de negocio a los controladores.
- Los repositorios concretos de Firestore están aislados en `data/` y sólo se exponen al resto de la app a través de interfaces de `domain/`.
