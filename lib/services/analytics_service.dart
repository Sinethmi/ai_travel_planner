import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  FirebaseAnalyticsObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  // ── User ──────────────────────────────────────────────────────────────────

  Future<void> setUserId(String uid) async {
    await _analytics.setUserId(id: uid);
  }

  Future<void> logSignUp(String method) async {
    await _analytics.logSignUp(signUpMethod: method);
  }

  Future<void> logLogin(String method) async {
    await _analytics.logLogin(loginMethod: method);
  }

  Future<void> logLogout() async {
    await _analytics.logEvent(name: 'user_logout');
  }

  // ── Trip events ───────────────────────────────────────────────────────────

  Future<void> logTripCreated({
    required String tripName,
    required List<String> destinations,
    required int days,
    required String budget,
    required String travelStyle,
  }) async {
    await _analytics.logEvent(
      name: 'trip_created',
      parameters: {
        'trip_name': tripName,
        'destinations': destinations.join(', '),
        'destination_count': destinations.length,
        'days': days,
        'budget': budget,
        'travel_style': travelStyle,
      },
    );
  }

  Future<void> logTripDeleted(String tripName) async {
    await _analytics.logEvent(
      name: 'trip_deleted',
      parameters: {'trip_name': tripName},
    );
  }

  Future<void> logTripViewed(String tripName) async {
    await _analytics.logEvent(
      name: 'trip_viewed',
      parameters: {'trip_name': tripName},
    );
  }

  Future<void> logItineraryGenerated({
    required List<String> destinations,
    required int days,
    required String budget,
    required String travelStyle,
  }) async {
    await _analytics.logEvent(
      name: 'itinerary_generated',
      parameters: {
        'destinations': destinations.join(', '),
        'days': days,
        'budget': budget,
        'travel_style': travelStyle,
      },
    );
  }

  // ── Screen views ──────────────────────────────────────────────────────────

  Future<void> logScreenView(String screenName) async {
    await _analytics.logScreenView(screenName: screenName);
  }

  // ── Generic ───────────────────────────────────────────────────────────────

  Future<void> logEvent(
      String name, Map<String, Object> parameters) async {
    await _analytics.logEvent(name: name, parameters: parameters);
  }
}