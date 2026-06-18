// hotels_home_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/services/latest_search_service.dart';

import 'package:royalcontinent/controllers/wishlist_controller.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';
import 'package:royalcontinent/ui/home/filter_bottom_sheet.dart';
import 'package:royalcontinent/ui/home/hotel_search_bar.dart';
import 'package:royalcontinent/ui/home/shared_hotel_card.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

// ── Location model ────────────────────────────────────────────────────────────
class _Location {
  final String city;
  final String country;
  final String imageUrl;
  const _Location({
    required this.city,
    required this.country,
    required this.imageUrl,
  });
}

// ── Category model ────────────────────────────────────────────────────────────
class _Category {
  final String label;
  final IconData icon;
  final String? apiValue; // This matches propertyType from the API
  const _Category({required this.label, required this.icon, this.apiValue});
}

class HotelsHomePage extends StatefulWidget {
  const HotelsHomePage({super.key});

  @override
  State<HotelsHomePage> createState() => _HotelsHomePageState();
}

class _HotelsHomePageState extends State<HotelsHomePage> {
  final AuthController _authCtrl = Get.find<AuthController>();
  final HotelController _hotelCtrl = Get.find<HotelController>();
  final WishlistController _wishlistCtrl = Get.find<WishlistController>();

  int _activeFilterCount = 0;
  // Support multi-select category chips. Index 0 represents "All".
  Set<int> _selectedCategories = {0};
  HotelFilters _currentFilters = const HotelFilters();

  // Keep filter UI stable when navigating back.
  // No local disposal reset here (state is managed by controllers & rebuild).

  // ── Static location data ─────────────────────────────────────────────────
  static const List<_Location> _locations = [
    _Location(
      city: 'Kyoto',
      country: 'Singapore',
      imageUrl:
          'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQ4dQybk2scq35q4w1EXJdJzYv_3tFWeGMUpg&s',
    ),
    _Location(
      city: 'dkl',
      country: 'Benin',
      imageUrl:
          'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSch6211BElx-IPdJepwsdJ78nCrQVqVMKk8A&s',
    ),
    _Location(
      city: 'Bangalore',
      country: 'India',
      imageUrl:
          'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcS2RTnvMXaqYt8kaJ0pSbJGNjL13Vds19xEiQ&s',
    ),
    _Location(
      city: 'New York',
      country: 'USA',
      imageUrl:
          'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQi-On9BiwqKJUZTpuoYjHCqYfkLc9Dm4c5ng&s',
    ),
    _Location(
      city: 'Baga',
      country: 'IN',
      imageUrl:
          'https://s7ap1.scene7.com/is/image/incredibleindia/baga-beach-goa-goa-baga-beach-3-attr-hero?qlt=82&ts=1742166173059',
    ),
    _Location(
      city: 'Calangute',
      country: 'IN',
      imageUrl:
          'https://content.r9cdn.net/rimg/dimg/0b/b2/7d5f811e-city-55845-166ea364f94.jpg?width=1366&height=768&xhint=1422&yhint=1025&crop=true',
    ),
    _Location(
      city: 'Bhubaneshwar',
      country: 'India',
      imageUrl:
          'https://s7ap1.scene7.com/is/image/incredibleindia/1-lingaraj-temple-bhubaneshwar-odisha-city-hero?qlt=82&ts=1742167192930',
    ),
    _Location(
      city: 'Jaipur',
      country: 'IN',
      imageUrl:
          'https://s7ap1.scene7.com/is/image/incredibleindia/hawa-mahal-jaipur-rajasthan-city-1-hero?qlt=82&ts=1742200253577',
    ),
    _Location(
      city: 'Rohini',
      country: 'India',
      imageUrl:
          'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTHUhL-0TWFP-EcoxBSwLUKiU20IKpzBSvMMw&s',
    ),
  ];

