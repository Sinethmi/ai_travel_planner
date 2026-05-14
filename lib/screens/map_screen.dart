import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/saved_trip_model.dart';
import '../services/trip_repository.dart';

class MapScreen extends StatefulWidget {
  /// Destinations to display (from day planner / saved trip).
  final List<String>? userDestinations;
  /// Optional display title shown in the AppBar.
  final String? tripTitle;
  /// Optional subtitle (e.g. "3 days · 4 stops") — currently unused in UI
  /// but kept so callers don't need changes.
  final String? tripDuration;
  /// Pre-selected trip (when opened from a focused trip context).
  final SavedTrip? focusTrip;

  const MapScreen({
    super.key,
    this.userDestinations,
    this.tripTitle,
    this.tripDuration,
    this.focusTrip,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapCtrl;
  SavedTrip? _selectedTrip;

  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  final Set<Circle> _nearbyCircles = {};

  List<_NearbyPlace> _nearbyPlaces = [];
  bool _loadingNearby = false;

  // Known coordinate lookup for Sri Lanka destinations
  static const Map<String, LatLng> _coords = {
    'ella': LatLng(6.8667, 81.0466),
    'kandy': LatLng(7.2906, 80.6337),
    'galle': LatLng(6.0535, 80.2210),
    'nuwara eliya': LatLng(6.9497, 80.7891),
    'sigiriya': LatLng(7.9570, 80.7603),
    'mirissa': LatLng(5.9483, 80.4716),
    'yala': LatLng(6.3728, 81.5197),
    'colombo': LatLng(6.9271, 79.8612),
    'negombo': LatLng(7.2083, 79.8358),
    'trincomalee': LatLng(8.5874, 81.2152),
    'dambulla': LatLng(7.8742, 80.6511),
    'anuradhapura': LatLng(8.3114, 80.4037),
    'polonnaruwa': LatLng(7.9397, 81.0188),
    'bentota': LatLng(6.4232, 79.9957),
    'arugam bay': LatLng(6.8397, 81.8347),
    'hikkaduwa': LatLng(6.1395, 80.1065),
    'tangalle': LatLng(6.0228, 80.7997),
    'matara': LatLng(5.9549, 80.5550),
    'horton plains': LatLng(6.8020, 80.8037),
    'pinnawala': LatLng(7.3008, 80.3497),
    'unawatuna': LatLng(6.0150, 80.2497),
    'weligama': LatLng(5.9750, 80.4267),
    'nilaveli': LatLng(8.7167, 81.2167),
    'haputale': LatLng(6.7664, 80.9531),
    'badulla': LatLng(6.9934, 81.0550),
    'kalpitiya': LatLng(8.2333, 79.7500),
    'mannar': LatLng(8.9810, 79.9044),
    'jaffna': LatLng(9.6615, 80.0255),
  };

  static const LatLng _sriLankaCenter = LatLng(7.8731, 80.7718);

  String get _apiKey => dotenv.env['GOOGLE_PLACES_API_KEY'] ?? '';

  @override
  Widget build(BuildContext context) {
    if (widget.userDestinations != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _buildFromDestinations(widget.userDestinations!, null);
      });
      return _buildScaffold(tripName: widget.tripTitle ?? 'Selected Places');
    }

    return StreamBuilder<List<SavedTrip>>(
      stream: TripRepository.instance.watchTrips(),
      builder: (ctx, snap) {
        final trips = snap.data ?? [];
        final display = _selectedTrip ??
            (widget.focusTrip ?? (trips.isNotEmpty ? trips.first : null));

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (display != null) {
            _buildFromDestinations(display.destinations, display);
          } else {
            if (mounted) setState(() { _markers = {}; _polylines = {}; });
          }
        });

        return _buildScaffold(
          tripName: display?.name ?? widget.tripTitle ?? 'Map',
          trips: trips,
          onTripSelected: (t) => setState(() => _selectedTrip = t),
        );
      },
    );
  }

  // ── Build markers, polyline, distances ───────────────────────────────────

  void _buildFromDestinations(List<String> destinations, SavedTrip? trip) {
    final Set<Marker> markers = {};
    final List<LatLng> route = [];

    for (int i = 0; i < destinations.length; i++) {
      final key = destinations[i].trim().toLowerCase();
      final pos = _coords[key];
      if (pos == null) continue;
      route.add(pos);

      markers.add(Marker(
        markerId: MarkerId('d$i'),
        position: pos,
        infoWindow: InfoWindow(
          title: destinations[i],
          snippet: trip != null ? 'Day ${i + 1}' : 'Stop ${i + 1}',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          i == 0
              ? BitmapDescriptor.hueGreen
              : i == destinations.length - 1
                  ? BitmapDescriptor.hueRed
                  : BitmapDescriptor.hueAzure,
        ),
        onTap: () => _showMarkerSheet(destinations[i], pos, trip),
      ));
    }

    final Set<Polyline> polylines = {};
    if (route.length >= 2) {
      for (int i = 0; i < route.length - 1; i++) {
        final dist = _distanceKm(route[i], route[i + 1]);
        final mid = LatLng(
          (route[i].latitude + route[i + 1].latitude) / 2,
          (route[i].longitude + route[i + 1].longitude) / 2,
        );
        markers.add(Marker(
          markerId: MarkerId('dist_$i'),
          position: mid,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
          infoWindow: InfoWindow(title: '${dist.toStringAsFixed(0)} km'),
          anchor: const Offset(0.5, 0.5),
        ));
      }

      polylines.add(Polyline(
        polylineId: const PolylineId('route'),
        points: route,
        color: const Color(0xFF1976D2),
        width: 4,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      ));
    }

    if (mounted) {
      setState(() {
        _markers = markers;
        _polylines = polylines;
      });
      if (route.isNotEmpty) _fitCamera(route);
    }

    if (destinations.isNotEmpty) {
      _fetchNearbyPlaces(destinations.first);
    }
  }

  /// Haversine formula — replaces geolocator dependency.
  double _distanceKm(LatLng a, LatLng b) {
    const R = 6371.0;
    final dLat = _toRad(b.latitude - a.latitude);
    final dLon = _toRad(b.longitude - a.longitude);
    final sinDLat = sin(dLat / 2);
    final sinDLon = sin(dLon / 2);
    final h = sinDLat * sinDLat +
        cos(_toRad(a.latitude)) * cos(_toRad(b.latitude)) * sinDLon * sinDLon;
    return R * 2 * asin(sqrt(h));
  }

  double _toRad(double deg) => deg * pi / 180;

  void _fitCamera(List<LatLng> points) {
    if (_mapCtrl == null || points.isEmpty) return;
    if (points.length == 1) {
      _mapCtrl!.animateCamera(CameraUpdate.newLatLngZoom(points.first, 12));
      return;
    }
    double minLat = points.first.latitude, maxLat = points.first.latitude;
    double minLng = points.first.longitude, maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    _mapCtrl!.animateCamera(CameraUpdate.newLatLngBounds(
      LatLngBounds(
        southwest: LatLng(minLat - 0.1, minLng - 0.1),
        northeast: LatLng(maxLat + 0.1, maxLng + 0.1),
      ),
      80,
    ));
  }

  // ── Nearby Places from Google Places API ─────────────────────────────────

  Future<void> _fetchNearbyPlaces(String destination) async {
    if (_apiKey.isEmpty) return;
    setState(() => _loadingNearby = true);

    final destKey = destination.trim().toLowerCase();
    final center = _coords[destKey];
    if (center == null) { setState(() => _loadingNearby = false); return; }

    try {
      final uri = Uri.parse('https://places.googleapis.com/v1/places:searchNearby');
      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask':
              'places.displayName,places.formattedAddress,places.rating,'
              'places.primaryTypeDisplayName,places.location',
        },
        body: jsonEncode({
          'locationRestriction': {
            'circle': {
              'center': {
                'latitude': center.latitude,
                'longitude': center.longitude
              },
              'radius': 15000.0,
            },
          },
          'maxResultCount': 20,
          'includedTypes': [
            'tourist_attraction',
            'museum',
            'park',
            'restaurant',
            'hotel',
            'hindu_temple',
            'place_of_worship'
          ],
        }),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final places = (data['places'] as List<dynamic>?) ?? [];

        final Set<Marker> nearbyMarkers = Set.from(_markers);
        final List<_NearbyPlace> nearby = [];

        for (int i = 0; i < places.length; i++) {
          final p = places[i] as Map<String, dynamic>;
          final loc = p['location'] as Map<String, dynamic>?;
          if (loc == null) continue;

          final lat = (loc['latitude'] as num).toDouble();
          final lng = (loc['longitude'] as num).toDouble();
          final name = (p['displayName'] as Map?)?['text'] as String? ?? 'Place';
          final type = (p['primaryTypeDisplayName'] as Map?)?['text'] as String? ?? '';

          final pos = LatLng(lat, lng);
          nearby.add(_NearbyPlace(name: name, type: type, position: pos));

          nearbyMarkers.add(Marker(
            markerId: MarkerId('nearby_$i'),
            position: pos,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
            infoWindow: InfoWindow(title: name, snippet: type),
            onTap: () => _showNearbySheet(name, type, pos),
          ));
        }

        if (mounted) {
          setState(() {
            _markers = nearbyMarkers;
            _nearbyPlaces = nearby;
            _loadingNearby = false;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loadingNearby = false);
    }
  }

  // ── Marker bottom sheets ──────────────────────────────────────────────────

  void _showMarkerSheet(String name, LatLng pos, SavedTrip? trip) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
              '${pos.latitude.toStringAsFixed(4)}, '
              '${pos.longitude.toStringAsFixed(4)}',
              style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _pickAndUploadImage(name),
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Add Photo'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    foregroundColor: Colors.white),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  void _showNearbySheet(String name, String type, LatLng pos) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(type, style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await _addToItinerary(name);
              },
              icon: const Icon(Icons.add),
              label: const Text('Add to Itinerary'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1976D2),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12)),
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _addToItinerary(String placeName) async {
    try {
      final trips = await TripRepository.instance.fetchTrips();
      if (trips.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('No saved trips found. Create a trip first.')),
          );
        }
        return;
      }
      final trip = trips.first;
      if (trip.itinerary.isEmpty) return;
      await TripRepository.instance
          .addActivityToDay(trip, trip.itinerary.first.dayNumber, 'Visit $placeName');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('$placeName added to ${trip.name}!'),
              backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // ── Camera / Gallery upload ───────────────────────────────────────────────

  Future<void> _pickAndUploadImage(String placeName) async {
    final picker = ImagePicker();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Photo'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Camera'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null) return;

    final XFile? file =
        await picker.pickImage(source: source, maxWidth: 1080, imageQuality: 80);
    if (file == null) return;

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anon';
      final ref = FirebaseStorage.instance.ref(
          'users/$uid/mapPhotos/${placeName}_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putFile(File(file.path));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Photo uploaded for $placeName!'),
              backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Upload failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ── Scaffold ──────────────────────────────────────────────────────────────

  Widget _buildScaffold({
    String? tripName,
    List<SavedTrip>? trips,
    void Function(SavedTrip)? onTripSelected,
  }) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tripName ?? 'Map'),
        actions: [
          if (trips != null && trips.length > 1)
            PopupMenuButton<SavedTrip>(
              icon: const Icon(Icons.layers),
              tooltip: 'Switch trip',
              onSelected: onTripSelected,
              itemBuilder: (_) => trips
                  .map((t) => PopupMenuItem(value: t, child: Text(t.name)))
                  .toList(),
            ),
          if (_loadingNearby)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(
                  child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))),
            ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition:
                const CameraPosition(target: _sriLankaCenter, zoom: 7),
            markers: _markers,
            polylines: _polylines,
            circles: _nearbyCircles,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            mapType: MapType.normal,
            onMapCreated: (c) {
              _mapCtrl = c;
              if (_markers.isNotEmpty) {
                _fitCamera(_markers.map((m) => m.position).toList());
              }
            },
          ),

          // Legend
          if (_markers.isNotEmpty)
            Positioned(
              bottom: 100,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.1), blurRadius: 4)
                    ]),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LegendDot(color: Colors.green, label: 'Start'),
                    SizedBox(height: 4),
                    _LegendDot(color: Colors.blue, label: 'Stops'),
                    SizedBox(height: 4),
                    _LegendDot(color: Colors.red, label: 'End'),
                    SizedBox(height: 4),
                    _LegendDot(color: Colors.purple, label: 'Nearby'),
                    SizedBox(height: 4),
                    _LegendDot(color: Colors.yellow, label: 'Distance'),
                  ],
                ),
              ),
            ),

          // Nearby places panel
          if (_nearbyPlaces.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 90,
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Text('Nearby Places (${_nearbyPlaces.length})',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    Expanded(
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        itemCount: _nearbyPlaces.length,
                        itemBuilder: (_, i) {
                          final p = _nearbyPlaces[i];
                          return GestureDetector(
                            onTap: () => _mapCtrl?.animateCamera(
                                CameraUpdate.newLatLngZoom(p.position, 14)),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                  color: const Color(0xFF1976D2).withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: const Color(0xFF1976D2)
                                          .withOpacity(0.2))),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(p.name,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  Text(p.type,
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey[500]),
                                      maxLines: 1),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Empty state
          if (_markers.isEmpty && widget.userDestinations == null)
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.1), blurRadius: 8)
                    ]),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.map_outlined, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('No saved trips yet',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    'Create and save a trip to see it on the map.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _NearbyPlace {
  final String name;
  final String type;
  final LatLng position;
  const _NearbyPlace(
      {required this.name, required this.type, required this.position});
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      );
}