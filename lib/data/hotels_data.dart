// ────────────────────────────────────────────────────────────────────────────
//  hotels_data.dart
//  Static hotel & group data derived from config.json
// ────────────────────────────────────────────────────────────────────────────

/// A single hotel property.
class HotelData {
  final String id;
  final String code;
  final String name;
  final String slug;
  final String type; // "HOTEL" | "GROUP"
  final String logoUrl;
  final String heroImageUrl;
  final String splashImageUrl;
  final String primaryColor;
  final String secondaryColor;
  final String address;
  final String phone;
  final String aboutDescription;
  final List<String> amenities;

  const HotelData({
    required this.id,
    required this.code,
    required this.name,
    required this.slug,
    required this.type,
    required this.logoUrl,
    required this.heroImageUrl,
    required this.splashImageUrl,
    required this.primaryColor,
    required this.secondaryColor,
    required this.address,
    required this.phone,
    required this.aboutDescription,
    required this.amenities,
  });

  /// Build from a raw config.json child-hotel map OR the flat static kHotelsJson format.
  factory HotelData.fromMap(Map<String, dynamic> m) {
    // Flat static format (kHotelsJson) — top-level keys take priority
    if (m.containsKey('heroImageUrl') || m.containsKey('logoUrl') && !m.containsKey('config')) {
      return HotelData(
        id: m['id']?.toString() ?? '',
        code: m['code']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        slug: m['slug']?.toString() ?? '',
        type: m['type']?.toString() ?? 'HOTEL',
        logoUrl: (m['logoUrl'] as String? ?? '').trim(),
        heroImageUrl: (m['heroImageUrl'] as String? ?? '').trim(),
        splashImageUrl: (m['splashImageUrl'] as String? ?? '').trim(),
        primaryColor: m['primaryColor']?.toString() ?? '#0D5399',
        secondaryColor: m['secondaryColor']?.toString() ?? '#ad9064',
        address: (m['address'] as String? ?? '').trim(),
        phone: (m['phone'] as String? ?? '').trim(),
        aboutDescription: (m['aboutDescription'] as String? ?? '').trim(),
        amenities: (m['amenities'] as List? ?? [])
            .map((a) => a.toString().trim())
            .where((l) => l.isNotEmpty)
            .toList(),
      );
    }

    // Nested config format (from API / config.json)
    final cfg = (m['config'] as Map<String, dynamic>? ?? {});
    final branding = (cfg['branding'] as Map<String, dynamic>? ?? {});
    final contact = (cfg['contact'] as Map<String, dynamic>? ?? {});
    final about = (cfg['about'] as Map<String, dynamic>? ?? {});
    final amenitiesRaw = (cfg['amenities'] as List? ?? []);

    // Hero banner image
    final sections = (cfg['home']?['sections'] as List? ?? []);
    String heroImg = '';
    for (final s in sections) {
      if (s is Map && s['type'] == 'heroBanner') {
        heroImg = (s['data']?['image'] as String? ?? '').trim();
        break;
      }
    }

    return HotelData(
      id: m['id']?.toString() ?? '',
      code: m['code']?.toString() ?? '',
      name: m['name']?.toString() ?? '',
      slug: m['slug']?.toString() ?? '',
      type: m['type']?.toString() ?? 'HOTEL',
      logoUrl: (branding['logo'] as String? ?? '').trim(),
      heroImageUrl: heroImg,
      splashImageUrl: (branding['splashImage'] as String? ?? '').trim(),
      primaryColor: branding['primaryColor']?.toString() ?? '#0D5399',
      secondaryColor: branding['secondaryColor']?.toString() ?? '#ad9064',
      address: (contact['address'] as String? ?? '').trim(),
      phone: (contact['phone'] as String? ?? '').trim(),
      aboutDescription: (about['description'] as String? ?? '').trim(),
      amenities: amenitiesRaw
          .map((a) => (a['label'] as String? ?? '').trim())
          .where((l) => l.isNotEmpty)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'slug': slug,
        'type': type,
        'logoUrl': logoUrl,
        'heroImageUrl': heroImageUrl,
        'splashImageUrl': splashImageUrl,
        'primaryColor': primaryColor,
        'secondaryColor': secondaryColor,
        'address': address,
        'phone': phone,
        'aboutDescription': aboutDescription,
        'amenities': amenities,
      };
}

/// A hotel group that contains one or more HotelData properties.
class HotelGroupData {
  final String id;
  final String code;
  final String name;
  final String slug;
  final String logoUrl;
  final String heroImageUrl;
  final String heroSubtitle;
  final String primaryColor;
  final List<HotelData> hotels;

