import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/saved_trip_model.dart';

class TripRepository {
  TripRepository._();
  static final TripRepository instance = TripRepository._();

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _tripsRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('No authenticated user.');
    return _db.collection('users').doc(uid).collection('trips');
  }

  Stream<List<SavedTrip>> watchTrips() {
    return _tripsRef
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(SavedTrip.fromFirestore).toList());
  }

  Future<List<SavedTrip>> fetchTrips() async {
    final snap = await _tripsRef.orderBy('savedAt', descending: true).get();
    return snap.docs.map(SavedTrip.fromFirestore).toList();
  }

  Future<SavedTrip> addTrip(SavedTrip trip) async {
    final existing = await _tripsRef
        .where('name', isEqualTo: trip.name)
        .where('startDate', isEqualTo: Timestamp.fromDate(trip.startDate))
        .where('endDate', isEqualTo: Timestamp.fromDate(trip.endDate))
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      return SavedTrip.fromFirestore(existing.docs.first);
    }

    final docRef = await _tripsRef.add(trip.toFirestore());
    trip.firestoreId = docRef.id;
    return trip;
  }

  Future<void> renameTrip(SavedTrip trip, String newName) async {
    if (trip.firestoreId == null) return;
    await _tripsRef.doc(trip.firestoreId).update({'name': newName});
    trip.name = newName;
  }

  Future<void> deleteTrip(SavedTrip trip) async {
    if (trip.firestoreId == null) return;
    await _tripsRef.doc(trip.firestoreId).delete();
  }

  /// Append an activity to a specific day in a saved trip
  Future<void> addActivityToDay(
      SavedTrip trip, int dayNumber, String activity) async {
    if (trip.firestoreId == null) return;
    final idx = trip.itinerary.indexWhere((d) => d.dayNumber == dayNumber);
    if (idx == -1) return;
    trip.itinerary[idx].activities.add(activity);
    await _tripsRef.doc(trip.firestoreId).update({
      'itinerary': trip.itinerary
          .map((d) => {
                'dayNumber': d.dayNumber,
                'destination': d.destination,
                'activities': d.activities,
                'image': d.image ?? '',
              })
          .toList(),
    });
  }
}