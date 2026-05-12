// ────────────────────────────────────────────────────────────────────────────
//  batch_hotels_model.dart
//  Models for batch hotels API response
// ────────────────────────────────────────────────────────────────────────────

/// Amenity sub-model for hotel property
class Amenity {
  final String id;
  final String name;
  final String? icon;

  const Amenity({
    required this.id,
    required this.name,
    this.icon,
  });

  factory Amenity.fromJson(Map<String, dynamic> json) {
    return Amenity(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      icon: json['icon'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
      };
}

/// Address sub-model for hotel property
class HotelAddress {
  final String city;
  final String state;
  final String country;
  final double latitude;
  final double longitude;

  const HotelAddress({
    required this.city,
    required this.state,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  factory HotelAddress.fromJson(Map<String, dynamic> json) {
    return HotelAddress(
      city: json['city'] as String? ?? '',
      state: json['state'] as String? ?? '',
      country: json['country'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'city': city,
        'state': state,
        'country': country,
        'latitude': latitude,
        'longitude': longitude,
      };
}

/// A hotel property from batch hotels API
class BatchHotelProperty {
  final String id;
  final String propertyCode;
  final String propertyName;
  final String propertyEmail;
  final String propertyContact;
  final double starRating;
  final String description;
  final List<String> image;
  final HotelAddress address;
  final String? propertyType;
  final String? propertyCategory;
  final List<Amenity> amenities;

  const BatchHotelProperty({
    required this.id,
    required this.propertyCode,
    required this.propertyName,
    required this.propertyEmail,
    required this.propertyContact,
    required this.starRating,
    required this.description,
    required this.image,
    required this.address,
    this.propertyType,
    this.propertyCategory,
    required this.amenities,
  });

  factory BatchHotelProperty.fromJson(Map<String, dynamic> json) {
    return BatchHotelProperty(
      id: json['id'] as String? ?? '',
      propertyCode: json['propertyCode'] as String? ?? '',
      propertyName: json['propertyName'] as String? ?? '',
      propertyEmail: json['propertyEmail'] as String? ?? '',
      propertyContact: json['propertyContact'] as String? ?? '',
      starRating: (json['starRating'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String? ?? '',
      image: (json['image'] as List?)?.map((e) => e.toString()).toList() ?? [],
      address: HotelAddress.fromJson(json['address'] as Map<String, dynamic>? ?? {}),
      propertyType: json['propertyType'] as String?,
      propertyCategory: json['propertyCategory'] as String?,
      amenities: (json['amenities'] as List?)
          ?.map((e) => Amenity.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'propertyCode': propertyCode,
        'propertyName': propertyName,
        'propertyEmail': propertyEmail,
        'propertyContact': propertyContact,
        'starRating': starRating,
        'description': description,
        'image': image,
        'address': address.toJson(),
        'propertyType': propertyType,
        'propertyCategory': propertyCategory,
        'amenities': amenities.map((e) => e.toJson()).toList(),
      };

  /// Get the first image URL
  String? get heroImageUrl => image.isNotEmpty ? image.first : null;

  /// Get formatted address string
  String get fullAddress {
    final parts = <String>[];
    if (address.city.isNotEmpty) parts.add(address.city);
    if (address.state.isNotEmpty && address.state != address.city) {
      parts.add(address.state);
    }
    if (address.country.isNotEmpty) parts.add(address.country);
    return parts.join(', ');
  }
}

/// Pagination data
class BatchPagination {
  final int totalCount;
  final int currentPage;
  final int totalPages;
  final int pageSize;

  const BatchPagination({
    required this.totalCount,
    required this.currentPage,
    required this.totalPages,
    required this.pageSize,
  });

  factory BatchPagination.fromJson(Map<String, dynamic> json) {
    return BatchPagination(
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 1,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
    );
  }

  Map<String, dynamic> toJson() => {
        'totalCount': totalCount,
        'currentPage': currentPage,
        'totalPages': totalPages,
        'pageSize': pageSize,
      };

  /// Check if there are more pages
  bool get hasNextPage => currentPage < totalPages;

  /// Check if this is the first page
  bool get isFirstPage => currentPage <= 1;
}

/// Batch hotels API response wrapper
class BatchHotelsResponse {
  final List<BatchHotelProperty> properties;
  final BatchPagination pagination;

  const BatchHotelsResponse({
    required this.properties,
    required this.pagination,
  });

  factory BatchHotelsResponse.fromJson(Map<String, dynamic> json) {
    final propertiesList = (json['properties'] as List?) ?? [];
    final paginationData = json['pagination'] as Map<String, dynamic>? ?? {};

    return BatchHotelsResponse(
      properties: propertiesList
          .map((e) => BatchHotelProperty.fromJson(e as Map<String, dynamic>))
          .toList(),
      pagination: BatchPagination.fromJson(paginationData),
    );
  }

  Map<String, dynamic> toJson() => {
        'properties': properties.map((e) => e.toJson()).toList(),
        'pagination': pagination.toJson(),
      };
}

/// Filter state for batch hotels
class HotelFilters {
  final String searchQuery;
  final String? city;
  final String? country;
  final List<double> starRatings;
  final List<String> propertyTypes;
  final List<String> propertyCategories;
  final List<String> amenities;

  const HotelFilters({
    this.searchQuery = '',
    this.city,
    this.country,
    this.starRatings = const [],
    this.propertyTypes = const [],
    this.propertyCategories = const [],
    this.amenities = const [],
  });

  HotelFilters copyWith({
    String? searchQuery,
    String? city,
    String? country,
    List<double>? starRatings,
    List<String>? propertyTypes,
    List<String>? propertyCategories,
    List<String>? amenities,
  }) {
    return HotelFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      city: city ?? this.city,
      country: country ?? this.country,
      starRatings: starRatings ?? this.starRatings,
      propertyTypes: propertyTypes ?? this.propertyTypes,
      propertyCategories: propertyCategories ?? this.propertyCategories,
      amenities: amenities ?? this.amenities,
    );
  }

  /// Check if any filter is active
  bool get hasActiveFilters =>
      searchQuery.isNotEmpty ||
      (city != null && city!.isNotEmpty) ||
      (country != null && country!.isNotEmpty) ||
      starRatings.isNotEmpty ||
      propertyTypes.isNotEmpty ||
      propertyCategories.isNotEmpty ||
      amenities.isNotEmpty;

  /// Clear all filters
  HotelFilters clear() => const HotelFilters();
}
