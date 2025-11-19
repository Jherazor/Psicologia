import 'package:cloud_firestore/cloud_firestore.dart';
import 'models.dart';

final db = FirebaseFirestore.instance;

final therapistsRef = db
    .collection('therapists')
    .withConverter<Therapist>(
      fromFirestore: (snap, _) {
        final data = snap.data();
        if (data == null) {
          throw StateError('therapists/${snap.id} sin datos');
        }
        return therapistFromJson(data, snap.id);
      },
      toFirestore: (t, _) => therapistToJson(t),
    );

final apptsRef = db
    .collection('appointments') // colección en la raíz
    .withConverter<Appointment>(
      fromFirestore: (snap, _) {
        final data = snap.data();
        if (data == null) {
          throw StateError('appointments/${snap.id} sin datos');
        }
        return appointmentFromJson(data, snap.id);
      },
      toFirestore: (a, _) => appointmentToJson(a),
    );

final usersRef = db
    .collection('users')
    .withConverter<UserProfile>(
      fromFirestore: (snap, _) {
        final data = snap.data();
        if (data == null) {
          throw StateError('users/${snap.id} sin datos');
        }
        return userProfileFromJson(data, snap.id);
      },
      toFirestore: (u, _) => userProfileToJson(u),
    );
