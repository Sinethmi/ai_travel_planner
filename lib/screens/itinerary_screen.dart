import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../models/day_planner_model.dart';
import '../models/saved_trip_model.dart';
import '../services/trip_repository.dart';
import '../services/gemini_service.dart';
import '../widgets/place_image.dart';
import 'day_planner_screen.dart';

class ItineraryScreen extends StatefulWidget {
  final String? name;
  final List<String> destinations;
  final DateTime startDate;
  final DateTime endDate;
  final String budget;
  final String travelStyle;
  final List<DayPlan>? existingItinerary;

  const ItineraryScreen({
    super.key,
    this.name,
    required this.destinations,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required this.travelStyle,
    this.existingItinerary,
  });

  @override
  State<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends State<ItineraryScreen>
    with SingleTickerProviderStateMixin {
  List<DayPlan> _itinerary = [];
  bool _isGenerating = true;
  bool _isSaving = false;
  bool _isSaved = false;
  String? _error;

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    if (widget.existingItinerary != null &&
        widget.existingItinerary!.isNotEmpty) {
      _itinerary = widget.existingItinerary!;
      _isGenerating = false;
      _isSaved = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fadeController.forward(from: 0);
      });
    } else {
      _generateItinerary();
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _generateItinerary() async {
    setState(() {
      _isGenerating = true;
      _error = null;
      _isSaved = false;
    });

    try {
      final rawDays = await GeminiService.instance.generateItinerary(
        destinations: widget.destinations,
        startDate: widget.startDate,
        endDate: widget.endDate,
        budget: widget.budget,
        travelStyle: widget.travelStyle,
      );

      final plans = rawDays.map((day) {
        final imageStr = (day['image'] as String?)?.trim() ?? '';
        return DayPlan(
          dayNumber: day['day'] as int,
          destination: day['destination'] as String,
          activities: List<String>.from(day['activities'] as List),
          image: imageStr.isNotEmpty
              ? imageStr
              : 'assets/images/default_image.jpg',
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _itinerary = plans;
        _isGenerating = false;
      });
      _fadeController.forward(from: 0);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isGenerating = false;
      });
    }
  }

  Future<void> _saveTrip() async {
    if (_isSaved || _isSaving) return;
    setState(() => _isSaving = true);

    try {
      final trip = SavedTrip(
        name: _buildTripName(),
        destinations: widget.destinations,
        startDate: widget.startDate,
        endDate: widget.endDate,
        itinerary: _itinerary,
        savedAt: DateTime.now(),
        budget: widget.budget,
        travelStyle: widget.travelStyle,
      );

      await TripRepository.instance.addTrip(trip);

      if (!mounted) return;
      setState(() {
        _isSaved = true;
        _isSaving = false;
      });
      _showSnack('Trip saved successfully!', isError: false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack('Failed to save trip: $e', isError: true);
    }
  }

  String _buildTripName() {
    if (widget.name != null && widget.name!.trim().isNotEmpty) {
      return widget.name!.trim();
    }
    if (widget.destinations.length == 1) return widget.destinations.first;
    if (widget.destinations.length <= 3) {
      return widget.destinations.join(' · ');
    }
    return '${widget.destinations.first} & ${widget.destinations.length - 1} more';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  int get _totalDays =>
      widget.endDate.difference(widget.startDate).inDays + 1;

  void _showSnack(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[700] : Colors.green[700],
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const primary = Color(0xFF2E82E9);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _isGenerating
          ? _LoadingView(isDark: isDark)
          : _error != null
              ? _ErrorView(
                  error: _error!,
                  isDark: isDark,
                  onRetry: _generateItinerary,
                )
              : _buildItineraryView(isDark, primary),
    );
  }

  Widget _buildItineraryView(bool isDark, Color primary) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            leading: IconButton(
              icon: Icon(
                CupertinoIcons.back,
                color: isDark ? Colors.white : Colors.black87,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              _SaveButton(
                isSaved: _isSaved,
                isSaving: _isSaving,
                primaryColor: primary,
                onTap: _saveTrip,
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 56, bottom: 16),
              title: Text(
                _buildTripName(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Google Places real photo for first destination
                  if (_itinerary.isNotEmpty)
                    PlaceImage(
                      placeName: _itinerary.first.destination,
                      fallbackAsset: _itinerary.first.image,
                      fit: BoxFit.cover,
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.6),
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: _TripSummaryRow(
                totalDays: _totalDays,
                startDate: _formatDate(widget.startDate),
                endDate: _formatDate(widget.endDate),
                budget: widget.budget,
                travelStyle: widget.travelStyle,
                primaryColor: primary,
                isDark: isDark,
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: OutlinedButton.icon(
                onPressed: _generateItinerary,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Regenerate'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  side: BorderSide(color: primary.withOpacity(0.5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _DayCard(
                  plan: _itinerary[i],
                  isDark: isDark,
                  primaryColor: primary,
                  startDate: widget.startDate,
                ),
                childCount: _itinerary.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Loading View ───────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  final bool isDark;
  const _LoadingView({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(
                color: Color(0xFF2E82E9),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Crafting your itinerary…',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Our AI is planning the perfect trip for you.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white54 : Colors.black45,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error View ─────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final bool isDark;
  final VoidCallback onRetry;

  const _ErrorView({
    required this.error,
    required this.isDark,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 60),
          const Text('⚠️', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            'Could not generate itinerary',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white54 : Colors.black54,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E82E9),
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Save Button ────────────────────────────────────────────────────────────────

class _SaveButton extends StatelessWidget {
  final bool isSaved;
  final bool isSaving;
  final Color primaryColor;
  final VoidCallback onTap;

  const _SaveButton({
    required this.isSaved,
    required this.isSaving,
    required this.primaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSaved ? Colors.green : primaryColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: isSaving
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSaved
                        ? Icons.check
                        : Icons.bookmark_add_outlined,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isSaved ? 'Saved' : 'Save Trip',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ── Trip Summary Row ───────────────────────────────────────────────────────────

class _TripSummaryRow extends StatelessWidget {
  final int totalDays;
  final String startDate;
  final String endDate;
  final String budget;
  final String travelStyle;
  final Color primaryColor;
  final bool isDark;

  const _TripSummaryRow({
    required this.totalDays,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required this.travelStyle,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _SummaryChip(
          icon: Icons.wb_sunny_outlined,
          label: '$totalDays days',
          primaryColor: primaryColor,
          isDark: isDark,
        ),
        _SummaryChip(
          icon: Icons.calendar_today_outlined,
          label: '$startDate – $endDate',
          primaryColor: primaryColor,
          isDark: isDark,
        ),
        _SummaryChip(
          icon: Icons.account_balance_wallet_outlined,
          label: budget,
          primaryColor: primaryColor,
          isDark: isDark,
        ),
        _SummaryChip(
          icon: Icons.explore_outlined,
          label: travelStyle,
          primaryColor: primaryColor,
          isDark: isDark,
        ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color primaryColor;
  final bool isDark;

  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryColor.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: primaryColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Day Card ───────────────────────────────────────────────────────────────────

class _DayCard extends StatefulWidget {
  final DayPlan plan;
  final bool isDark;
  final Color primaryColor;
  final DateTime startDate;

  const _DayCard({
    required this.plan,
    required this.isDark,
    required this.primaryColor,
    required this.startDate,
  });

  @override
  State<_DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<_DayCard> {
  final bool _expanded = true;

  String get _dayDate {
    final date =
        widget.startDate.add(Duration(days: widget.plan.dayNumber - 1));
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    const weekdays = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final primary = widget.primaryColor;
    final cardBg = isDark ? const Color(0xFF1A1A1A) : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.black.withOpacity(0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DayPlannerScreen(day: widget.plan),
      ),
    );
  },
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: const Radius.circular(18),
                bottom:
                    _expanded ? Radius.zero : const Radius.circular(18),
              ),
              child: Stack(
                children: [
                  // Google Places real photo
                  SizedBox(
                    height: 140,
                    width: double.infinity,
                    child: PlaceImage(
                      placeName: widget.plan.destination,
                      fallbackAsset: widget.plan.image,
                      height: 140,
                      fit: BoxFit.cover,
                    ),
                  ),
                  // Gradient overlay
                  Container(
                    height: 140,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                  ),
                  // Day label + destination
                  Positioned(
                    bottom: 14,
                    left: 14,
                    right: 14,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Day ${widget.plan.dayNumber}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.plan.destination,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        AnimatedRotation(
                          turns: _expanded ? 0 : -0.5,
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(
                            Icons.keyboard_arrow_up,
                            color: Colors.white70,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Date badge
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _dayDate,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: widget.plan.activities
                    .asMap()
                    .entries
                    .map((entry) => _ActivityRow(
                          index: entry.key + 1,
                          activity: entry.value,
                          isDark: isDark,
                          primaryColor: primary,
                          isLast: entry.key ==
                              widget.plan.activities.length - 1,
                        ))
                    .toList(),
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

// ── Activity Row ───────────────────────────────────────────────────────────────

class _ActivityRow extends StatelessWidget {
  final int index;
  final String activity;
  final bool isDark;
  final Color primaryColor;
  final bool isLast;

  const _ActivityRow({
    required this.index,
    required this.activity,
    required this.isDark,
    required this.primaryColor,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$index',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              activity,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.black87,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}