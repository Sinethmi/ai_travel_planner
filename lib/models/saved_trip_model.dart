import 'package:cloud_firestore/cloud_firestore.dart';
import 'day_planner_model.dart';

class SavedTrip {
  String? firestoreId;
  String name;
  final List<String> destinations;
  final DateTime startDate;
  final DateTime endDate;
  final List<DayPlan> itinerary;
  final DateTime savedAt;
  final String budget;
  final String travelStyle;

  SavedTrip({
    this.firestoreId,
    required this.name,
    required this.destinations,
    required this.startDate,
    required this.endDate,
    required this.itinerary,
    required this.savedAt,
    this.budget = 'Mid-range',
    this.travelStyle = 'Cultural',
  });

  factory SavedTrip.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final itineraryRaw =
        List<Map<String, dynamic>>.from(data['itinerary'] ?? []);

    return SavedTrip(
      firestoreId: doc.id,
      name: data['name'] ?? 'Unnamed Trip',
      destinations: List<String>.from(data['destinations'] ?? []),
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      savedAt: data['savedAt'] != null
          ? (data['savedAt'] as Timestamp).toDate()
          : DateTime.now(),
      budget: data['budget'] ?? 'Mid-range',
      travelStyle: data['travelStyle'] ?? 'Cultural',
      itinerary: itineraryRaw.map((day) {
        return DayPlan(
          dayNumber: day['dayNumber'] as int,
          destination: day['destination'] as String,
          activities: List<String>.from(day['activities'] ?? []),
          image: day['image'] as String?,
        );
      }).toList(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'destinations': destinations,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'savedAt': Timestamp.fromDate(savedAt),
      'budget': budget,
      'travelStyle': travelStyle,
      'itinerary': itinerary
          .map((day) => {
                'dayNumber': day.dayNumber,
                'destination': day.destination,
                'activities': day.activities,
                'image': day.image ?? '',
              })
          .toList(),
    };
  }
}