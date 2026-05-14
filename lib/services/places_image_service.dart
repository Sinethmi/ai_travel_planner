import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class PlacesImageService {
  PlacesImageService._();
  static final PlacesImageService instance = PlacesImageService._();

  final Map<String, String?> _cache = {};

  String get _apiKey {
    final key = dotenv.env['GOOGLE_PLACES_API_KEY'] ?? '';
    if (key.isEmpty) throw StateError('GOOGLE_PLACES_API_KEY not set in .env');
    return key;
  }

  Future<String?> _getPlaceId(String query) async {
    try {
      final uri = Uri.parse(
          'https://maps.googleapis.com/maps/api/place/findplacefromtext/json'
          '?input=${Uri.encodeComponent(query)}'
          '&inputtype=textquery'
          '&fields=place_id'
          '&key=$_apiKey');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return null;
      return candidates.first['place_id'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _getPhotoReference(String placeId) async {
    try {
      final uri = Uri.parse(
          'https://maps.googleapis.com/maps/api/place/details/json'
          '?place_id=$placeId'
          '&fields=photos'
          '&key=$_apiKey');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final result = data['result'] as Map<String, dynamic>?;
      final photos = result?['photos'] as List<dynamic>?;
      if (photos == null || photos.isEmpty) return null;
      return photos.first['photo_reference'] as String?;
    } catch (_) {
      return null;
    }
  }

  String _buildPhotoUrl(String photoRef, {int maxWidth = 800}) =>
      'https://maps.googleapis.com/maps/api/place/photo'
      '?maxwidth=$maxWidth'
      '&photo_reference=$photoRef'
      '&key=$_apiKey';

  Future<String?> fetchPhotoUrl(String query) async {
    if (_cache.containsKey(query)) return _cache[query];
    try {
      final placeId = await _getPlaceId('$query Sri Lanka');
      if (placeId == null) { _cache[query] = null; return null; }
      final photoRef = await _getPhotoReference(placeId);
      if (photoRef == null) { _cache[query] = null; return null; }
      final url = _buildPhotoUrl(photoRef);
      _cache[query] = url;
      return url;
    } catch (_) {
      _cache[query] = null;
      return null;
    }
  }

  Future<void> preloadPhotos(List<String> names) async {
    await Future.wait(names.map((n) => fetchPhotoUrl(n)));
  }
}