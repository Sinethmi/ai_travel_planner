import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Calls the Anthropic Claude API for three features:
///   1. generateItinerary()  — full day-by-day trip plan as JSON
///   2. getAttractionTip()   — single insider tip for a destination
///   3. chat()               — multi-turn assistant for attraction screens
class ClaudeService {
  ClaudeService._();
  static final ClaudeService instance = ClaudeService._();

  static const _model = 'claude-sonnet-4-6';
  static const _apiVersion = '2023-06-01';
  static const _endpoint = 'https://api.anthropic.com/v1/messages';

  String get _apiKey {
    final key = dotenv.env['CLAUDE_API_KEY'] ?? '';
    if (key.isEmpty) throw StateError('CLAUDE_API_KEY not set in .env');
    return key;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'x-api-key': _apiKey,
        'anthropic-version': _apiVersion,
      };

  // ── Core request ──────────────────────────────────────────────────────────

  Future<String> _generate({
    required String systemPrompt,
    required List<Map<String, String>> messages,
    int maxTokens = 1024,
  }) async {
    final body = jsonEncode({
      'model': _model,
      'max_tokens': maxTokens,
      'system': systemPrompt,
      'messages': messages,
    });

    final response = await http
        .post(Uri.parse(_endpoint), headers: _headers, body: body)
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      throw Exception(
          'Claude API error ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>;
    return (content.first['text'] as String).trim();
  }

  // ── 1. Itinerary generation ───────────────────────────────────────────────

  /// Generates a day-by-day itinerary using [budget] and [travelStyle].
  ///
  /// Returns a list of day maps:
  /// [{ "day": 1, "destination": "Ella", "activities": [...], "image": "..." }]
  Future<List<Map<String, dynamic>>> generateItinerary({
    required List<String> destinations,
    required DateTime startDate,
    required DateTime endDate,
    required String budget,
    required String travelStyle,
  }) async {
    final totalDays = endDate.difference(startDate).inDays + 1;

    const system = '''
You are an expert Sri Lanka travel planner with deep knowledge of all destinations,
travel logistics, opening hours, and local experiences. You always respond with
valid JSON only — no markdown fences, no explanations, just the raw JSON array.
''';

    final user = '''
Generate a detailed day-by-day itinerary for this trip:

- Destinations: ${destinations.join(', ')}
- Duration: $totalDays days
- Budget level: $budget
- Travel style: $travelStyle

Rules:
1. Distribute destinations across exactly $totalDays days logically.
2. Give 3–5 specific, actionable activities per day suited to $travelStyle travel
   and appropriate for a $budget budget.
3. Activities must be realistic (consider travel time between places).
4. Match "image" to one of the available asset keys below, or use "".

Available image asset strings (use exact value):
- "assets/images/sigiriya.jpg"
- "assets/images/ella.jpg"
- "assets/images/mirissa.jpg"
- "assets/images/gallefort.jpg"
- "assets/images/hortonplace.jpg"
- "assets/images/yala.jpg"
- "assets/images/kandy.jpg"
- "assets/images/nuwara_eliya.jpg"

Respond ONLY with a JSON array in this exact format:
[
  {
    "day": 1,
    "destination": "Sigiriya",
    "activities": [
      "Climb Sigiriya Rock Fortress at 7 AM before crowds arrive",
      "Explore the Royal Water Gardens at the base",
      "Visit the Sigiriya Museum for context on the frescoes"
    ],
    "image": "assets/images/sigiriya.jpg"
  }
]
''';

    final raw = await _generate(
      systemPrompt: system,
      messages: [
        {'role': 'user', 'content': user},
      ],
      maxTokens: 2048,
    );

    // Strip any accidental markdown fences
    final cleaned = raw
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final decoded = jsonDecode(cleaned) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  // ── 2. Single attraction tip ──────────────────────────────────────────────

  Future<String> getAttractionTip(String attractionName) async {
    const system =
        'You are a Sri Lanka travel expert. Give concise, practical insider advice. '
        'Plain text only — no bullet points, no markdown.';

    final user =
        'Give ONE insider tip for visiting $attractionName in Sri Lanka. '
        'Max 2 sentences. Be specific — mention best timing, a local hack, '
        'or a hidden spot.';

    return _generate(
      systemPrompt: system,
      messages: [
        {'role': 'user', 'content': user},
      ],
      maxTokens: 150,
    );
  }

  // ── 3. Multi-turn chat assistant ──────────────────────────────────────────

  /// [history] is a list of {role, content} maps (alternating user/assistant).
  Future<String> chat({
    required String attractionName,
    required List<Map<String, String>> history,
    required String userMessage,
  }) async {
    final system =
        'You are a knowledgeable Sri Lanka travel assistant specialising '
        'in $attractionName. Answer questions concisely and helpfully. '
        'Plain text only.';

    final messages = [
      ...history,
      {'role': 'user', 'content': userMessage},
    ];

    return _generate(
      systemPrompt: system,
      messages: messages,
      maxTokens: 300,
    );
  }
}