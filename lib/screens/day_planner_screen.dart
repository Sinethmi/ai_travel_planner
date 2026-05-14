import 'package:flutter/material.dart';
import '../models/day_planner_model.dart';
import '../widgets/place_image.dart';
import '../services/gemini_service.dart';
import '../services/weather_service.dart';
import '../services/google_places_business_service.dart';
import 'local_business_screen.dart';
import 'map_screen.dart';

class DayPlannerScreen extends StatefulWidget {
  final DayPlan day;

  const DayPlannerScreen({super.key, required this.day});

  @override
  State<DayPlannerScreen> createState() => _DayPlannerScreenState();
}

class _DayPlannerScreenState extends State<DayPlannerScreen> {
  // ── Weather ──────────────────────────────────────────────────────────────
  WeatherData? _weather;
  bool _loadingWeather = true;

  // ── AI Tip ───────────────────────────────────────────────────────────────
  String? _aiTip;
  bool _loadingTip = true;

  // ── Nearby businesses (Google Places) ───────────────────────────────────
  List<PlaceBusiness> _businesses = [];
  bool _loadingBusinesses = true;
  String _selectedCategory = 'Food';

  static const List<String> _categories = [
    'Food', 'Hotels', 'Transport', 'Activities'
  ];

  @override
  void initState() {
    super.initState();
    _loadWeather();
    _loadAiTip();
    _loadBusinesses('Food');
  }

  // ── Loaders ───────────────────────────────────────────────────────────────

  Future<void> _loadWeather() async {
    final data = await WeatherService.instance.fetchWeather(
      widget.day.destination,
    );
    if (mounted) {
      setState(() {
        _weather = data;
        _loadingWeather = false;
      });
    }
  }

  Future<void> _loadAiTip() async {
    try {
      final tip = await GeminiService.instance
          .getAttractionTip(widget.day.destination);
      if (mounted) setState(() { _aiTip = tip; _loadingTip = false; });
    } catch (_) {
      if (mounted) {
        setState(() {
          _aiTip = 'Start early to avoid crowds and enjoy the best lighting.';
          _loadingTip = false;
        });
      }
    }
  }

