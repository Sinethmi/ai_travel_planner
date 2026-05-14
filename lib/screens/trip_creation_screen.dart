import 'package:flutter/material.dart';
import 'itinerary_screen.dart';
import '../services/analytics_service.dart';

class TripCreationScreen extends StatefulWidget {
  const TripCreationScreen({super.key});

  @override
  State<TripCreationScreen> createState() => _TripCreationScreenState();
}

class _TripCreationScreenState extends State<TripCreationScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController destinationController = TextEditingController();

  DateTime? startDate;
  DateTime? endDate;
  int tripDays = 0;

  String? selectedBudget;
  String? selectedTravelStyle;

  // ── All Sri Lanka destinations ─────────────────────────────────────────────
  final List<String> allDestinations = const [
    "Sigiriya",
    "Ella",
    "Kandy",
    "Mirissa",
    "Galle",
    "Colombo",
    "Nuwara Eliya",
    "Trincomalee",
    "Arugam Bay",
    "Yala",
    "Anuradhapura",
    "Polonnaruwa",
    "Dambulla",
    "Bentota",
    "Hikkaduwa",
    "Jaffna",
    "Hambantota",
    "Ratnapura",
    "Matara",
    "Negombo",
    "Badulla",
    "Monaragala",
    "Ampara",
    "Batticaloa",
    "Mannar",
    "Vavuniya",
    "Mullaitivu",
    "Kilinochchi",
    "Puttalam",
    "Kurunegala",
    "Kegalle",
    "Kalutara",
    "Unawatuna",
    "Weligama",
    "Tangalle",
    "Dikwella",
    "Koggala",
    "Horton Plains",
    "Adams Peak",
    "Knuckles Range",
    "Minneriya",
    "Udawalawe",
    "Bundala",
    "Sinharaja",
    "Haputale",
    "Bandarawela",
    "Nuwara Eliya",
    "Hatton",
    "Maskeliya",
    "Kitulgala",
    "Pidurutalagala",
    "Wilpattu",
    "Pasikuda",
    "Nilaveli",
    "Uppuveli",
    "Rekawa",
    "Mulkirigala",
    "Tissamaharama",
    "Kataragama",
    "Embilipitiya",
    "Lunugamvehera",
  ];

  // Destinations selected as chips
  final List<String> selectedDestinations = [];

  // Filtered list shown in autocomplete dropdown
  List<String> filteredSuggestions = [];
  bool showSuggestions = false;

  // ── Budget options ─────────────────────────────────────────────────────────
  final List<Map<String, String>> budgetOptions = const [
    {"label": "Budget", "sub": "< \$300"},
    {"label": "Mid-Range", "sub": "\$300–\$700"},
    {"label": "Luxury", "sub": "> \$700"},
  ];

  // ── Travel style options ───────────────────────────────────────────────────
  final List<Map<String, String>> travelStyles = const [
    {"label": "Adventure", "emoji": "🧗"},
    {"label": "Relaxation", "emoji": "🏖️"},
    {"label": "Cultural", "emoji": "🏛️"},
    {"label": "Family", "emoji": "👨‍👩‍👧"},
    {"label": "Luxury", "emoji": "✨"},
    {"label": "Wildlife", "emoji": "🦁"},
    {"label": "Backpacker", "emoji": "🎒"},
    {"label": "Romantic", "emoji": "💑"},
  ];

  // ── Helpers ────────────────────────────────────────────────────────────────
  void calculateTripDays() {
    if (startDate != null && endDate != null) {
      if (endDate!.isBefore(startDate!)) {
        setState(() => tripDays = 0);
        return;
      }
      setState(
          () => tripDays = endDate!.difference(startDate!).inDays + 1);
    }
  }

  Future<void> pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => startDate = picked);
      calculateTripDays();
    }
  }

  Future<void> pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: startDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => endDate = picked);
      calculateTripDays();
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return "Select";
    return "${dt.day.toString().padLeft(2, '0')}/"
        "${dt.month.toString().padLeft(2, '0')}/"
        "${dt.year}";
  }

  void _onDestinationInput(String value) {
    if (value.length < 2) {
      setState(() {
        filteredSuggestions = [];
        showSuggestions = false;
      });
      return;
    }
    setState(() {
      filteredSuggestions = allDestinations
          .where((d) => d.toLowerCase().contains(value.toLowerCase()))
          .take(6)
          .toList();
      showSuggestions = filteredSuggestions.isNotEmpty;
    });
  }

  void _addDestination(String dest) {
    if (!selectedDestinations.contains(dest)) {
      setState(() {
        selectedDestinations.add(dest);
      });
    }
    destinationController.clear();
    setState(() {
      filteredSuggestions = [];
      showSuggestions = false;
    });
  }

  void _removeDestination(String dest) {
    setState(() => selectedDestinations.remove(dest));
  }

  Future<void> _generateTrip() async {
    if (nameController.text.trim().isEmpty) {
      _showSnack("Please enter your name");
      return;
    }
    if (selectedDestinations.isEmpty) {
      _showSnack("Please select at least one destination");
      return;
    }
    if (startDate == null || endDate == null) {
      _showSnack("Please select start and end dates");
      return;
    }
    if (endDate!.isBefore(startDate!)) {
      _showSnack("End date cannot be before start date");
      return;
    }
    if (selectedBudget == null) {
      _showSnack("Please select a budget range");
      return;
    }
    if (selectedTravelStyle == null) {
      _showSnack("Please select a travel style");
      return;
    }

    // ── Analytics: log itinerary generation ──────────────────────────────
    await AnalyticsService.instance.logItineraryGenerated(
      destinations: selectedDestinations,
      days: tripDays,
      budget: selectedBudget!,
      travelStyle: selectedTravelStyle!,
    );

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItineraryScreen(
          name: nameController.text.trim(),
          destinations: selectedDestinations,
          startDate: startDate!,
          endDate: endDate!,
          budget: selectedBudget!,
          travelStyle: selectedTravelStyle!,
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    nameController.dispose();
    destinationController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage("assets/images/bg2.jpg"),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Custom App Bar ───────────────────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: Colors.white38, width: 1),
                        ),
                        child: const Icon(Icons.arrow_back,
                            color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                ),
              ),

              // ── Scrollable form ──────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero text
                      const Text(
                        "Create Now ✈️",
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Plan your dream travel experience!",
                        style: TextStyle(
                            fontSize: 15, color: Colors.white70),
                      ),
                      const SizedBox(height: 22),

                      // ── Name field ───────────────────────────────────────
                      _sectionLabel("Your Name"),
                      const SizedBox(height: 8),
                      _whiteField(
                        controller: nameController,
                        hint: "e.g. Kamal Perera",
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 20),

                      // ── Destination field with autocomplete ──────────────
                      _sectionLabel("Destinations"),
                      const SizedBox(height: 8),

                      // Selected destination chips
                      if (selectedDestinations.isNotEmpty) ...[
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: selectedDestinations.map((dest) {
                            return Chip(
                              label: Text(dest,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F4A3D))),
                              backgroundColor:
                                  const Color(0xFFF4A829),
                              deleteIcon: const Icon(Icons.close,
                                  size: 14,
                                  color: Color(0xFF0F4A3D)),
                              onDeleted: () => _removeDestination(dest),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Destination text field
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.93),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: TextField(
                          controller: destinationController,
                          onChanged: _onDestinationInput,
                          decoration: InputDecoration(
                            hintText: "Type destination name...",
                            prefixIcon: const Icon(
                                Icons.location_on_outlined,
                                color: Color(0xFF1A6B5A)),
                            suffixIcon: destinationController
                                    .text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear,
                                        size: 18),
                                    onPressed: () {
                                      destinationController.clear();
                                      setState(() {
                                        filteredSuggestions = [];
                                        showSuggestions = false;
                                      });
                                    })
                                : null,
                            filled: true,
                            fillColor: Colors.transparent,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 4),
                          ),
                        ),
                      ),

                      // ── Suggestion dropdown ──────────────────────────────
                      if (showSuggestions)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children:
                                filteredSuggestions.map((dest) {
                              return InkWell(
                                onTap: () => _addDestination(dest),
                                borderRadius:
                                    BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  child: Row(
                                    children: [
                                      const Icon(
                                          Icons.location_on,
                                          color: Color(0xFF1A6B5A),
                                          size: 16),
                                      const SizedBox(width: 10),
                                      Text(dest,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: Color(0xFF1C2B27),
                                              fontWeight:
                                                  FontWeight.w500)),
                                      const Spacer(),
                                      const Icon(Icons.add_circle_outline,
                                          color: Color(0xFF1A6B5A),
                                          size: 16),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      const SizedBox(height: 20),

                      // ── Start & End Date — side by side ──────────────────
                      _sectionLabel("Travel Dates"),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          // Start date
                          Expanded(
                            child: GestureDetector(
                              onTap: pickStartDate,
                              child: _dateBox(
                                label: "Start Date",
                                value: _formatDate(startDate),
                                isSet: startDate != null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // End date
                          Expanded(
                            child: GestureDetector(
                              onTap: pickEndDate,
                              child: _dateBox(
                                label: "End Date",
                                value: _formatDate(endDate),
                                isSet: endDate != null,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Trip days indicator
                      if (tripDays > 0) ...[
                        const SizedBox(height: 10),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4A829)
                                  .withOpacity(0.9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "🗓️  $tripDays Day Trip",
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2A1500),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // ── Budget ───────────────────────────────────────────
                      _sectionLabel("Budget Range"),
                      const SizedBox(height: 10),
                      Row(
                        children: budgetOptions.map((b) {
                          final bool isSelected =
                              selectedBudget == b["label"];
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setState(
                                  () => selectedBudget = b["label"]),
                              child: AnimatedContainer(
                                duration:
                                    const Duration(milliseconds: 200),
                                margin: EdgeInsets.only(
                                    right:
                                        b != budgetOptions.last ? 10 : 0),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF1A6B5A)
                                      : Colors.white.withOpacity(0.85),
                                  borderRadius:
                                      BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF1A6B5A)
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      b["label"]!,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color(0xFF1C2B27),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      b["sub"]!,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isSelected
                                            ? Colors.white70
                                            : const Color(0xFF4A6B62),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),

                      // ── Travel Style ─────────────────────────────────────
                      _sectionLabel("Travel Style"),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 9,
                        runSpacing: 9,
                        children: travelStyles.map((style) {
                          final bool isSelected =
                              selectedTravelStyle == style["label"];
                          return GestureDetector(
                            onTap: () => setState(() =>
                                selectedTravelStyle = style["label"]),
                            child: AnimatedContainer(
                              duration:
                                  const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF1A6B5A)
                                    : Colors.white.withOpacity(0.85),
                                borderRadius:
                                    BorderRadius.circular(22),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF1A6B5A)
                                      : Colors.white38,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(style["emoji"]!,
                                      style: const TextStyle(
                                          fontSize: 14)),
                                  const SizedBox(width: 6),
                                  Text(
                                    style["label"]!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF1C2B27),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),

                      // ── AI Info message ──────────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF0F4A3D),
                              Color(0xFF1A6B5A),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFF2D9B84)
                                  .withOpacity(0.5),
                              width: 1),
                        ),
                        child: Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color:
                                    Colors.white.withOpacity(0.15),
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              child: const Center(
                                child: Text("✨",
                                    style:
                                        TextStyle(fontSize: 20)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "AI Will Auto-Generate",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    "Day-by-day activities, hotel picks, transport routes, estimated costs & weather tips based on your preferences.",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xBBFFFFFF),
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // ── Generate AI Trip button ───────────────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFFF4A829),
                            foregroundColor:
                                const Color(0xFF2A1500),
                            elevation: 6,
                            shadowColor: const Color(0xFFF4A829)
                                .withOpacity(0.5),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: _generateTrip,
                          child: const Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Text("🚀",
                                  style:
                                      TextStyle(fontSize: 20)),
                              SizedBox(width: 10),
                              Text(
                                "Generate AI Itinerary",
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Reusable widgets ────────────────────────────────────────────────────────

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        letterSpacing: 0.4,
      ),
    );
  }

  Widget _whiteField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.93),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: const Color(0xFF1A6B5A)),
          filled: true,
          fillColor: Colors.transparent,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        ),
      ),
    );
  }

  Widget _dateBox({
    required String label,
    required String value,
    required bool isSet,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
      decoration: BoxDecoration(
        color: isSet
            ? const Color(0xFF1A6B5A).withOpacity(0.85)
            : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSet ? const Color(0xFF2D9B84) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isSet
                  ? Colors.white70
                  : const Color(0xFF4A6B62),
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: isSet
                    ? Colors.white
                    : const Color(0xFF1A6B5A),
              ),
              const SizedBox(width: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isSet
                      ? Colors.white
                      : const Color(0xFF1C2B27),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}