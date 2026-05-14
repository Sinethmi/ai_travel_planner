import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GeminiService {
  GeminiService._();
  static final GeminiService instance = GeminiService._();

  static const _model = 'gemini-2.5-flash';
  static const _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  String get _apiKey {
    final key = dotenv.env['GEMINI_API_KEY'] ?? '';
    if (key.isEmpty) throw StateError('GEMINI_API_KEY not set in .env');
    return key;
  }

  String get _endpoint => '$_baseUrl/$_model:generateContent?key=$_apiKey';

  // ── Core: single-turn ─────────────────────────────────────────────────────
  Future<String> _generate(String prompt,
      {int maxTokens = 8192, double temperature = 0.7}) async {
    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ],
        }
      ],
      'generationConfig': {
        'maxOutputTokens': maxTokens,
        'temperature': temperature,
      },
    });
    return _post(body);
  }

  // ── Core: multi-turn ──────────────────────────────────────────────────────
  Future<String> _generateWithHistory({
    required String systemPersona,
    required List<Map<String, String>> history,
    required String userMessage,
    int maxTokens = 512,
    double temperature = 0.5,
  }) async {
    final List<Map<String, dynamic>> contents = [
      {
        'role': 'user',
        'parts': [
          {'text': systemPersona}
        ],
      },
      {
        'role': 'model',
        'parts': [
          {'text': 'Understood. I am ready to help.'}
        ],
      },
    ];

    for (final msg in history) {
      contents.add({
        'role': msg['role'] == 'user' ? 'user' : 'model',
        'parts': [
          {'text': msg['content'] ?? ''}
        ],
      });
    }

    contents.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ],
    });

    return _post(jsonEncode({
      'contents': contents,
      'generationConfig': {
        'maxOutputTokens': maxTokens,
        'temperature': temperature,
      },
    }));
  }

  // ── HTTP post ─────────────────────────────────────────────────────────────
  Future<String> _post(String body) async {
    final response = await http
        .post(Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw Exception('Gemini error ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>;
    final finishReason =
        candidates.first['finishReason'] as String? ?? 'STOP';
    if (finishReason == 'SAFETY') {
      throw Exception('Response blocked by safety filters.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>;
    final parts = content['parts'] as List<dynamic>;
    return (parts.first['text'] as String).trim();
  }

  // ── 1. Itinerary generation ───────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> generateItinerary({
    required List<String> destinations,
    required DateTime startDate,
    required DateTime endDate,
    required String budget,
    required String travelStyle,
  }) async {
    final totalDays = endDate.difference(startDate).inDays + 1;
    final prompt = '''
You are an expert Sri Lanka travel planner with deep local knowledge.
Generate a detailed day-by-day itinerary for the trip below.

Destinations: ${destinations.join(', ')}
Duration: $totalDays days
Budget level: $budget
Travel style: $travelStyle

Rules:
1. Distribute the destinations across exactly $totalDays days logically.
2. Give 3-5 specific, actionable activities per day for $travelStyle travel at $budget budget.
3. Activities must be realistic — factor in opening hours and travel time.
4. Match "image" to one of the asset keys below or use "".

Available image assets:
- "assets/images/sigiriya.jpg"
- "assets/images/ella.jpg"
- "assets/images/mirissa.jpg"
- "assets/images/gallefort.jpg"
- "assets/images/hortonplace.jpg"
- "assets/images/yala.jpg"
- "assets/images/kandy.jpg"
- "assets/images/nuwara_eliya.jpg"

Respond ONLY with a valid JSON array, no markdown fences, no explanation.
[
  {
    "day": 1,
    "destination": "Sigiriya",
    "activities": ["Climb Sigiriya Rock at 7 AM", "Explore Water Gardens", "Visit Museum"],
    "image": "assets/images/sigiriya.jpg"
  }
]
''';

    final raw = await _generate(prompt, maxTokens: 8192, temperature: 0.8);
    String cleaned = raw.replaceAll('```json', '').replaceAll('```', '').trim();
    final s = cleaned.indexOf('[');
    final e = cleaned.lastIndexOf(']');
    if (s != -1 && e != -1) cleaned = cleaned.substring(s, e + 1);
    return (jsonDecode(cleaned) as List<dynamic>).cast<Map<String, dynamic>>();
  }

  // ── 2. Full attraction tip (Phase 6 expanded) ─────────────────────────────
  Future<String> getAttractionTip(String attractionName) async {
    final prompt = '''
You are an expert Sri Lanka travel guide. Give comprehensive, practical advice for visiting $attractionName in Sri Lanka.

Cover ALL of these sections in your response (plain text, no markdown, no bullet points, use natural flowing paragraphs):

1. BEST TIME: Best time of day and best season/month to visit.
2. HOW TO GET THERE: How to travel from Colombo and from nearby major cities (bus, train, tuk-tuk, taxi, distances).
3. WHAT TO BRING: Clothing, footwear, equipment, items specific to this location.
4. HIDDEN GEMS: A specific hidden spot, local secret, or tip most tourists miss.
5. COSTS: Approximate costs including entry, transport, food nearby.
6. SAFETY: Any safety tips or things to be aware of.

Keep the total response under 200 words. Be specific and actionable.
''';
    return _generate(prompt, maxTokens: 400, temperature: 0.6);
  }

  // ── 3. Multi-turn chat ────────────────────────────────────────────────────
  Future<String> chat({
    required String attractionName,
    required List<Map<String, String>> history,
    required String userMessage,
  }) async {
    return _generateWithHistory(
      systemPersona:
          'You are a friendly, knowledgeable Sri Lanka travel assistant '
          'specialising in $attractionName. '
          'Answer questions concisely and helpfully. '
          'Keep replies under 4 sentences. Plain text only, no markdown.',
      history: history,
      userMessage: userMessage,
      maxTokens: 400,
      temperature: 0.5,
    );
  }

  // ── 4. Day planner AI tips (Phase 5) ─────────────────────────────────────
  Future<String> getDayPlannerTip(String destination) async {
    final prompt = '''
You are a Sri Lanka travel expert. Give a practical daily travel tip for $destination, Sri Lanka.

Include: the single most important thing to do first thing in the morning, one local food recommendation, 
one thing most tourists miss, and estimated travel time from Colombo.
Plain text only, no bullet points, no markdown. Max 100 words.
''';
    return _generate(prompt, maxTokens: 200, temperature: 0.6);
  }
}