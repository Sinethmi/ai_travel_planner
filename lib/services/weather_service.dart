import 'dart:convert';
import 'package:http/http.dart' as http;

/// Fetches live weather for a destination name using OpenWeatherMap.
/// Replace [_apiKey] with your actual key from openweathermap.org (free tier works).
class WeatherService {
  WeatherService._();
  static final WeatherService instance = WeatherService._();

  // ── Replace with your real OpenWeatherMap API key ─────────────────────────
  static const String _apiKey = 'YOUR_OPENWEATHERMAP_API_KEY';

  final Map<String, WeatherData> _cache = {};

  Future<WeatherData?> fetchWeather(String cityName) async {
    if (_cache.containsKey(cityName)) return _cache[cityName];

    try {
      // Step 1 – Geocode city name to coordinates
      final geoUri = Uri.parse(
        'https://api.openweathermap.org/geo/1.0/direct'
        '?q=$cityName,LK&limit=1&appid=$_apiKey',
      );

      final geoRes = await http
          .get(geoUri)
          .timeout(const Duration(seconds: 8));

      if (geoRes.statusCode != 200) return _fallback(cityName);

      final geoData = jsonDecode(geoRes.body) as List<dynamic>;
      if (geoData.isEmpty) return _fallback(cityName);

      final lat = (geoData.first['lat'] as num).toDouble();
      final lon = (geoData.first['lon'] as num).toDouble();

      // Step 2 – Current weather
      final weatherUri = Uri.parse(
        'https://api.openweathermap.org/data/2.5/weather'
        '?lat=$lat&lon=$lon&units=metric&appid=$_apiKey',
      );

      final weatherRes = await http
          .get(weatherUri)
          .timeout(const Duration(seconds: 8));

      if (weatherRes.statusCode != 200) return _fallback(cityName);

      final w = jsonDecode(weatherRes.body) as Map<String, dynamic>;
      final main = w['main'] as Map<String, dynamic>;
      final weatherList = w['weather'] as List<dynamic>;
      final wind = w['wind'] as Map<String, dynamic>;

      final desc =
          (weatherList.first['description'] as String).split(' ').map(
                (word) =>
                    word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : '',
              ).join(' ');

      final id = weatherList.first['id'] as int;

      final data = WeatherData(
        tempC: (main['temp'] as num).toDouble(),
        feelsLikeC: (main['feels_like'] as num).toDouble(),
        humidity: main['humidity'] as int,
        description: desc,
        windKmh: ((wind['speed'] as num).toDouble() * 3.6).round(),
        emoji: _emojiFor(id),
        conditionId: id,
      );

      _cache[cityName] = data;
      return data;
    } catch (_) {
      return _fallback(cityName);
    }
  }

  /// Returns a best-guess offline estimate so the UI never shows nothing.
  WeatherData _fallback(String cityName) {
    final dest = cityName.toLowerCase();
    if (dest.contains('ella') ||
        dest.contains('nuwara') ||
        dest.contains('horton') ||
        dest.contains('kandy')) {
      return WeatherData(
        tempC: 22,
        feelsLikeC: 20,
        humidity: 75,
        description: 'Cool & Misty',
        windKmh: 12,
        emoji: '🌤',
        conditionId: 0,
      );
    } else if (dest.contains('yala') ||
        dest.contains('mirissa') ||
        dest.contains('galle') ||
        dest.contains('tangalle')) {
      return WeatherData(
        tempC: 31,
        feelsLikeC: 33,
        humidity: 65,
        description: 'Hot & Sunny',
        windKmh: 18,
        emoji: '☀️',
        conditionId: 0,
      );
    } else if (dest.contains('sigiriya') ||
        dest.contains('dambulla') ||
        dest.contains('anuradhapura')) {
      return WeatherData(
        tempC: 34,
        feelsLikeC: 36,
        humidity: 55,
        description: 'Hot & Dry',
        windKmh: 10,
        emoji: '🌡',
        conditionId: 0,
      );
    }
    return WeatherData(
      tempC: 28,
      feelsLikeC: 29,
      humidity: 70,
      description: 'Partly Cloudy',
      windKmh: 14,
      emoji: '⛅',
      conditionId: 0,
    );
  }

  String _emojiFor(int id) {
    if (id >= 200 && id < 300) return '⛈';
    if (id >= 300 && id < 400) return '🌦';
    if (id >= 500 && id < 600) return '🌧';
    if (id >= 600 && id < 700) return '❄️';
    if (id >= 700 && id < 800) return '🌫';
    if (id == 800) return '☀️';
    if (id == 801 || id == 802) return '🌤';
    if (id == 803 || id == 804) return '⛅';
    return '🌡';
  }
}

class WeatherData {
  final double tempC;
  final double feelsLikeC;
  final int humidity;
  final String description;
  final int windKmh;
  final String emoji;
  final int conditionId;

  const WeatherData({
    required this.tempC,
    required this.feelsLikeC,
    required this.humidity,
    required this.description,
    required this.windKmh,
    required this.emoji,
    required this.conditionId,
  });

  String get displayLine =>
      '$emoji  ${tempC.round()}°C · $description · 💧$humidity%';
  String get windLine => '💨 ${windKmh}km/h · Feels like ${feelsLikeC.round()}°C';
}