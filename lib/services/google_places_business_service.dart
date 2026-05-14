import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GooglePlacesBusinessService {
  GooglePlacesBusinessService._();
  static final GooglePlacesBusinessService instance =
      GooglePlacesBusinessService._();

  String get _apiKey {
    final key = dotenv.env['GOOGLE_PLACES_API_KEY'] ?? '';
    if (key.isEmpty) throw StateError('GOOGLE_PLACES_API_KEY not set in .env');
    return key;
  }

  final Map<String, List<PlaceBusiness>> _cache = {};
  void clearCache() => _cache.clear();

  Future<List<PlaceBusiness>> fetchNearby({
    required String destination,
    required String category,
    int maxResults = 15,
  }) async {
    final cacheKey = '$destination|$category';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!;

    try {
      final apiKey = _apiKey;
      final query = _buildQuery(destination, category);
      final uri = Uri.parse('https://places.googleapis.com/v1/places:searchText');

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask':
              'places.displayName,places.formattedAddress,places.rating,'
              'places.userRatingCount,places.primaryTypeDisplayName,'
              'places.photos,places.regularOpeningHours,places.priceLevel,'
              'places.internationalPhoneNumber,places.websiteUri,places.location',
        },
        body: jsonEncode({
          'textQuery': query,
          'maxResultCount': maxResults,
          'locationBias': {
            'circle': {
              'center': {'latitude': 7.8731, 'longitude': 80.7718},
              'radius': 250000.0,
            },
          },
        }),
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) return [];

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final places = (data['places'] as List<dynamic>?) ?? [];

      final results = places.map((p) {
        final map = p as Map<String, dynamic>;

        String? photoUrl;
        final photos = map['photos'] as List<dynamic>?;
        if (photos != null && photos.isNotEmpty) {
          final photoName =
              (photos.first as Map<String, dynamic>)['name'] as String?;
          if (photoName != null) {
            photoUrl =
                'https://places.googleapis.com/v1/$photoName/media'
                '?maxWidthPx=400&key=$apiKey&skipHttpRedirect=false';
          }
        }

        bool? openNow;
        final hours = map['regularOpeningHours'] as Map<String, dynamic>?;
        if (hours != null) openNow = hours['openNow'] as bool?;

        double? lat, lng;
        final loc = map['location'] as Map<String, dynamic>?;
        if (loc != null) {
          lat = (loc['latitude'] as num?)?.toDouble();
          lng = (loc['longitude'] as num?)?.toDouble();
        }

        return PlaceBusiness(
          name: (map['displayName'] as Map<String, dynamic>?)?['text']
                  as String? ??
              'Unknown',
          address: map['formattedAddress'] as String? ?? destination,
          rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
          totalRatings: map['userRatingCount'] as int? ?? 0,
          type:
              (map['primaryTypeDisplayName'] as Map<String, dynamic>?)?['text']
                      as String? ??
                  category,
          photoUrl: photoUrl,
          phone: map['internationalPhoneNumber'] as String?,
          website: map['websiteUri'] as String?,
          openNow: openNow,
          category: category,
          emoji: _emojiForCategory(category),
          latitude: lat,
          longitude: lng,
        );
      }).toList();

      _cache[cacheKey] = results;
      return results;
    } catch (_) {
      return [];
    }
  }

  String _buildQuery(String destination, String category) {
    switch (category) {
      case 'Food':
        return 'restaurants and cafes in $destination Sri Lanka';
      case 'Hotels':
        return 'hotels and guesthouses in $destination Sri Lanka';
      case 'Transport':
        return 'tuk tuk taxi transport in $destination Sri Lanka';
      case 'Activities':
        return 'tours attractions activities in $destination Sri Lanka';
      case 'Shopping':
        return 'shops markets souvenirs in $destination Sri Lanka';
      default:
        return 'popular tourist places in $destination Sri Lanka';
    }
  }

  String _emojiForCategory(String category) {
    switch (category) {
      case 'Food': return '🍛';
      case 'Hotels': return '🏨';
      case 'Transport': return '🚌';
      case 'Activities': return '🎭';
      case 'Shopping': return '🛍️';
      default: return '📍';
    }
  }
}

class PlaceBusiness {
  final String name;
  final String address;
  final double rating;
  final int totalRatings;
  final String type;
  final String? photoUrl;
  final String? phone;
  final String? website;
  final bool? openNow;
  final String category;
  final String emoji;
  final double? latitude;
  final double? longitude;

  const PlaceBusiness({
    required this.name,
    required this.address,
    required this.rating,
    required this.totalRatings,
    required this.type,
    this.photoUrl,
    this.phone,
    this.website,
    this.openNow,
    required this.category,
    required this.emoji,
    this.latitude,
    this.longitude,
  });
}