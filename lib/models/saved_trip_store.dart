import 'saved_trip_model.dart';

class SavedTripStore {
  static final List<SavedTrip> _savedTrips = [];

  static List<SavedTrip> getTrips() {
    return List.unmodifiable(_savedTrips);
  }

  static void addTrip(SavedTrip trip) {
    final alreadyExists = _savedTrips.any(
      (savedTrip) =>
          savedTrip.name.trim().toLowerCase() ==
              trip.name.trim().toLowerCase() &&
          savedTrip.startDate == trip.startDate &&
          savedTrip.endDate == trip.endDate,
    );
    if (!alreadyExists) {
      _savedTrips.add(trip);
    }
  }

  static void removeTrip(SavedTrip trip) {
    _savedTrips.remove(trip);
  }
}