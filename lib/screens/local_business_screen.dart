import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/google_places_business_service.dart';
import '../services/places_autocomplete_service.dart';

class LocalBusinessScreen extends StatefulWidget {
  final String selectedLocation;
  final String selectedCategory;

  const LocalBusinessScreen({
    super.key,
    required this.selectedLocation,
    this.selectedCategory = 'All',
  });

  @override
  State<LocalBusinessScreen> createState() => _LocalBusinessScreenState();
}

class _LocalBusinessScreenState extends State<LocalBusinessScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  late String _location;
  bool _loading = false;
  List<PlaceBusiness> _businesses = [];
  String _error = '';

  final List<String> _categories = [
    'All',
    'Food',
    'Hotels',
    'Transport',
    'Activities',
    'Shopping',
  ];

  final TextEditingController _locCtrl = TextEditingController();
  List<PlaceSuggestion> _suggestions = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _location = widget.selectedLocation;
    _locCtrl.text = _location;
    final catIdx = _categories.indexOf(widget.selectedCategory);
    _tabCtrl = TabController(
      length: _categories.length,
      vsync: this,
      initialIndex: catIdx >= 0 ? catIdx : 0,
    );
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging) _fetchBusinesses();
    });
    _fetchBusinesses();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _locCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _fetchBusinesses() async {
    final cat = _categories[_tabCtrl.index];
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final results = await GooglePlacesBusinessService.instance.fetchNearby(
        destination: _location,
        category: cat,
        maxResults: 15,
      );
      if (mounted) {
        setState(() {
          _businesses = results;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _onLocChanged(String val) {
    _debounce?.cancel();
    if (val.length < 2) {
      setState(() => _suggestions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final s = await PlacesAutocompleteService.instance.suggest(val);
      if (mounted) setState(() => _suggestions = s);
    });
  }

  void _selectSuggestion(PlaceSuggestion s) {
    setState(() {
      _location = s.mainText;
      _locCtrl.text = s.mainText;
      _suggestions = [];
    });
    GooglePlacesBusinessService.instance.clearCache();
    _fetchBusinesses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Businesses'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: _categories.map((c) => Tab(text: c)).toList(),
        ),
      ),
      body: Column(
        children: [
          // Location search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Column(
              children: [
                TextField(
                  controller: _locCtrl,
                  onChanged: _onLocChanged,
                  onSubmitted: (v) {
                    setState(() {
                      _location = v;
                      _suggestions = [];
                    });
                    GooglePlacesBusinessService.instance.clearCache();
                    _fetchBusinesses();
                  },
                  decoration: InputDecoration(
                    hintText: 'Enter any place in Sri Lanka…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () {
                        GooglePlacesBusinessService.instance.clearCache();
                        _fetchBusinesses();
                      },
                    ),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                ),
                if (_suggestions.isNotEmpty)
                  Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(12),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount:
                          _suggestions.length > 5 ? 5 : _suggestions.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final s = _suggestions[i];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.location_on,
                              color: Color(0xFF1976D2), size: 18),
                          title: Text(s.mainText,
                              style: const TextStyle(fontSize: 14)),
                          subtitle: s.secondaryText.isNotEmpty
                              ? Text(s.secondaryText,
                                  style: const TextStyle(fontSize: 12))
                              : null,
                          onTap: () => _selectSuggestion(s),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Business list
          Expanded(
            child: _loading
                ? _buildShimmer()
                : _error.isNotEmpty
                    ? _buildError()
                    : _businesses.isEmpty
                        ? _buildEmpty()
                        : TabBarView(
                            controller: _tabCtrl,
                            children: _categories
                                .map((_) => _buildList())
                                .toList(),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() => ListView.builder(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: _businesses.length,
        itemBuilder: (_, i) =>
            _BusinessCard(business: _businesses[i]),
      );

  Widget _buildShimmer() => ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: 6,
        itemBuilder: (_, __) => Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            height: 100,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );

  Widget _buildError() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('Could not load businesses.'),
            const SizedBox(height: 8),
            Text(_error,
                style:
                    const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
                onPressed: _fetchBusinesses,
                child: const Text('Retry')),
          ],
        ),
      );

  Widget _buildEmpty() => const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront_outlined, size: 48, color: Colors.grey),
            SizedBox(height: 12),
            Text('No businesses found for this location.'),
            SizedBox(height: 6),
            Text('Try a different category or destination.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      );
}

// ── Business Card ─────────────────────────────────────────────────────────────

class _BusinessCard extends StatelessWidget {
  final PlaceBusiness business;
  const _BusinessCard({required this.business});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final openNow = business.openNow;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(14)),
            child: business.photoUrl != null
                ? CachedNetworkImage(
                    imageUrl: business.photoUrl!,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(height: 150, color: Colors.white),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      height: 100,
                      color: Colors.grey[200],
                      child: Center(
                          child: Text(business.emoji,
                              style: const TextStyle(fontSize: 40))),
                    ),
                  )
                : Container(
                    height: 100,
                    color: Colors.grey[200],
                    child: Center(
                        child: Text(business.emoji,
                            style: const TextStyle(fontSize: 40))),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(business.name,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                  ),
                  if (openNow != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: openNow ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(10)),
                      child: Text(openNow ? 'Open' : 'Closed',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11)),
                    ),
                ]),
                const SizedBox(height: 4),
                Text(business.type,
                    style: TextStyle(
                        color: Colors.grey[600], fontSize: 12)),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.star, color: Colors.amber, size: 14),
                  const SizedBox(width: 3),
                  Text(business.rating.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 13)),
                  Text(' (${business.totalRatings})',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[500])),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.location_on_outlined,
                      size: 13, color: Colors.grey),
                  const SizedBox(width: 3),
                  Expanded(
                      child: Text(business.address,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis)),
                ]),
                if (business.phone != null || business.website != null)
                  const SizedBox(height: 8),
                Row(children: [
                  if (business.phone != null)
                    TextButton.icon(
                      onPressed: () =>
                          _launchUrl('tel:${business.phone}'),
                      icon: const Icon(Icons.phone, size: 14),
                      label: const Text('Call',
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          minimumSize: Size.zero),
                    ),
                  if (business.website != null)
                    TextButton.icon(
                      onPressed: () =>
                          _launchUrl(business.website!),
                      icon: const Icon(Icons.language, size: 14),
                      label: const Text('Website',
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          minimumSize: Size.zero),
                    ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}