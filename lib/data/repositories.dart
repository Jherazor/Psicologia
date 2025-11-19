
// lib/data/repositories.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firestore_refs.dart';
import 'models.dart';
import '../domain/repositories.dart';

class TherapistRepo implements TherapistRepository {
  /// Devuelve todos los terapeutas ordenados por nombre.
  @override
  Stream<List<Therapist>> streamAll() => therapistsRef
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());

  /// Obtiene un terapeuta por id (o null si no existe).
  @override
  Future<Therapist?> getById(String id) async {
    final doc = await therapistsRef.doc(id).get();
    return doc.data();
  }
}

class AppointmentRepo implements AppointmentRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final u = _auth.currentUser;
    if (u == null) {
      throw StateError('No existe usuario autenticado (currentUser == null).');
    }
    return u.uid;
  }

  /// Próximas citas del usuario actual SIN índices compuestos.
  /// Consulta simple por `userId` y el resto (orden, filtro por fecha y límite)
  /// se hace en cliente para evitar `FAILED_PRECONDITION: The query requires an index`.
  @override
  Stream<List<Appointment>> streamUpcoming({int limit = 5}) {
    final uid = _uid;
    return apptsRef
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList())
        .map((list) {
          final now = DateTime.now();
          list.sort((a, b) => a.startAt.compareTo(b.startAt));
          return list.where((a) => a.startAt.isAfter(now)).take(limit).toList();
        });
  }

  /// Listado por estado SIN `orderBy` en Firestore (ordenamos en cliente).
  @override
  Stream<List<Appointment>> streamByStatus(String filter) {
    final uid = _uid;
    Query<Appointment> q = apptsRef.where('userId', isEqualTo: uid);
    if (filter != 'all') {
      q = q.where('status', isEqualTo: filter);
    }
    return q.snapshots().map((s) {
      final items = s.docs.map((d) => d.data()).toList();
      items.sort((a, b) => a.startAt.compareTo(b.startAt));
      return items;
    });
  }

  /// Obtiene una cita por id.
  @override
  Future<Appointment?> getById(String id) async {
    final doc = await apptsRef.doc(id).get();
    return doc.data();
  }

  /// Crea una cita escribiendo directamente el documento en raíz `/appointments`.
  /// Denormaliza `therapistName` (si se puede) y añade marcas de tiempo.
  @override
  Future<String> create({
    required String therapistId,
    required String campus,
    required DateTime startAt,
    required DateTime endAt,
  }) async {
    final uid = _uid;
    final doc = apptsRef.doc();

    try {
      // Denormalizar nombre del terapeuta (si falla, continuamos igual).
      String therapistName = '';
      try {
        final t = await therapistsRef.doc(therapistId).get();
        therapistName = t.data()?.name ?? '';
      } catch (_) {}

      // 1) Escribir modelo base con converter.
      await doc.set(
        Appointment(
          id: doc.id,
          userId: uid,
          therapistId: therapistId,
          campus: campus,
          startAt: startAt,
          endAt: endAt,
          status: ApptStatus.requested,
        ),
      );

      // 2) Campos extra no modelados.
      await doc.update(<String, dynamic>{
        'therapistName': therapistName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // ignore: avoid_print
      print('[repositories.create] appointment ${doc.id} OK');
      return doc.id;
    } on FirebaseException catch (e) {
      // ignore: avoid_print
      print(
        '[repositories.create] FirebaseException: ${e.code} -> ${e.message}',
      );
      rethrow;
    } catch (e) {
      // ignore: avoid_print
      print('[repositories.create] Unknown error: $e');
      rethrow;
    }
  }

  /// Actualiza el estado de una cita.
  @override
  Future<void> updateStatus(String id, ApptStatus status) {
    return apptsRef.doc(id).update(<String, dynamic>{
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }


  @override
  Future<void> delete(String id) async {
    final a = await getById(id);
    if (a == null) return;
    if (a.userId != _uid) {
      throw StateError('No puedes eliminar citas de otro usuario.');
    }
    await apptsRef.doc(id).delete();
  }
}

class UserProfileRepo {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final u = _auth.currentUser;
    if (u == null || u.isAnonymous) {
      throw StateError('No hay usuario autenticado para perfil (o es invitado).');
    }
    return u.uid;
  }

  Future<UserProfile?> getCurrent() async {
    final u = _auth.currentUser;
    if (u == null || u.isAnonymous) return null;
    final doc = await usersRef.doc(u.uid).get();
    return doc.data();
  }

  Future<void> saveCurrent(UserProfile profile) async {
    final uid = _uid;
    await usersRef.doc(uid).set(profile);
  }
}