  // ── Category pills ────────────────────────────────────────────────────────
  // apiValue must match your backend's propertyType values exactly.
  // Fixed: Removed duplicate 'Residency' entry
  static const List<_Category> _categories = [
    _Category(label: 'All', icon: Icons.apps_rounded, apiValue: null),
    _Category(
      label: 'Business Hotel',
      icon: Icons.business_center_rounded,
      apiValue: 'Business Hotel',
    ),
    _Category(
      label: 'Boutique Hotel',
      icon: Icons.style_rounded,
      apiValue: 'Boutique Hotel',
    ),
    _Category(
      label: 'Resort',
      icon: Icons.beach_access_rounded,
      apiValue: 'Resort',
    ),
    _Category(
      label: 'Residency',
      icon: Icons.home_rounded,
      apiValue: 'Residency',
    ),
    _Category(
      label: 'Guest House',
      icon: Icons.holiday_village_rounded,
      apiValue: 'Guest House',
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (_authCtrl.isLoggedIn.value) {
      _wishlistCtrl.fetchWishlist();
    }

    // Initial fetch uses controller defaults.
    // (Search bar will filter home list without navigating.)
    // Ensure home also refreshes from pull-to-refresh / navigation back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hotelCtrl.fetchHotelsFromApi(filters: _currentFilters);
    });
  }

  /// Synchronizes the selected category pill with the current filters
  void _syncCategoryFromFilters(HotelFilters filters) {
    if (filters.propertyTypes.isEmpty) {
      // No property type filter selected → select "All" category
      if (!(_selectedCategories.length == 1 && _selectedCategories.contains(0))) {
        setState(() => _selectedCategories = {0});
      }
      return;
    }

    // Map selected property types to category indices. If multiple types
    // are selected in the filters, reflect them on the chips.
    final matchingIndices = <int>{};
    for (final type in filters.propertyTypes) {
      final idx = _categories.indexWhere((cat) => cat.apiValue == type);
      if (idx != -1) matchingIndices.add(idx);
    }

    if (matchingIndices.isNotEmpty) {
      if (setEquals(_selectedCategories, matchingIndices) == false) {
        setState(() => _selectedCategories = matchingIndices);
      }
    } else {
      if (!(_selectedCategories.length == 1 && _selectedCategories.contains(0))) {
        setState(() => _selectedCategories = {0});
      }
    }
  }

  /// Tap on a category pill → update filters and refresh hotel list
  void _onCategoryTap(int index) {
    // Toggle behavior for multi-select chips. Index 0 = All (exclusive).
    final newSelected = Set<int>.from(_selectedCategories);
    if (index == 0) {
      // Selecting "All" clears any specific selections
      newSelected.clear();
      newSelected.add(0);
    } else {
      // If "All" was selected, remove it when choosing specific types
      if (newSelected.contains(0)) newSelected.remove(0);

      if (newSelected.contains(index)) {
        newSelected.remove(index);
      } else {
        newSelected.add(index);
      }

      // If user deselected everything, fall back to All
      if (newSelected.isEmpty) newSelected.add(0);
    }

    setState(() => _selectedCategories = newSelected);

    // Build propertyTypes list from selected indices (exclude index 0)
    final selectedTypes = newSelected
        .where((i) => i != 0)
        .map((i) => _categories[i].apiValue)
        .whereType<String>()
        .toList();

    final updatedFilters = _currentFilters.copyWith(
      propertyTypes: selectedTypes,
    );

    setState(() => _currentFilters = updatedFilters);

    // Update active filter count
    _updateActiveFilterCount(updatedFilters);

    // Fetch hotels with the new filters
    _hotelCtrl.fetchHotelsFromApi(filters: updatedFilters);
  }

  /// Tap on a location card → open hotel list pre-filtered by city
  void _onLocationTap(_Location loc) {
    Get.toNamed(
      AppRoutes.batchHotels,
      arguments: {'city': loc.city, 'country': loc.country},
    );
  }

  final LatestSearchService _latestSearchService = LatestSearchService();

  Future<List<String>> _getHomeLatest() =>
      _latestSearchService.getLatestCities(fromHomePage: true);

  Future<List<String>> _getHomeSuggestions(String query) =>
      Get.find<ApiController>().autocompleteCities(query);

  void _onSearch(String query) async {
    final city = query.trim();
    if (city.isEmpty) return;

    // Save into HOME shared-preferences (max 5, MRU, de-dupe)
    await _latestSearchService.saveCity(city: city, fromHomePage: true);

    // Filter home list by the selected/search city (no hotels list page).
    final updatedFilters = _currentFilters.copyWith(
      city: city,
      // Keep country/searchQuery empty to rely only on city for filtering.
      country: null,
      searchQuery: '',
    );

    setState(() {
      _currentFilters = updatedFilters;
    });

    _hotelCtrl.fetchHotelsFromApi(filters: updatedFilters);
  }

  void _updateActiveFilterCount(HotelFilters filters) {
    setState(() {
      _activeFilterCount =
          filters.starRatings.length +
          filters.amenities.length +
          filters.propertyTypes.length +
          filters.propertyCategories.length;
    });
  }

  void _onFilterTap() {
    FilterBottomSheet.show(
      context: context,
      initialFilters: _currentFilters,
      onApply: (filters) {
        setState(() {
          _currentFilters = filters;
        });

        // Sync the category pill based on the applied filters
        _syncCategoryFromFilters(filters);

        // Update active filter count
        _updateActiveFilterCount(filters);

        // Re-fetch home list with new filters applied
        _hotelCtrl.fetchHotelsFromApi(filters: filters);
      },
        onClear: () {
        final emptyFilters = const HotelFilters();
        setState(() {
          _currentFilters = emptyFilters;
          _activeFilterCount = 0;
          _selectedCategories = {0}; // Reset to "All" category
        });
        _hotelCtrl.fetchHotelsFromApi();
      },
    );
  }

  void _onExploreHotel(BatchHotelProperty hotel) {
    Get.toNamed(AppRoutes.hotelDetails, arguments: hotel);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        final isLoading = _hotelCtrl.isLoading.value;
        final hotels = _hotelCtrl.apiHotels.toList();
        final errorMsg = _hotelCtrl.error.value;

        return RefreshIndicator(
          onRefresh: () async {
            _hotelCtrl.fetchHotelsFromApi(filters: _currentFilters);
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader()),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: HotelSearchBar(
                    onSearch: _onSearch,
                    onQueryChangedDebounced: (q) async {
                      final typed = q.trim();

                      // If user clears input completely, show all properties again.
                      if (typed.isEmpty) {
                        // Requirement: when tapping the X (clearing the search bar),
                        // remove ALL filters and fetch without city param.
                        setState(() {
                          _selectedCategories = {0};
                          _currentFilters = const HotelFilters();
                          _activeFilterCount = 0;
                        });
                        _hotelCtrl.fetchHotelsFromApi();
                        return;
                      }

                      if (typed.length < 3) return;

                      // Use autocomplete API and pass the selected/returned city
                      // into filters for fetching hotels.
                      final suggestions = await _getHomeSuggestions(typed);
                      final cityToUse = suggestions.isNotEmpty
                          ? suggestions.first
                          : typed;

                      await _latestSearchService.saveCity(
                        city: cityToUse,
                        fromHomePage: true,
                      );

                      final updatedFilters = _currentFilters.copyWith(
                        city: cityToUse,
                        country: null,
                        searchQuery: '',
                      );

                      setState(() {
                        _currentFilters = updatedFilters;
                      });

                      _hotelCtrl.fetchHotelsFromApi(filters: updatedFilters);
                    },
                    onGetSuggestions: _getHomeSuggestions,
                    onGetLatest: _getHomeLatest,
                    onFilterTap: _onFilterTap,
                    onSearchIconTap: () => Get.toNamed(AppRoutes.batchHotels),
                    showFilters: true,
                    activeFilterCount: _activeFilterCount,
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _buildCategories()),

              // Optional: Active filter chips (commented out by default)
              // if (_activeFilterCount > 0)
              //   SliverToBoxAdapter(child: _buildActiveFilterChips()),
              SliverToBoxAdapter(child: _buildLocations()),
              SliverToBoxAdapter(child: _buildSectionHeader()),

              // Hotel list
              if (isLoading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2.5,
                    ),
                  ),
                )
              else if (errorMsg.isNotEmpty)
                _buildErrorState(errorMsg)
              else if (hotels.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => SharedHotelCard(
                        hotel: hotels[i],
                        onExplore: () => _onExploreHotel(hotels[i]),
                      ),
                      childCount: hotels.length,
                    ),
                  ),
                )
              else
                _buildEmptyState(),

              const SliverToBoxAdapter(child: SizedBox(height: 48)),
            ],
          ),
        );
      }),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Obx(() {
                final greeting = _authCtrl.greetingName;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, $greeting',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Book your\nperfect stay',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                        height: 1.2,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                );
              }),
            ),
            Obx(() {
              if (_authCtrl.isLoggedIn.value) {
                return const _WishlistButton();
              }
              return Row(
                children: const [
                  _LoginButton(),
                  SizedBox(width: 10),
                  _WishlistButton(),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  // ── Category pills ────────────────────────────────────────────────────────
  Widget _buildCategories() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = _selectedCategories.contains(i);
          return GestureDetector(
            onTap: () => _onCategoryTap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _categories[i].icon,
                    size: 14,
                    color: selected ? Colors.white : AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _categories[i].label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Active filter chips row (optional) ────────────────────────────────────
  Widget _buildActiveFilterChips() {
    final chips = <String>[
      ..._currentFilters.starRatings.map((s) => '⭐ $s Stars'),
      ..._currentFilters.propertyTypes,
      ..._currentFilters.propertyCategories,
      ..._currentFilters.amenities,
    ];

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          ...chips.map(
            (chip) => Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F1FB),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withOpacity(0.2)),
              ),
              child: Text(
                chip,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          // Clear all chip
          GestureDetector(
            onTap: () {
              setState(() {
                _currentFilters = const HotelFilters();
                _activeFilterCount = 0;
                _selectedCategories = {0};
              });
              _hotelCtrl.fetchHotelsFromApi();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFE8E8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFE24B4A).withOpacity(0.3),
                ),
              ),
              child: const Text(
                'Clear all ✕',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFE24B4A),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Location strip ────────────────────────────────────────────────────────
  Widget _buildLocations() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Popular Destinations',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _locations.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _LocationCard(
              location: _locations[i],
              onTap: () => _onLocationTap(_locations[i]),
            ),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  // ── Section header ────────────────────────────────────────────────────────
  Widget _buildSectionHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OUR HOTELS',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'All Properties',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String msg) => SliverFillRemaining(
    child: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline_rounded,
              size: 36,
              color: AppColors.primary.withOpacity(0.4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () =>
                _hotelCtrl.fetchHotelsFromApi(filters: _currentFilters),
            icon: const Icon(
              Icons.refresh_rounded,
              size: 16,
              color: Colors.white,
            ),
            label: const Text(
              'Retry',
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildEmptyState() => SliverFillRemaining(
    child: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.hotel_rounded,
              size: 44,
              color: AppColors.primary.withOpacity(0.25),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'No hotels available',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Check back soon for new properties',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    ),
  );
}

// ── Location card ─────────────────────────────────────────────────────────────
class _LocationCard extends StatefulWidget {
  final _Location location;
  final VoidCallback onTap;
  const _LocationCard({required this.location, required this.onTap});

  @override
  State<_LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<_LocationCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 110,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: widget.location.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: AppColors.primary.withOpacity(0.06)),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.primary.withOpacity(0.06),
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          size: 24,
                          color: AppColors.primary.withOpacity(0.3),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 40,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0x880D1B2A)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.location.city,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.location.country,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.login),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.18),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.login, size: 18, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Login',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Wishlist button ───────────────────────────────────────────────────────────
class _WishlistButton extends StatelessWidget {
  const _WishlistButton();

  @override
  Widget build(BuildContext context) {
    final wishlistCtrl = Get.find<WishlistController>();
    return GestureDetector(
      onTap: () {
        final authCtrl = Get.find<AuthController>();
        authCtrl.ensureLoggedIn(
          message: 'Login required to view wishlist',
          redirectTo: AppRoutes.wishlist,
        );
        Get.toNamed(AppRoutes.wishlist);
      },
      child: Obx(() {
        final hasItems = wishlistCtrl.wishlistItems.isNotEmpty;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                hasItems
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_outlined,
                color: hasItems ? Colors.red : AppColors.textDark,
                size: 20,
              ),
            ),
            if (hasItems)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}
