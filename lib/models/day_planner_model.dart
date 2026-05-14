class DayPlan {
  final int dayNumber;
  final String destination;
  final List<String> activities;
  final String? image;

  DayPlan({
    required this.dayNumber,
    required this.destination,
    required this.activities,
    this.image,
  });
}

class DestinationData {
  final List<String> activities;
  final String image;

  DestinationData({
    required this.activities,
    required this.image,
  });
}

final Map<String, DestinationData> destinationDatabase = {
  'ella': DestinationData(
    activities: [
      'Visit Nine Arches Bridge',
      'Explore Little Adam\'s Peak',
      'Enjoy the Ella scenic views',
    ],
    image: 'assets/images/ella.jpg',
  ),
  'kandy': DestinationData(
    activities: [
      'Visit Temple of the Tooth',
      'Walk around Kandy Lake',
      'Explore the city center',
    ],
    image: 'assets/images/kandy.jpg',
  ),
  'galle': DestinationData(
    activities: [
      'Visit Galle Fort',
      'Walk along the fort walls',
      'Explore cafes and shops',
    ],
    image: 'assets/images/gallefort.jpg',
  ),
  'nuwara eliya': DestinationData(
    activities: [
      'Visit Gregory Lake',
      'Explore tea plantations',
      'Enjoy the cool weather',
    ],
    image: 'assets/images/nuwara_eliya.jpg',
  ),
  'sigiriya': DestinationData(
    activities: [
      'Visit Sigiriya Rock',
      'Explore the water gardens',
      'View the ancient frescoes',
    ],
    image: 'assets/images/sigiriya.jpg',
  ),
  'mirissa': DestinationData(
    activities: [
      'Relax on the golden beach',
      'Go blue whale watching',
      'Enjoy water sports',
    ],
    image: 'assets/images/mirissa.jpg',
  ),
  'yala': DestinationData(
    activities: [
      'Go on a guided safari',
      'Bird watching at the lagoons',
      'Photography of leopards',
    ],
    image: 'assets/images/yala.jpg',
  ),
};

String normalizeDestination(String destination) {
  return destination.trim().toLowerCase();
}

List<String> getFallbackActivities(String destination) {
  return [
    'Explore local attractions in $destination',
    'Enjoy scenic views and take photos',
    'Try local food and experience the culture',
    'Relax and discover the area',
  ];
}

List<DayPlan> generateItineraryOptimized(
  List<String> destinations,
  DateTime startDate,
  DateTime endDate,
) {
  final List<DayPlan> plans = [];

  for (int i = 0; i < destinations.length; i++) {
    final originalDestination = destinations[i].trim();
    final normalized = normalizeDestination(originalDestination);
    final destinationData = destinationDatabase[normalized];

    plans.add(
      DayPlan(
        dayNumber: i + 1,
        destination: originalDestination,
        activities: destinationData?.activities ??
            getFallbackActivities(originalDestination),
        image: destinationData?.image ?? 'assets/images/default_image.jpg',
      ),
    );
  }

  return plans;
}