  const HotelGroupData({
    required this.id,
    required this.code,
    required this.name,
    required this.slug,
    required this.logoUrl,
    required this.heroImageUrl,
    required this.heroSubtitle,
    required this.primaryColor,
    required this.hotels,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'slug': slug,
        'logoUrl': logoUrl,
        'heroImageUrl': heroImageUrl,
        'heroSubtitle': heroSubtitle,
        'primaryColor': primaryColor,
        'hotels': hotels.map((h) => h.toJson()).toList(),
      };
}

// ──────────────────────────────────────────────────────────────────────────
//  Static data (sourced from assets/config.json)
// ──────────────────────────────────────────────────────────────────────────

/// Flat list of all individual hotel properties.
const List<Map<String, dynamic>> kHotelsJson = [
  // ── Royal Continental Hotel ──
  {
    'id': '199bca6e-548d-4f7e-b5d2-a5c674bd7c3e',
    'code': 'BQQYBF',
    'name': 'Royal Continental Hotel',
    'slug': 'royal-continental-hotel',
    'type': 'HOTEL',
    'logoUrl': 'http://res.cloudinary.com/dttazo51h/image/upload/v1770792032/SwiftRooms-Images/j35tviz01xqupjojviiy.png',
    'heroImageUrl': 'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=1200',
    'splashImageUrl': 'http://res.cloudinary.com/dttazo51h/image/upload/v1770792032/SwiftRooms-Images/j35tviz01xqupjojviiy.png',
    'primaryColor': '#0D5399',
    'secondaryColor': '#ad9064',
    'address': 'Deira City Centre, Dubai, UAE',
    'phone': '+971 4 222 5000',
    'aboutDescription': 'Royal Continental Hotel Dubai is a 4-star modern property near Dubai International Airport and the Metro, known for being a clean, comfortable, and well-located choice for business and leisure travelers.',
    'amenities': ['Cafe', 'Parking', 'Spa', 'WiFi', 'Pool', 'Gym'],
  },
  // ── Royal Continental Hotel Suites ──
  {
    'id': 'f0795175-a1ad-495e-811a-d68661669594',
    'code': 'SGI1EW',
    'name': 'Royal Continental Hotel Suites',
    'slug': 'royal-continental-suites',
    'type': 'HOTEL',
    'logoUrl': 'http://res.cloudinary.com/dttazo51h/image/upload/v1770808172/SwiftRooms-Images/e4smfwvxsxgsxyslnhna.png',
    'heroImageUrl': 'https://images.unsplash.com/photo-1582719478250-c89cae4dc85b?w=1200',
    'splashImageUrl': 'http://res.cloudinary.com/dttazo51h/image/upload/v1770808172/SwiftRooms-Images/e4smfwvxsxgsxyslnhna.png',
    'primaryColor': '#0D5399',
    'secondaryColor': '#ad9064',
    'address': 'Business Bay, Dubai, UAE',
    'phone': '+971 4 333 6000',
    'aboutDescription': 'Royal Continental Suites is an ideal starting point to discover Dubai\'s dynamic energy, where modern architecture stands side-by-side with traditional souk markets. Strategically located in Business Bay.',
    'amenities': ['Cafe', 'Parking', 'Spa', 'WiFi', 'Gym', 'Concierge'],
  },
  // ── Palm Jumeirah Resort ──
  {
    'id': 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
    'code': 'PALM01',
    'name': 'Palm Jumeirah Resort',
    'slug': 'palm-jumeirah-resort',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1542314831-068cd1dbfeeb?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1542314831-068cd1dbfeeb?w=1200',
    'primaryColor': '#2E8B57',
    'secondaryColor': '#F4A460',
    'address': 'Palm Jumeirah, Dubai, UAE',
    'phone': '+971 4 444 7000',
    'aboutDescription': 'A beachfront paradise on the iconic Palm Jumeirah. Experience world-class dining, private beaches, and breathtaking views of the Arabian Gulf.',
    'amenities': ['Beach', 'Pool', 'Spa', 'WiFi', 'Fine Dining', 'Water Sports'],
  },
  // ── Palm Garden Hotel ──
  {
    'id': 'b2c3d4e5-f6a7-8901-bcde-f12345678901',
    'code': 'PALM02',
    'name': 'Palm Garden Hotel',
    'slug': 'palm-garden-hotel',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1564501049412-61c2a3083791?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?w=1200',
    'primaryColor': '#2E8B57',
    'secondaryColor': '#F4A460',
    'address': 'Palm Jumeirah West, Dubai, UAE',
    'phone': '+971 4 444 8000',
    'aboutDescription': 'Nestled in lush tropical gardens, Palm Garden Hotel offers a serene escape with family-friendly amenities and direct beach access.',
    'amenities': ['Garden', 'Pool', 'Kids Club', 'WiFi', 'Restaurant', 'Tennis'],
  },
  // ── Palm Boutique Inn ──
  {
    'id': 'c3d4e5f6-a7b8-9012-cdef-123456789012',
    'code': 'PALM03',
    'name': 'Palm Boutique Inn',
    'slug': 'palm-boutique-inn',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1555854877-bab0e564b8d5?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1590490360182-c33d57733427?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1590490360182-c33d57733427?w=1200',
    'primaryColor': '#2E8B57',
    'secondaryColor': '#F4A460',
    'address': 'Palm Jumeirah Crescent, Dubai, UAE',
    'phone': '+971 4 444 9000',
    'aboutDescription': 'An intimate boutique property with personalized service, stylish interiors, and stunning sunset views over the Gulf.',
    'amenities': ['Rooftop Bar', 'Spa', 'WiFi', 'Concierge', 'Yoga', 'Library'],
  },
  // ── Marina Bay Hotel ──
  {
    'id': 'd4e5f6a7-b8c9-0123-def1-234567890123',
    'code': 'MARINA01',
    'name': 'Marina Bay Hotel',
    'slug': 'marina-bay-hotel',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1571003123894-1f0594d2b5d9?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1618773928121-c32242e63f39?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1618773928121-c32242e63f39?w=1200',
    'primaryColor': '#1E3A5F',
    'secondaryColor': '#C9A227',
    'address': 'Dubai Marina, Dubai, UAE',
    'phone': '+971 4 555 1000',
    'aboutDescription': 'A sleek waterfront hotel in the heart of Dubai Marina. Enjoy panoramic marina views, rooftop dining, and modern luxury.',
    'amenities': ['Marina View', 'Rooftop Pool', 'Gym', 'WiFi', 'Nightclub', 'Valet'],
  },
  // ── Marina Skyline Suites ──
  {
    'id': 'e5f6a7b8-c9d0-1234-ef12-345678901234',
    'code': 'MARINA02',
    'name': 'Marina Skyline Suites',
    'slug': 'marina-skyline-suites',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1596436889106-be35e843f974?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1578683010236-d716f9a3f461?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1578683010236-d716f9a3f461?w=1200',
    'primaryColor': '#1E3A5F',
    'secondaryColor': '#C9A227',
    'address': 'Dubai Marina Walk, Dubai, UAE',
    'phone': '+971 4 555 2000',
    'aboutDescription': 'Luxury serviced apartments with floor-to-ceiling windows, fully equipped kitchens, and access to world-class marina lifestyle.',
    'amenities': ['Kitchen', 'Pool', 'Business Center', 'WiFi', 'Housekeeping', 'Gym'],
  },
  // ── Downtown Grand Hotel ── (standalone)
  {
    'id': 'f6a7b8c9-d0e1-2345-f123-456789012345',
    'code': 'DWNT01',
    'name': 'Downtown Grand Hotel',
    'slug': 'downtown-grand-hotel',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1564501049412-61c2a3083791?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=1200',
    'primaryColor': '#8B0000',
    'secondaryColor': '#DAA520',
    'address': 'Downtown Dubai, UAE',
    'phone': '+971 4 666 3000',
    'aboutDescription': 'Steps away from the Burj Khalifa and Dubai Mall. Downtown Grand offers unparalleled access to the city\'s most iconic landmarks.',
    'amenities': ['Burj View', 'Pool', 'Spa', 'WiFi', 'Shopping', 'Fine Dining'],
  },
  // ── Desert Oasis Resort ── (standalone)
  {
    'id': 'a7b8c9d0-e1f2-3456-a234-567890123456',
    'code': 'DSRT01',
    'name': 'Desert Oasis Resort',
    'slug': 'desert-oasis-resort',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1540541338287-41700207dee6?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1540541338287-41700207dee6?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1540541338287-41700207dee6?w=1200',
    'primaryColor': '#D2691E',
    'secondaryColor': '#F5DEB3',
    'address': 'Al Marmoom Desert, Dubai, UAE',
    'phone': '+971 4 777 4000',
    'aboutDescription': 'An authentic desert retreat with Bedouin-inspired luxury tents, camel rides, stargazing, and traditional Emirati hospitality.',
    'amenities': ['Desert Safari', 'Campfire', 'Spa', 'WiFi', 'Stargazing', 'Camel Rides'],
  },
  // ── Creek Heritage Hotel ── (standalone)
  {
    'id': 'b8c9d0e1-f2a3-4567-b345-678901234567',
    'code': 'CREEK01',
    'name': 'Creek Heritage Hotel',
    'slug': 'creek-heritage-hotel',
    'type': 'HOTEL',
    'logoUrl': 'https://images.unsplash.com/photo-1563911302283-d2bc129e7c1f?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1563911302283-d2bc129e7c1f?w=1200',
    'splashImageUrl': 'https://images.unsplash.com/photo-1563911302283-d2bc129e7c1f?w=1200',
    'primaryColor': '#4B0082',
    'secondaryColor': '#FFD700',
    'address': 'Al Seef, Dubai Creek, UAE',
    'phone': '+971 4 888 5000',
    'aboutDescription': 'A charming heritage property along Dubai Creek, blending traditional Arabian architecture with modern comforts and waterfront dining.',
    'amenities': ['Waterfront', 'Heritage Tours', 'WiFi', 'Spa', 'Restaurant', 'Museum'],
  },
];

/// Grouped hotel data — multiple groups.
const List<Map<String, dynamic>> kHotelGroupsJson = [
  // ── Royal Continental Group ──
  {
    'id': '68ec299b-ef28-477b-a4c4-0fabbb1d8844',
    'code': 'RCGROUP',
    'name': 'Royal Continental Hotels & Suites',
    'slug': 'royal-continental-group',
    'logoUrl': 'http://res.cloudinary.com/dttazo51h/image/upload/v1770808172/SwiftRooms-Images/e4smfwvxsxgsxyslnhna.png',
    'heroImageUrl': 'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=1200',
    'heroSubtitle': 'Stay in the Heart of Dubai',
    'primaryColor': '#0D5399',
    'hotelIds': [
      '199bca6e-548d-4f7e-b5d2-a5c674bd7c3e',
      'f0795175-a1ad-495e-811a-d68661669594',
    ],
  },
  // ── Palm Hospitality Group ──
  {
    'id': '79fd3aac-f039-588c-b5d5-1abcdd2e9955',
    'code': 'PALMGRP',
    'name': 'Palm Hospitality Collection',
    'slug': 'palm-hospitality-group',
    'logoUrl': 'https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1542314831-068cd1dbfeeb?w=1200',
    'heroSubtitle': 'Paradise on the Palm',
    'primaryColor': '#2E8B57',
    'hotelIds': [
      'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
      'b2c3d4e5-f6a7-8901-bcde-f12345678901',
      'c3d4e5f6-a7b8-9012-cdef-123456789012',
    ],
  },
  // ── Marina Luxury Group ──
  {
    'id': '8a0e4bbd-014a-699d-c6e6-2bcdee3f0a66',
    'code': 'MARGRP',
    'name': 'Marina Luxury Collection',
    'slug': 'marina-luxury-group',
    'logoUrl': 'https://images.unsplash.com/photo-1571003123894-1f0594d2b5d9?w=200',
    'heroImageUrl': 'https://images.unsplash.com/photo-1618773928121-c32242e63f39?w=1200',
    'heroSubtitle': 'Waterfront Elegance Redefined',
    'primaryColor': '#1E3A5F',
    'hotelIds': [
      'd4e5f6a7-b8c9-0123-def1-234567890123',
      'e5f6a7b8-c9d0-1234-ef12-345678901234',
    ],
  },
];

// ──────────────────────────────────────────────────────────────────────────
//  Helper accessors
// ──────────────────────────────────────────────────────────────────────────

/// All hotels as typed objects.
final List<HotelData> kAllHotels =
    kHotelsJson.map((m) => HotelData.fromMap(m)).toList();

/// Helper: find hotel by id.
HotelData? hotelById(String id) {
  try {
    return kAllHotels.firstWhere((h) => h.id == id);
  } catch (_) {
    return null;
  }
}

/// Helper: find hotel by code.
HotelData? hotelByCode(String code) {
  try {
    return kAllHotels.firstWhere((h) => h.code == code);
  } catch (_) {
    return null;
  }
}

/// Build groups with resolved hotel references.
List<HotelGroupData> buildGroups() {
  return kHotelGroupsJson.map((g) {
    final ids = (g['hotelIds'] as List).cast<String>();
    final hotels = ids.map(hotelById).whereType<HotelData>().toList();
    return HotelGroupData(
      id: g['id'] as String,
      code: g['code'] as String,
      name: g['name'] as String,
      slug: g['slug'] as String,
      logoUrl: g['logoUrl'] as String,
      heroImageUrl: g['heroImageUrl'] as String,
      heroSubtitle: g['heroSubtitle'] as String,
      primaryColor: g['primaryColor'] as String,
      hotels: hotels,
    );
  }).toList();
}

final List<HotelGroupData> kAllGroups = buildGroups();

/// Get all hotels that are NOT part of any group (standalone hotels).
List<HotelData> getStandaloneHotels() {
  final groupHotelIds = kAllGroups
      .expand((g) => g.hotels)
      .map((h) => h.id)
      .toSet();
  return kAllHotels.where((h) => !groupHotelIds.contains(h.id)).toList();
}

/// Get hotels related to the given hotel:
/// - If the hotel belongs to a group → returns all hotels in that group.
/// - If the hotel is standalone → returns a single-element list with just that hotel.
List<HotelData> getRelatedHotels(String hotelId) {
  for (final group in kAllGroups) {
    if (group.hotels.any((h) => h.id == hotelId)) {
      return group.hotels;
    }
  }
  final standalone = hotelById(hotelId);
  return standalone != null ? [standalone] : [];
}

