import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class PlaceSuggestion {
  final String placeId;
  final String mainText;
  final String secondaryText;
  final String fullText;

  const PlaceSuggestion({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
    required this.fullText,
  });
}

class PlacesAutocompleteService {
  PlacesAutocompleteService._();
  static final PlacesAutocompleteService instance =
      PlacesAutocompleteService._();

  String get _key {
    final k = dotenv.env['GOOGLE_PLACES_API_KEY'] ?? '';
    if (k.isEmpty) throw StateError('GOOGLE_PLACES_API_KEY not set in .env');
    return k;
  }

  /// Returns suggestions restricted to Sri Lanka.
  /// Triggers after 2+ characters.
  Future<List<PlaceSuggestion>> suggest(String input) async {
    if (input.trim().length < 2) return [];
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=${Uri.encodeComponent(input)}'
        '&components=country:lk'
        '&types=geocode|establishment'
        '&language=en'
        '&key=$_key',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final predictions = (data['predictions'] as List<dynamic>?) ?? [];
      return predictions.map((p) {
        final sf = p['structured_formatting'] as Map<String, dynamic>?;
        return PlaceSuggestion(
          placeId: p['place_id'] as String? ?? '',
          mainText: sf?['main_text'] as String? ?? p['description'] ?? '',
          secondaryText: sf?['secondary_text'] as String? ?? '',
          fullText: p['description'] as String? ?? '',
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetches lat/lng for a placeId (used to centre the map).
  Future<Map<String, double>?> getLatLng(String placeId) async {
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId'
        '&fields=geometry'
        '&key=$_key',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final loc = (data['result']?['geometry']?['location']) as Map?;
      if (loc == null) return null;
      return {
        'lat': (loc['lat'] as num).toDouble(),
        'lng': (loc['lng'] as num).toDouble(),
      };
    } catch (_) {
      return null;
    }
  }
}