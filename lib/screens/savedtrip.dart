import 'package:flutter/material.dart';
import '../services/trip_repository.dart';
import '../models/saved_trip_model.dart';
import '../widgets/place_image.dart';
import 'itinerary_screen.dart';
import 'map_screen.dart';

class SavedTripScreen extends StatelessWidget {
  const SavedTripScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        title: const Text(
          'My Saved Trips',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 2,
      ),
      body: StreamBuilder<List<SavedTrip>>(
        stream: TripRepository.instance.watchTrips(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading trips.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.card_travel, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No saved trips yet.',
                      style:
                          TextStyle(fontSize: 18, color: Colors.grey)),
                  SizedBox(height: 8),
                  Text('Create a trip to get started!',
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey)),
                ],
              ),
            );
          }

          final trips = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: trips.length,
            itemBuilder: (context, index) =>
                _TripCard(trip: trips[index]),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Trip Card  –  hero image + details + View Route + itinerary tap
// ─────────────────────────────────────────────────────────────────────────────

class _TripCard extends StatelessWidget {
  final SavedTrip trip;
  const _TripCard({required this.trip});

  String _formatDate(DateTime date) =>
      '${date.day}/${date.month}/${date.year}';

  int get _totalDays =>
      trip.endDate.difference(trip.startDate).inDays + 1;

  void _openItinerary(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItineraryScreen(
          name: trip.name,
          destinations: trip.destinations,
          startDate: trip.startDate,
          endDate: trip.endDate,
          budget: trip.budget,
          travelStyle: trip.travelStyle,
          existingItinerary: trip.itinerary,
        ),
      ),
    );
  }

  /// Opens MapScreen with ALL destinations so the full route is shown.
  void _openMap(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MapScreen(
          userDestinations: trip.destinations,
          tripTitle: trip.name,
          tripDuration: '$_totalDays days · ${trip.destinations.length} stops',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Hero image ───────────────────────────────────────────────
          Stack(
            children: [
              PlaceImage(
                placeName: trip.destinations.isNotEmpty
                    ? trip.destinations.first
                    : trip.name,
                fallbackAsset: 'assets/images/default_image.jpg',
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              // Gradient overlay
              Container(
                height: 170,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black54],
                  ),
                ),
              ),
              // Trip name overlay
              Positioned(
                bottom: 14,
                left: 16,
                right: 16,
                child: Text(
                  trip.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Days badge
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A6B5A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$_totalDays days',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),

          // ── Route strip  –  destination pills ────────────────────────
          if (trip.destinations.isNotEmpty)
            Container(
              color: const Color(0xFFF7F7F7),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: trip.destinations
                      .asMap()
                      .entries
                      .map((e) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F5E9),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.location_on,
                                        size: 12,
                                        color: Color(0xFF1A6B5A)),
                                    const SizedBox(width: 3),
                                    Text(
                                      e.value,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1A6B5A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (e.key < trip.destinations.length - 1)
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 4),
                                  child: Icon(
                                    Icons.arrow_forward_ios,
                                    size: 10,
                                    color: Color(0xFFAAAAAA),
                                  ),
                                ),
                            ],
                          ))
                      .toList(),
                ),
              ),
            ),

          // ── Info rows ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.calendar_today,
                  color: Colors.green,
                  text:
                      '${_formatDate(trip.startDate)} → ${_formatDate(trip.endDate)}',
                ),
                const SizedBox(height: 6),
                _InfoRow(
                  icon: Icons.account_balance_wallet,
                  color: Colors.orange,
                  text: '${trip.budget} · ${trip.travelStyle}',
                ),
                const SizedBox(height: 6),
                _InfoRow(
                  icon: Icons.map,
                  color: Colors.purple,
                  text: '${trip.itinerary.length} day itinerary',
                ),
              ],
            ),
          ),

          // ── Action buttons ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // View Route button  → opens MapScreen with full route
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openMap(context),
                    icon: const Icon(Icons.route, size: 16),
                    label: const Text(
                      'View Route',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1565C0),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // View Itinerary button
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openItinerary(context),
                    icon: const Icon(Icons.list_alt_outlined, size: 16),
                    label: const Text(
                      'Itinerary',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A6B5A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Edit / Delete menu
                _MoreMenu(trip: trip),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  More menu  –  rename & delete
// ─────────────────────────────────────────────────────────────────────────────

class _MoreMenu extends StatelessWidget {
  final SavedTrip trip;
  const _MoreMenu({required this.trip});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.more_vert,
            color: Color(0xFF555555), size: 20),
      ),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
      onSelected: (value) {
        if (value == 'rename') _showRenameDialog(context);
        if (value == 'delete') _showDeleteDialog(context);
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'rename',
          child: Row(children: [
            Icon(Icons.edit, size: 18, color: Colors.blue),
            SizedBox(width: 10),
            Text('Rename'),
          ]),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(children: [
            Icon(Icons.delete, size: 18, color: Colors.red),
            SizedBox(width: 10),
            Text('Delete',
                style: TextStyle(color: Colors.red)),
          ]),
        ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Trip'),
        content: Text(
            'Delete "${trip.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red),
            onPressed: () async {
              await TripRepository.instance.deleteTrip(trip);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Trip deleted.'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Delete',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showRenameDialog(BuildContext context) {
    final controller = TextEditingController(text: trip.name);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Rename Trip'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
              hintText: 'Enter new name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await TripRepository.instance
                    .renameTrip(trip, controller.text.trim());
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Trip renamed.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Helpers
// ─────────────────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _InfoRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
                fontSize: 13, color: Colors.black54),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}