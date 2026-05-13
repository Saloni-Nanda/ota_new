// hotels_list_page.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/services/latest_search_service.dart';

import 'package:royalcontinent/controllers/wishlist_controller.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';
import 'package:royalcontinent/ui/home/hotel_search_bar.dart';
import 'package:royalcontinent/ui/home/filter_bottom_sheet.dart';
import 'package:royalcontinent/ui/home/shared_hotel_card.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class HotelsListPage extends StatefulWidget {
  const HotelsListPage({super.key});

  @override
  State<HotelsListPage> createState() => _HotelsListPageState();
}

class _HotelsListPageState extends State<HotelsListPage> {
  final ApiController _apiController = Get.find<ApiController>();

  List<BatchHotelProperty> _hotels      = [];
  BatchPagination?         _pagination;
  HotelFilters             _filters     = const HotelFilters();
  bool                     _isLoading   = false;
  String?                  _error;
  int                      _currentPage = 1;

  /// The current city being searched/displayed. Always passed to the API.
  String? _cityFilter;

  /// Keeps the text that is currently in the search bar so we know what city
  /// to submit when the user taps the search icon again.
  String _pendingSearchText = '';

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      final city    = args['city']    as String?;
      final search  = args['search']  as String?;
      final country = args['country'] as String?;