  Future<void> _loadBusinesses(String category) async {
    setState(() {
      _selectedCategory = category;
      _loadingBusinesses = true;
    });
    final results = await GooglePlacesBusinessService.instance.fetchNearby(
      destination: widget.day.destination,
      category: category,
      maxResults: 6,
    );
    if (mounted) {
      setState(() {
        _businesses = results;
        _loadingBusinesses = false;
      });
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      body: CustomScrollView(
        slivers: [
          // ── Hero SliverAppBar with Google Places photo ──────────────────
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: const Color(0xFF1A6B5A),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.map_outlined, color: Colors.white),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MapScreen(
                      userDestinations: [widget.day.destination],
                      tripTitle: widget.day.destination,
                      tripDuration: '${widget.day.activities.length} activities',
                    ),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.day.destination,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PlaceImage(
                    placeName: widget.day.destination,
                    fallbackAsset: widget.day.image,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Day badge ─────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A6B5A),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Day ${widget.day.dayNumber} Plan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Live weather card ──────────────────────────────────
                  _LiveWeatherCard(
                    weather: _weather,
                    loading: _loadingWeather,
                  ),
                  const SizedBox(height: 20),

                  // ── Activities ─────────────────────────────────────────
                  const Text(
                    "Today's Activities",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 12),

                  ...widget.day.activities.asMap().entries.map(
                    (entry) => _ActivityCard(
                      index: entry.key + 1,
                      activity: entry.value,
                      destination: widget.day.destination,
                      isLast: entry.key == widget.day.activities.length - 1,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── AI Tip card ────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF8F4),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: const Color(0xFFB2DFCC)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child:
                                Text('🤖', style: TextStyle(fontSize: 20)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'AI INSIDER TIP',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2E7D5A),
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _loadingTip
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF2E7D5A),
                                      ),
                                    )
                                  : Text(
                                      _aiTip ?? '',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF333333),
                                        height: 1.55,
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Local Businesses (real Google Places) ──────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Nearby Places',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LocalBusinessScreen(
                              selectedLocation: widget.day.destination,
                            ),
                          ),
                        ),
                        child: const Text(
                          'View All',
                          style: TextStyle(
                            color: Color(0xFF1A6B5A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Category filter chips
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final cat = _categories[i];
                        final active = cat == _selectedCategory;
                        return GestureDetector(
                          onTap: () => _loadBusinesses(cat),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFF1A6B5A)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: active
                                    ? const Color(0xFF1A6B5A)
                                    : const Color(0xFFDDDDDD),
                              ),
                            ),
                            child: Text(
                              '${_categoryEmoji(cat)}  $cat',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? Colors.white
                                    : const Color(0xFF444444),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Business cards
                  _loadingBusinesses
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(
                              color: Color(0xFF1A6B5A),
                            ),
                          ),
                        )
                      : _businesses.isEmpty
                          ? _EmptyBusinessState(
                              destination: widget.day.destination,
                              category: _selectedCategory,
                            )
                          : Column(
                              children: _businesses
                                  .map((b) => _PlaceBusinessCard(
                                        business: b,
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                LocalBusinessScreen(
                                              selectedCategory:
                                                  _selectedCategory,
                                              selectedLocation:
                                                  widget.day.destination,
                                            ),
                                          ),
                                        ),
                                      ))
                                  .toList(),
                            ),

                  const SizedBox(height: 20),

                  // ── View on Map button ─────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MapScreen(
                            userDestinations: [widget.day.destination],
                            tripTitle: widget.day.destination,
                            tripDuration: 'Day ${widget.day.dayNumber}',
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('View on Map'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A6B5A),
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _categoryEmoji(String cat) {
    switch (cat) {
      case 'Food':       return '🍛';
      case 'Hotels':     return '🏨';
      case 'Transport':  return '🚌';
      case 'Activities': return '🎭';
      default:           return '📍';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Live Weather Card
// ─────────────────────────────────────────────────────────────────────────────

class _LiveWeatherCard extends StatelessWidget {
  final WeatherData? weather;
  final bool loading;

  const _LiveWeatherCard({required this.weather, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF2E82E9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: loading
          ? const Row(
              children: [
                Text('🌤', style: TextStyle(fontSize: 32)),
                SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LIVE WEATHER',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 6),
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  weather?.emoji ?? '⛅',
                  style: const TextStyle(fontSize: 38),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'LIVE WEATHER',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        weather?.displayLine ?? '–',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        weather?.windLine ?? '',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Live badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '🔴 LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Google Places Business Card
// ─────────────────────────────────────────────────────────────────────────────

class _PlaceBusinessCard extends StatelessWidget {
  final PlaceBusiness business;
  final VoidCallback onTap;

  const _PlaceBusinessCard({
    required this.business,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo or emoji fallback
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: business.photoUrl != null
                  ? Image.network(
                      business.photoUrl!,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _EmojiBox(
                          emoji: business.emoji),
                    )
                  : _EmojiBox(emoji: business.emoji),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          business.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (business.openNow != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: business.openNow!
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            business.openNow! ? 'Open' : 'Closed',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: business.openNow!
                                  ? Colors.green[700]
                                  : Colors.red[700],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    business.type,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF888888),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.star,
                          size: 13, color: Color(0xFFF4A829)),
                      const SizedBox(width: 3),
                      Text(
                        business.rating > 0
                            ? '${business.rating.toStringAsFixed(1)}  (${business.totalRatings})'
                            : 'No rating',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF555555),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    business.address,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFAAAAAA),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Color(0xFFCCCCCC),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmojiBox extends StatelessWidget {
  final String emoji;
  const _EmojiBox({required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      color: const Color(0xFFF0F0F0),
      child: Center(
        child: Text(emoji, style: const TextStyle(fontSize: 28)),
      ),
    );
  }
}

class _EmptyBusinessState extends StatelessWidget {
  final String destination;
  final String category;
  const _EmptyBusinessState(
      {required this.destination, required this.category});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Text('🔍', style: TextStyle(fontSize: 36)),
          const SizedBox(height: 10),
          Text(
            'No $category places found near $destination',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, color: Color(0xFF888888), height: 1.5),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Activity Card (unchanged style)
// ─────────────────────────────────────────────────────────────────────────────

class _ActivityCard extends StatelessWidget {
  final int index;
  final String activity;
  final String destination;
  final bool isLast;

  const _ActivityCard({
    required this.index,
    required this.activity,
    required this.destination,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF1A6B5A).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$index',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A6B5A),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              activity,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF333333),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}