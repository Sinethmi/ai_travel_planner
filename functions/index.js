const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// ── Helper: update admin stats document ───────────────────────────────────────
async function updateStats(tripData, increment) {
  const val = increment ? 1 : -1;
  const statsRef = db.collection("admin").doc("stats");

  const updates = {
    totalTrips: admin.firestore.FieldValue.increment(val),
    lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
  };

  // Count each destination
  const destinations = tripData.destinations || [];
  for (const dest of destinations) {
    const key = dest.trim().toLowerCase().replace(/\s+/g, "_");
    updates[`popularDestinations.${key}`] =
      admin.firestore.FieldValue.increment(val);
  }

  await statsRef.set(updates, { merge: true });
}

// ── Trigger: trip created in users/{uid}/trips ────────────────────────────────
exports.onTripCreated = functions.firestore
  .document("users/{uid}/trips/{tripId}")
  .onCreate(async (snap, context) => {
    const tripData = snap.data();
    const uid = context.params.uid;

    // Update admin stats
    await updateStats(tripData, true);

    // Update total users count (only if this is their first trip)
    const tripsSnap = await db
      .collection("users")
      .doc(uid)
      .collection("trips")
      .count()
      .get();

    if (tripsSnap.data().count === 1) {
      // First trip for this user
      await db
        .collection("admin")
        .doc("stats")
        .set(
          { totalUsers: admin.firestore.FieldValue.increment(1) },
          { merge: true }
        );
    }

    // Update tripCount on user profile
    await db
      .collection("users")
      .doc(uid)
      .set({ tripCount: admin.firestore.FieldValue.increment(1) },
        { merge: true });

    console.log(`Trip created for user ${uid}: ${tripData.name}`);
    return null;
  });

// ── Trigger: trip deleted in users/{uid}/trips ────────────────────────────────
exports.onTripDeleted = functions.firestore
  .document("users/{uid}/trips/{tripId}")
  .onDelete(async (snap, context) => {
    const tripData = snap.data();
    const uid = context.params.uid;

    // Update admin stats
    await updateStats(tripData, false);

    // Update tripCount on user profile
    await db
      .collection("users")
      .doc(uid)
      .set(
        { tripCount: admin.firestore.FieldValue.increment(-1) },
        { merge: true }
      );

    console.log(`Trip deleted for user ${uid}: ${tripData.name}`);
    return null;
  });

// ── Trigger: top-level trips collection (FirestoreService path) ───────────────
exports.onTopLevelTripCreated = functions.firestore
  .document("trips/{tripId}")
  .onCreate(async (snap) => {
    const tripData = snap.data();
    await updateStats(tripData, true);
    return null;
  });

exports.onTopLevelTripDeleted = functions.firestore
  .document("trips/{tripId}")
  .onDelete(async (snap) => {
    const tripData = snap.data();
    await updateStats(tripData, false);
    return null;
  });

// ── HTTP: get admin dashboard stats ──────────────────────────────────────────
exports.getAdminStats = functions.https.onCall(async (data, context) => {
  // Only callable by admin users
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Must be logged in."
    );
  }

  const userDoc = await db
    .collection("users")
    .doc(context.auth.uid)
    .get();

  if (!userDoc.data()?.isAdmin) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Must be an admin."
    );
  }

  const statsDoc = await db.collection("admin").doc("stats").get();
  return statsDoc.data() || {};
});