      if (city != null && city.isNotEmpty) {
        _cityFilter = city;
        _filters    = _filters.copyWith(city: city);
      }
      if (search != null && search.isNotEmpty) {
        _filters = _filters.copyWith(searchQuery: search);
      }
      if (country != null && country.isNotEmpty) {
        _filters = _filters.copyWith(country: country);
      }
      if (args['filters'] != null) {
        final f  = args['filters'] as HotelFilters;
        _filters = f;
        _cityFilter = f.city;
      }
    }
    _loadHotels();
  }

  // ── Data loading ──────────────────────────────────────────────────────────

  Future<void> _loadHotels({int page = 1, bool reset = false}) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _error     = null;
      if (reset) {
        _hotels      = [];
        _currentPage = 1;
      }
    });

    try {
      final result = await _apiController.fetchBatchHotels(
        page:             page,
        limit:            20,
        search:           _filters.searchQuery.isNotEmpty
                              ? _filters.searchQuery : null,
        // Always pass the current city filter.
        city:             _cityFilter?.isNotEmpty == true ? _cityFilter : _filters.city,
        country:          _filters.country,
        starRating:       _filters.starRatings.isNotEmpty
                              ? _filters.starRatings : null,
        amenities:        _filters.amenities.isNotEmpty
                              ? _filters.amenities : null,
        propertyType:     _filters.propertyTypes.isNotEmpty
                              ? _filters.propertyTypes : null,
        propertyCategory: _filters.propertyCategories.isNotEmpty
                              ? _filters.propertyCategories : null,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final response = BatchHotelsResponse.fromJson(result['data']);
        setState(() {
          _hotels      = (reset || page == 1)
              ? response.properties
              : [..._hotels, ...response.properties];
          _pagination  = response.pagination;
          _currentPage = page;
        });
      } else {
        setState(() => _error = result['error'] ?? 'Failed to load hotels');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Search icon tap ───────────────────────────────────────────────────────
  /// This is called both from [HotelSearchBar.onSearchIconTap] and from
  /// [HotelSearchBar.onSearch] (enter key). It always:
  ///   1. Takes the current text in the bar as the new city.
  ///   2. Updates [_cityFilter] and [_filters].
  ///   3. Calls [_loadHotels] so the API is called with the new city.
  Future<void> _onSearchIconTap() async {
    final q = _pendingSearchText.trim();
    if (q.isEmpty) return;

    // Update city filter with the typed value.
    setState(() {
      _cityFilter = q;
      _filters    = _filters.copyWith(city: q, searchQuery: '');
    });

    await LatestSearchService().saveCity(city: q, fromHomePage: false);
    _loadHotels(reset: true);
  }

  /// Called when user presses Enter / taps search in the keyboard — same
  /// behaviour as tapping the search icon.
  Future<void> _onSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;

    setState(() {
      _cityFilter          = q;
      _pendingSearchText   = q;
      _filters             = _filters.copyWith(city: q, searchQuery: '');
    });

    await LatestSearchService().saveCity(city: q, fromHomePage: false);
    _loadHotels(reset: true);
  }

  void _onFilterApply(HotelFilters filters) {
    setState(() {
      // Keep the current city filter even after applying other filters.
      _filters = _cityFilter != null
          ? filters.copyWith(city: _cityFilter)
          : filters;
    });
    _loadHotels(reset: true);
  }

  void _onFilterClear() {
    setState(() {
      _filters = _cityFilter != null
          ? HotelFilters(city: _cityFilter)
          : const HotelFilters();
    });
    _loadHotels(reset: true);
  }

  void _openFilterSheet() {
    FilterBottomSheet.show(
      context:        context,
      initialFilters: _filters,
      onApply:        _onFilterApply,
      onClear:        _onFilterClear,
    );
  }

  void _loadMore() {
    if (_pagination != null && _pagination!.hasNextPage && !_isLoading) {
      _loadHotels(page: _currentPage + 1);
    }
  }

  void _onHotelTap(BatchHotelProperty hotel) {
    Get.toNamed(AppRoutes.hotelDetails, arguments: hotel);
  }

  int get _activeFilterCount =>
      _filters.starRatings.length +
      _filters.amenities.length +
      _filters.propertyTypes.length +
      _filters.propertyCategories.length;

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation:       0,
        leading: IconButton(
          icon:      const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Browse Hotels',
          style: TextStyle(
              color:      Colors.white,
              fontSize:   18,
              fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // ── Search bar ───────────────────────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: HotelSearchBar(
              // Preserve typed city when navigating back.
              initialQuery: _cityFilter ?? '',
              onSearch: _onSearch,
              onQueryChangedDebounced: (q) {
                _pendingSearchText = q;
              },
              onSearchIconTap: _onSearchIconTap,
              onFilterTap: _openFilterSheet,
              showFilters: true,
              activeFilterCount: _activeFilterCount,
              hintText: _cityFilter != null
                  ? 'Search in $_cityFilter...'
                  : 'Search hotels...',
              onGetSuggestions: (query) async {
                return _apiController.autocompleteCities(query);
              },
              onGetLatest: () async {
                return LatestSearchService()
                    .getLatestCities(fromHomePage: false);
              },
            ),
          ),
          const SizedBox(height: 5),

          // ── City chip + active filter chips ─────────────────────────────
          if (_cityFilter != null || _activeFilterCount > 0)
            Container(
              color:   Colors.white,
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (_cityFilter != null)
                      _FilterChip(
                        label:    '📍 City: $_cityFilter',
                        // Removing the city chip only clears the chip display;
                        // the search bar retains what the user typed.
                        onRemove: () {
                          setState(() {
                            _cityFilter = null;
                            _filters    = _filters.copyWith(
                                city: null, country: null);
                          });
                          _loadHotels(reset: true);
                        },
                        color:   AppColors.primary,
                        bgColor: const Color(0xFFE6F1FB),
                      ),

                    ...[
                      ..._filters.starRatings.map((s) => '⭐ $s Stars'),
                      ..._filters.propertyTypes,
                      ..._filters.propertyCategories,
                      ..._filters.amenities,
                    ].map((label) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color:        const Color(0xFFE6F1FB),
                              borderRadius: BorderRadius.circular(20),
                              border:       Border.all(
                                  color: AppColors.primary.withOpacity(0.2)),
                            ),
                            child: Text(label,
                                style: const TextStyle(
                                    fontSize:   12,
                                    fontWeight: FontWeight.w600,
                                    color:      AppColors.primary)),
                          ),
                        )),
                  ],
                ),
              ),
            ),

          // ── Result count ─────────────────────────────────────────────────
          if (_pagination != null)
            Container(
              width:   double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              color: Colors.white,
              child: Text(
                '${_pagination!.totalCount} hotels found',
                style: TextStyle(
                    fontSize:   12,
                    color:      AppColors.textMuted,
                    fontWeight: FontWeight.w500),
              ),
            ),

          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_error  != null)               return _buildError();
    if (_hotels.isEmpty && _isLoading) return _buildLoading();
    if (_hotels.isEmpty)               return _buildEmpty();

    return RefreshIndicator(
      onRefresh: () => _loadHotels(reset: true),
      child: ListView.builder(
        padding:   const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: _hotels.length +
            (_pagination?.hasNextPage == true ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _hotels.length) {
            _loadMore();
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child:   CircularProgressIndicator(),
              ),
            );
          }
          return SharedHotelCard(
            hotel:     _hotels[index],
            onExplore: () => _onHotelTap(_hotels[index]),
          );
        },
      ),
    );
  }

  Widget _buildLoading() =>
      const Center(child: CircularProgressIndicator());

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(_error!,
              style:     TextStyle(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => _loadHotels(reset: true),
            child:     const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hotel_rounded, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('No hotels found',
              style: TextStyle(
                  fontSize:   18,
                  fontWeight: FontWeight.w600,
                  color:      AppColors.textDark)),
          const SizedBox(height: 8),
          Text('Try adjusting your search or filters',
              style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

// ── Removable filter chip ─────────────────────────────────────────────────────
class _FilterChip extends StatelessWidget {
  final String       label;
  final VoidCallback onRemove;
  final Color        color;
  final Color        bgColor;

  const _FilterChip({
    required this.label,
    required this.onRemove,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color:        bgColor,
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize:   12,
                  fontWeight: FontWeight.w600,
                  color:      color)),
          const SizedBox(width: 6),
          GestureDetector(
            onTap:  onRemove,
            child:  Icon(Icons.close_rounded, size: 14, color: color),
          ),
        ],
      ),
    );
  }
}