import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/saved_trip_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;

  // ── User Profile ───────────────────────────────────────────────────────────

  Future<void> createUserProfile(User user) async {
    final docRef = _db.collection('users').doc(user.uid);
    final doc = await docRef.get();

    // Save FCM token for push notifications
    String? fcmToken;
    try {
      fcmToken = await FirebaseMessaging.instance.getToken();
    } catch (_) {}

    if (!doc.exists) {
      await docRef.set({
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'photoUrl': user.photoURL ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'tripCount': 0,
        'placesCount': 0,
        'fcmToken': fcmToken ?? '',
        'notificationsEnabled': true,
      });
    } else {
      final updates = <String, dynamic>{};
      if (user.photoURL != null && user.photoURL!.isNotEmpty) {
        updates['photoUrl'] = user.photoURL;
      }
      if (user.displayName != null &&
          user.displayName!.isNotEmpty &&
          ((doc.data()?['name'] as String?) ?? '').isEmpty) {
        updates['name'] = user.displayName;
      }
      if (fcmToken != null) updates['fcmToken'] = fcmToken;
      if (updates.isNotEmpty) await docRef.update(updates);
    }
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    if (_uid == null) return null;
    final doc = await _db.collection('users').doc(_uid).get();
    if (!doc.exists) return null;
    final data = Map<String, dynamic>.from(doc.data()!);
    _mergeAuthData(data);
    return data;
  }

  Stream<Map<String, dynamic>?> watchUserProfile() {
    if (_uid == null) return const Stream.empty();
    return _db.collection('users').doc(_uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      final data = Map<String, dynamic>.from(doc.data()!);
      _mergeAuthData(data);
      return data;
    });
  }

  void _mergeAuthData(Map<String, dynamic> data) {
    final u = _auth.currentUser;
    if (u == null) return;
    if ((u.displayName ?? '').isNotEmpty) data['name'] = u.displayName;
    data['email'] = u.email ?? data['email'] ?? '';
    if ((u.photoURL ?? '').isNotEmpty) data['photoUrl'] = u.photoURL;
  }

  Future<void> updateUserName(String name) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).update({'name': name});
    await _auth.currentUser?.updateDisplayName(name);
  }

  Future<void> updateNotificationPref(bool enabled) async {
    if (_uid == null) return;
    await _db
        .collection('users')
        .doc(_uid)
        .update({'notificationsEnabled': enabled});
  }

  // ── Trips ──────────────────────────────────────────────────────────────────

  Future<void> saveTrip(SavedTrip trip) async {
    if (_uid == null) return;
    await _db.collection('trips').add({
      'userId': _uid,
      'name': trip.name,
      'destinations': trip.destinations,
      'startDate': Timestamp.fromDate(trip.startDate),
      'endDate': Timestamp.fromDate(trip.endDate),
      'savedAt': FieldValue.serverTimestamp(),
      'budget': trip.budget,
      'travelStyle': trip.travelStyle,
      'itinerary': trip.itinerary
          .map((day) => {
                'dayNumber': day.dayNumber,
                'destination': day.destination,
                'activities': day.activities,
                'image': day.image ?? '',
              })
          .toList(),
    });
    await _db
        .collection('users')
        .doc(_uid)
        .update({'tripCount': FieldValue.increment(1)});
  }

  Stream<List<Map<String, dynamic>>> getTripsStream() {
    if (_uid == null) return const Stream.empty();
    return _db
        .collection('trips')
        .where('userId', isEqualTo: _uid)
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) {
              final d = doc.data();
              d['id'] = doc.id;
              return d;
            }).toList());
  }

  Future<void> deleteTrip(String tripId) async {
    await _db.collection('trips').doc(tripId).delete();
    if (_uid != null) {
      await _db
          .collection('users')
          .doc(_uid)
          .update({'tripCount': FieldValue.increment(-1)});
    }
  }

  Future<void> updateTripName(String tripId, String newName) async {
    await _db.collection('trips').doc(tripId).update({'name': newName});
  }

  Future<int> getTripCount() async {
    if (_uid == null) return 0;
    final snap = await _db
        .collection('trips')
        .where('userId', isEqualTo: _uid)
        .count()
        .get();
    return snap.count ?? 0;
  }

  Future<int> getUniquePlacesCount() async {
    if (_uid == null) return 0;
    final snap = await _db
        .collection('trips')
        .where('userId', isEqualTo: _uid)
        .get();
    final Set<String> places = {};
    for (final doc in snap.docs) {
      final dests =
          List<String>.from(doc.data()['destinations'] as List? ?? []);
      places.addAll(dests.map((d) => d.trim().toLowerCase()));
    }
    return places.length;
  }

  // ── Admin stats (creator view) ─────────────────────────────────────────────
  Future<void> incrementAdminStat(String destination) async {
    await _db.collection('admin').doc('stats').set({
      'totalTrips': FieldValue.increment(1),
      'destinations.$destination': FieldValue.increment(1),
    }, SetOptions(merge: true));
  }
}