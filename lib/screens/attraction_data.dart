/// Shared attraction data used by HomeScreen and AttractionDetailScreen.
/// Keys must match EXACTLY what is passed as attractionKey to AttractionDetailScreen.
library;

final Map<String, Map<String, dynamic>> attractionData = {
  "Sigiriya": {
    "title": "Sigiriya Rock Fortress",
    "image": "assets/images/sigiriya.jpg",
    "description":
        "Sigiriya is an ancient rock fortress and palace ruin surrounded by the remains of an extensive network of gardens, reservoirs, and other structures. Rising 200m above the surrounding plains, this 5th-century marvel is one of Sri Lanka's most iconic landmarks and a UNESCO World Heritage Site.",
    "thingsToDo": [
      "Climb the rock to the summit palace ruins",
      "View the famous Sigiriya Frescoes halfway up",
      "Explore the Water Gardens & Boulder Gardens at the base",
      "Visit the Mirror Wall with ancient graffiti",
      "Spot wildlife including monitor lizards and butterflies",
    ],
    "ticketPrice": "USD 30 foreigner\nLKR 50 local",
    "openingHours": "7:00 AM – 5:30 PM\nOpen daily",
    "tips": [
      "Arrive before 7:30 AM to beat the crowd and the midday heat.",
      "Wear comfortable closed-toe shoes — the metal staircases near the top are steep.",
      "The full climb takes around 45 minutes one way.",
      "Photography is best in morning light from the south side of the rock.",
      "Carry at least 1.5 litres of water — there are no shops on the rock.",
    ],
    "latitude": 7.9570,
    "longitude": 80.7603,
  },
  "Ella": {
    "title": "Nine Arches Bridge, Ella",
    "image": "assets/images/ella.jpg",
    "description":
        "The Nine Arches Bridge in Ella is one of the most iconic railway bridges in Sri Lanka, built entirely without steel during British colonial rule. Surrounded by lush tea plantations and jungle, it is a favourite subject for photographers and train enthusiasts alike.",
    "thingsToDo": [
      "Watch the train cross the bridge from the jungle viewpoint",
      "Hike up Little Adam's Peak for panoramic hill-country views",
      "Walk the Ella Gap trail at sunrise",
      "Take the scenic train ride from Ella to Kandy",
      "Visit a working tea factory and taste fresh Ceylon tea",
    ],
    "ticketPrice": "Free entry to the bridge\nTrain tickets: LKR 200–800",
    "openingHours": "Open all day\nTrains pass at ~9 AM, 11 AM & 3 PM",
    "tips": [
      "Arrive 15 minutes before the scheduled train time to secure a good spot.",
      "The best viewpoint is from the south side, accessible via a short jungle path.",
      "Be careful — the railway tracks are active; never stand on them.",
      "Bring a wide-angle lens for the best full-bridge shot.",
    ],
    "latitude": 6.8667,
    "longitude": 81.0466,
  },
  "Mirissa": {
    "title": "Mirissa Beach",
    "image": "assets/images/mirissa.jpg",
    "description":
        "Mirissa is a laid-back beach town on Sri Lanka's south coast, famous for its golden crescent beach, excellent surf breaks, and world-class whale watching. It is one of the best places on earth to see blue whales in the wild.",
    "thingsToDo": [
      "Relax on the golden crescent beach",
      "Join a blue whale and dolphin watching boat tour",
      "Surf at the break near Parrot Rock",
      "Climb Parrot Rock for a panoramic sunset view",
      "Enjoy fresh seafood at beachfront restaurants",
    ],
    "ticketPrice": "Beach is free\nWhale watching: LKR 3,500–5,000 per person",
    "openingHours": "Beach: all day\nWhale tours: depart 6:30 AM",
    "tips": [
      "Book whale watching tours at least one day in advance — they fill up fast.",
      "The best whale season is November to April.",
      "Apply SPF 50+ sunscreen — UV levels are extreme on the south coast.",
      "Morning visits are best for calm seas and wildlife sightings.",
    ],
    "latitude": 5.9483,
    "longitude": 80.4716,
  },
  "Galle": {
    "title": "Galle Fort",
    "image": "assets/images/gallefort.jpg",
    "description":
        "Galle Fort is a UNESCO World Heritage Site on Sri Lanka's south-western tip, built first by the Portuguese in 1588 and extensively fortified by the Dutch in the 17th century. Its cobbled streets are lined with colonial architecture, boutique hotels, art galleries, cafes, and jewellery shops — all enclosed within massive ocean-facing ramparts.",
    "thingsToDo": [
      "Walk the full circuit of the ocean ramparts at sunset",
      "Visit the Dutch Reformed Church (1755) and the lighthouse",
      "Browse boutique shops, art galleries, and gem stores inside the fort",
      "Visit the Galle National Museum for colonial history",
      "Enjoy coffee and waffles at a rooftop cafe overlooking the Indian Ocean",
    ],
    "ticketPrice": "Free entry to the fort\nMuseum: LKR 300 foreigner / LKR 30 local",
    "openingHours": "Fort: all day\nMuseum: 9 AM – 5 PM (closed Mondays)",
    "tips": [
      "Visit early morning (before 9 AM) or after 4 PM to avoid the midday heat on the ramparts.",
      "Wear comfortable walking shoes — the fort's cobbled streets are uneven.",
      "The lighthouse provides the best sunset photo spot in the fort.",
      "Watch out for strong coastal winds on the ramparts — hold on to hats and loose items.",
      "Many gem shops inside the fort offer free tours — ask before buying.",
    ],
    "latitude": 6.0535,
    "longitude": 80.2210,
  },
  "Nuwara Eliya": {
    "title": "Horton Plains National Park",
    "image": "assets/images/hortonplace.jpg",
    "description":
        "Horton Plains National Park is a stunning highland plateau and UNESCO World Heritage Site at 2,100m above sea level. Famous for its dramatic World's End cliff — a sheer 870m drop — and Baker's Falls, it is also one of the best places in Sri Lanka to spot endemic wildlife including sambar deer, purple-faced langurs, and the elusive leopard.",
    "thingsToDo": [
      "Walk the 9 km circular trail to World's End cliff and Baker's Falls",
      "Photograph the breathtaking 870m sheer drop at World's End",
      "See Baker's Falls — a beautiful 20m waterfall in the cloud forest",
      "Spot endemic wildlife: sambar deer, purple-faced langur monkeys, and rare birds",
      "Visit the mini-world's end for a less crowded alternative viewpoint",
    ],
    "ticketPrice": "USD 25 foreigner\nLKR 60 local\n(entrance fee at the gate)",
    "openingHours": "6:00 AM – 6:00 PM\nOpen daily (last entry 4 PM)",
    "tips": [
      "Arrive at 6 AM sharp — the views at World's End are clear in the morning before clouds roll in by 10 AM.",
      "Wear warm, windproof layers — temperatures can drop to 10°C even in the day.",
      "Carry water and snacks for the full 9 km loop (takes 3–4 hours).",
      "Wear sturdy walking shoes — the trail gets muddy after rain.",
      "Do NOT feed the deer — they approach visitors but feeding is banned.",
    ],
    "latitude": 6.8020,
    "longitude": 80.8037,
  },
  "Yala": {
    "title": "Yala National Park",
    "image": "assets/images/yala.jpg",
    "description":
        "Yala National Park is Sri Lanka's most visited and second largest national park, covering 979 km² of scrub jungle, grasslands, lagoons, and coastline. It has one of the highest leopard densities in the world, along with wild elephants, sloth bears, crocodiles, and over 200 species of birds. A jeep safari here is an unforgettable experience.",
    "thingsToDo": [
      "Go on a guided jeep safari — the best way to spot leopards",
      "Watch elephants bathing at the Maha Seruwa lake at dusk",
      "Bird watching at the coastal lagoons (flamingos, painted storks, eagles)",
      "Visit the Sithulpawwa rock temple inside the park",
      "Photography of leopards, sloth bears, and saltwater crocodiles",
    ],
    "ticketPrice": "Park entry: USD 15 foreigner\nJeep safari: LKR 8,000–15,000\n(prices vary by operator)",
    "openingHours": "6:00 AM – 6:00 PM\nClosed September (annual closure)",
    "tips": [
      "Book a reputable jeep safari operator a day in advance — avoid touts at the gate.",
      "The best leopard sightings are in the early morning (6–9 AM) and late afternoon (3–6 PM).",
      "Bring a telephoto lens (200mm+) and binoculars.",
      "Carry sufficient water — it gets extremely hot inside the park (35°C+).",
      "Block 5 (the zone closest to the coast) is least crowded and excellent for birds.",
    ],
    "latitude": 6.3728,
    "longitude": 81.5197,
  },
};