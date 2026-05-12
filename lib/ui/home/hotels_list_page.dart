// import 'package:flutter/material.dart';
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:get/get.dart';

// import 'package:royalcontinent/controllers/api_controller.dart';
// import 'package:royalcontinent/controllers/hotel_controller.dart';
// import 'package:royalcontinent/controllers/search_controller.dart';
// import 'package:royalcontinent/models/batch_hotels_model.dart';
// import 'package:royalcontinent/ui/home/hotel_search_bar.dart';
// import 'package:royalcontinent/ui/home/filter_bottom_sheet.dart';
// import 'package:royalcontinent/utils/app_routes.dart';
// import 'package:royalcontinent/utils/app_theme.dart';

// class HotelsListPage extends StatefulWidget {
//   const HotelsListPage({super.key});

//   @override
//   State<HotelsListPage> createState() => _HotelsListPageState();
// }

// class _HotelsListPageState extends State<HotelsListPage> {
//   final ApiController _apiController = Get.find<ApiController>();

//   List<BatchHotelProperty> _hotels = [];
//   BatchPagination? _pagination;
//   HotelFilters _filters = const HotelFilters();
//   bool _isLoading = false;
//   String? _error;
//   int _currentPage = 1;

//   @override
//   void initState() {
//     super.initState();
//     // Apply any filters/search passed via route arguments - send to search, city, country
//     final args = Get.arguments as Map<String, dynamic>?;
//     if (args != null) {
//       final city = args['city'] as String?;
//       final search = args['search'] as String?;
//       final country = args['country'] as String?;

//       if (city != null && city.isNotEmpty) {
//         _filters = _filters.copyWith(city: city);
//       }
//       if (search != null && search.isNotEmpty) {
//         _filters = _filters.copyWith(searchQuery: search);
//       }
//       if (country != null && country.isNotEmpty) {
//         _filters = _filters.copyWith(country: country);
//       }
//       if (args['filters'] != null) {
//         _filters = args['filters'] as HotelFilters;
//       }
//     }
//     _loadHotels();
//   }

//   Future<void> _loadHotels({int page = 1, bool reset = false}) async {
//     if (_isLoading) return;

//     setState(() {
//       _isLoading = true;
//       _error = null;
//       if (reset) {
//         _hotels = [];
//         _currentPage = 1;
//       }
//     });

//     try {
//       final result = await _apiController.fetchBatchHotels(
//         page: page,
//         limit: 20,
//         search: _filters.searchQuery.isNotEmpty ? _filters.searchQuery : null,
//         city: _filters.city,
//         country: _filters.country,
//         starRating: _filters.starRatings.isNotEmpty ? _filters.starRatings : null,
//         amenities: _filters.amenities.isNotEmpty ? _filters.amenities : null,
//         propertyType: _filters.propertyTypes.isNotEmpty ? _filters.propertyTypes : null,
//         propertyCategory: _filters.propertyCategories.isNotEmpty ? _filters.propertyCategories : null,
//       );

//       if (!mounted) return;

//       if (result['success'] == true) {
//         final response = BatchHotelsResponse.fromJson(result['data']);
//         setState(() {
//           if (reset || page == 1) {
//             _hotels = response.properties;
//           } else {
//             _hotels = [..._hotels, ...response.properties];
//           }
//           _pagination = response.pagination;
//           _currentPage = page;
//         });
//       } else {
//         setState(() {
//           _error = result['error'] ?? 'Failed to load hotels';
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _error = 'Error: $e';
//       });
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isLoading = false;
//         });
//       }
//     }
//   }

//   void _onSearch(String query) {
//     setState(() {
//       _filters = _filters.copyWith(searchQuery: query);
//     });
//     _loadHotels(reset: true);
//   }

//   void _onFilterApply(HotelFilters filters) {
//     setState(() {
//       _filters = filters;
//     });
//     _loadHotels(reset: true);
//   }

//   void _onFilterClear() {
//     setState(() {
//       _filters = const HotelFilters();
//     });
//     _loadHotels(reset: true);
//   }

//   void _openFilterSheet() {
//     FilterBottomSheet.show(
//       context: context,
//       initialFilters: _filters,
//       onApply: _onFilterApply,
//       onClear: _onFilterClear,
//     );
//   }

//   void _loadMore() {
//     if (_pagination != null && _pagination!.hasNextPage && !_isLoading) {
//       _loadHotels(page: _currentPage + 1);
//     }
//   }

//   void _onHotelTap(BatchHotelProperty hotel) {
//     final searchCtrl = Get.find<AppSearchController>();
//     final now = DateTime.now();
//     searchCtrl.updateSearchPayload({
//       'propertyCode': hotel.propertyCode,
//       'startDate':
//           now.add(const Duration(days: 1)).toIso8601String().split('T')[0],
//       'endDate':
//           now.add(const Duration(days: 2)).toIso8601String().split('T')[0],
//       'guests': {
//         'adults': 1,
//         'children': 0,
//         'rooms': 1,
//         'roomsArray': [
//           {'adults': 1, 'children': 0, 'childAges': <int>[]},
//         ],
//       },
//       'numberOfRooms': 1,
//       'promocode': '',
//     });
//     Get.toNamed(AppRoutes.rooms);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColors.background,
//       appBar: AppBar(
//         backgroundColor: AppColors.primary,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
//           onPressed: () => Get.back(),
//         ),
//         title: const Text(
//           'Browse Hotels',
//           style: TextStyle(
//             color: Colors.white,
//             fontSize: 18,
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//       ),
//       body: Column(
//         children: [
//           Container(
//             color: Colors.white,
//             padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
//             child: HotelSearchBar(
//               initialQuery: _filters.searchQuery,
//               onSearch: _onSearch,
//               onFilterTap: _openFilterSheet,
//               showFilters: true,
//               activeFilterCount:
//                   _filters.starRatings.length + _filters.amenities.length,
//             ),
//           ),
//           if (_pagination != null)
//             Container(
//               width: double.infinity,
//               padding:
//                   const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
//               color: Colors.white,
//               child: Text(
//                 '${_pagination!.totalCount} hotels found',
//                 style: TextStyle(
//                   fontSize: 12,
//                   color: AppColors.textMuted,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//             ),
//           Expanded(child: _buildContent()),
//         ],
//       ),
//     );
//   }

//   Widget _buildContent() {
//     if (_error != null) return _buildError();
//     if (_hotels.isEmpty && _isLoading) return _buildLoading();
//     if (_hotels.isEmpty) return _buildEmpty();

//     return RefreshIndicator(
//       onRefresh: () => _loadHotels(reset: true),
//       child: ListView.builder(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//         itemCount:
//             _hotels.length + (_pagination?.hasNextPage == true ? 1 : 0),
//         itemBuilder: (context, index) {
//           if (index >= _hotels.length) {
//             _loadMore();
//             return const Center(
//               child: Padding(
//                 padding: EdgeInsets.all(20),
//                 child: CircularProgressIndicator(),
//               ),
//             );
//           }
//           return _HotelCard(
//             hotel: _hotels[index],
//             onTap: () => _onHotelTap(_hotels[index]),
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildLoading() =>
//       const Center(child: CircularProgressIndicator());

//   Widget _buildError() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
//           const SizedBox(height: 16),
//           Text(
//             _error!,
//             style: TextStyle(fontSize: 14, color: Colors.grey[600]),
//             textAlign: TextAlign.center,
//           ),
//           const SizedBox(height: 20),
//           ElevatedButton(
//             onPressed: () => _loadHotels(reset: true),
//             child: const Text('Retry'),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEmpty() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(Icons.hotel_rounded, size: 64, color: Colors.grey[300]),
//           const SizedBox(height: 16),
//           const Text(
//             'No hotels found',
//             style: TextStyle(
//               fontSize: 18,
//               fontWeight: FontWeight.w600,
//               color: AppColors.textDark,
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Try adjusting your search or filters',
//             style: TextStyle(fontSize: 14, color: AppColors.textMuted),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ═══════════════════════════════════════════════════════════════════════════
// //  Hotel Card
// // ═══════════════════════════════════════════════════════════════════════════
// class _HotelCard extends StatefulWidget {
//   final BatchHotelProperty hotel;
//   final VoidCallback onTap;

//   const _HotelCard({required this.hotel, required this.onTap});

//   @override
//   State<_HotelCard> createState() => _HotelCardState();
// }

// class _HotelCardState extends State<_HotelCard> {
//   bool _pressed = false;

//   @override
//   Widget build(BuildContext context) {
//     final hotel = widget.hotel;

//     return GestureDetector(
//       onTapDown: (_) => setState(() => _pressed = true),
//       onTapUp: (_) {
//         setState(() => _pressed = false);
//         widget.onTap();
//       },
//       onTapCancel: () => setState(() => _pressed = false),
//       child: AnimatedScale(
//         scale: _pressed ? 0.98 : 1.0,
//         duration: const Duration(milliseconds: 100),
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 16),
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(18),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.06),
//                 blurRadius: 12,
//                 offset: const Offset(0, 4),
//               ),
//             ],
//           ),
//           child: ClipRRect(
//             borderRadius: BorderRadius.circular(18),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 SizedBox(
//                   height: 180,
//                   child: Stack(
//                     fit: StackFit.expand,
//                     children: [
//                       hotel.heroImageUrl != null
//                           ? CachedNetworkImage(
//                               imageUrl: hotel.heroImageUrl!,
//                               fit: BoxFit.cover,
//                               placeholder: (_, __) => _imgPlaceholder(),
//                               errorWidget: (_, __, ___) => _imgPlaceholder(),
//                             )
//                           : _imgPlaceholder(),
//                       Positioned(
//                         bottom: 0,
//                         left: 0,
//                         right: 0,
//                         child: Container(
//                           height: 80,
//                           decoration: BoxDecoration(
//                             gradient: LinearGradient(
//                               begin: Alignment.topCenter,
//                               end: Alignment.bottomCenter,
//                               colors: [
//                                 Colors.transparent,
//                                 Colors.black.withOpacity(0.5),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ),
//                       if (hotel.starRating > 0)
//                         Positioned(
//                           top: 12,
//                           left: 12,
//                           child: Container(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 10, vertical: 6),
//                             decoration: BoxDecoration(
//                               color: AppColors.secondary,
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                             child: Row(
//                               mainAxisSize: MainAxisSize.min,
//                               children: [
//                                 const Icon(Icons.star_rounded,
//                                     color: Colors.white, size: 14),
//                                 const SizedBox(width: 4),
//                                 Text(
//                                   '${hotel.starRating}',
//                                   style: const TextStyle(
//                                     color: Colors.white,
//                                     fontSize: 12,
//                                     fontWeight: FontWeight.w800,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ),
//                     ],
//                   ),
//                 ),
//                 Padding(
//                   padding: const EdgeInsets.all(16),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         hotel.propertyName,
//                         style: const TextStyle(
//                           fontSize: 18,
//                           fontWeight: FontWeight.w800,
//                           color: AppColors.textDark,
//                         ),
//                         maxLines: 2,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                       const SizedBox(height: 6),
//                       Row(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Icon(Icons.location_on_outlined,
//                               size: 14, color: Colors.grey[500]),
//                           const SizedBox(width: 4),
//                           Expanded(
//                             child: Text(
//                               hotel.fullAddress,
//                               style: TextStyle(
//                                   fontSize: 12,
//                                   color: Colors.grey[600],
//                                   height: 1.4),
//                               maxLines: 2,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 10),
//                       Text(
//                         hotel.description,
//                         style: TextStyle(
//                             fontSize: 12.5,
//                             color: Colors.grey[600],
//                             height: 1.5),
//                         maxLines: 2,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                       if (hotel.amenities.isNotEmpty) ...[
//                         const SizedBox(height: 12),
//                         Wrap(
//                           spacing: 8,
//                           runSpacing: 6,
//                           children: hotel.amenities
//                               .take(4)
//                               .map((a) => _AmenityBadge(label: a.name))
//                               .toList(),
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),
//                 Container(
//                   margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
//                   child: _BookButton(onTap: widget.onTap),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _imgPlaceholder() => Container(
//         color: AppColors.primary.withOpacity(0.08),
//         child: Center(
//           child: Icon(Icons.hotel_rounded,
//               size: 48, color: AppColors.primary.withOpacity(0.3)),
//         ),
//       );
// }

// // ─────────────────────────────────────────────────────────────────────────
// //  Amenity Badge
// // ─────────────────────────────────────────────────────────────────────────
// class _AmenityBadge extends StatelessWidget {
//   final String label;
//   const _AmenityBadge({required this.label});

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//       decoration: BoxDecoration(
//         color: AppColors.primary.withOpacity(0.07),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: AppColors.primary.withOpacity(0.22)),
//       ),
//       child: Text(
//         label,
//         style: const TextStyle(
//             fontSize: 11,
//             color: AppColors.primary,
//             fontWeight: FontWeight.w600),
//       ),
//     );
//   }
// }

// // ─────────────────────────────────────────────────────────────────────────
// //  Book Button
// // ─────────────────────────────────────────────────────────────────────────
// class _BookButton extends StatefulWidget {
//   final VoidCallback onTap;
//   const _BookButton({required this.onTap});

//   @override
//   State<_BookButton> createState() => _BookButtonState();
// }

// class _BookButtonState extends State<_BookButton> {
//   bool _pressed = false;

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTapDown: (_) => setState(() => _pressed = true),
//       onTapUp: (_) {
//         setState(() => _pressed = false);
//         widget.onTap();
//       },
//       onTapCancel: () => setState(() => _pressed = false),
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 130),
//         height: 48,
//         decoration: BoxDecoration(
//           color: _pressed
//               ? AppColors.secondary.withOpacity(0.8)
//               : AppColors.secondary,
//           borderRadius: BorderRadius.circular(12),
//           boxShadow: _pressed
//               ? []
//               : [
//                   BoxShadow(
//                     color: AppColors.secondary.withOpacity(0.3),
//                     blurRadius: 10,
//                     offset: const Offset(0, 4),
//                   ),
//                 ],
//         ),
//         child: const Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.hotel_rounded, color: Colors.white, size: 18),
//             SizedBox(width: 8),
//             Text(
//               'Book Now',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontSize: 14,
//                 fontWeight: FontWeight.w700,
//                 letterSpacing: 0.5,
//               ),
//             ),
//             SizedBox(width: 8),
//             Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
//           ],
//         ),
//       ),
//     );
//   }
// }

// hotels_list_page.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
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

  List<BatchHotelProperty> _hotels     = [];
  BatchPagination?         _pagination;
  HotelFilters             _filters    = const HotelFilters();
  bool                     _isLoading  = false;
  String?                  _error;
  int                      _currentPage = 1;

  /// Retains the city that was passed via route arguments so we can display
  /// it as a removable chip and keep it in the search bar placeholder.
  String? _cityFilter;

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
        final f = args['filters'] as HotelFilters;
        _filters    = f;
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
      if (reset) { _hotels = []; _currentPage = 1; }
    });

    try {
      final result = await _apiController.fetchBatchHotels(
        page:             page,
        limit:            20,
        search:           _filters.searchQuery.isNotEmpty
                              ? _filters.searchQuery : null,
        city:             _filters.city,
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

  // ── Interaction handlers ──────────────────────────────────────────────────

  void _onSearch(String query) {
    setState(() => _filters = _filters.copyWith(searchQuery: query));
    _loadHotels(reset: true);
  }

  void _onFilterApply(HotelFilters filters) {
    setState(() {
      // Retain the city that was originally passed from the home page.
      _filters = _cityFilter != null
          ? filters.copyWith(city: _cityFilter)
          : filters;
    });
    _loadHotels(reset: true);
  }

  void _onFilterClear() {
    setState(() {
      // Keep city filter even after clearing other filters.
      _filters = _cityFilter != null
          ? HotelFilters(city: _cityFilter)
          : const HotelFilters();
    });
    _loadHotels(reset: true);
  }

  void _removeCityFilter() {
    // // Remove city chip filter and navigate back to home page.
    // // (Home page handles fetching hotels without the city constraint.)
    // setState(() {
    //   _cityFilter = null;
    //   _filters    = _filters.copyWith(city: null, country: null);
    // });

    // // Clear the navigation stack up to the home page (optional). If you
    // // want to keep back navigation to this page, replace `offAllNamed`
    // // with `toNamed`.
    // Get.toNamed(AppRoutes.home);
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

  // ── Active filter count (excl. city which has its own chip) ───────────────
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
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Browse Hotels',
          style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // ── Search bar ─────────────────────────────────────────────────
          Container(
            color:   Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: HotelSearchBar(
              initialQuery:      _filters.searchQuery,
              onSearch:          _onSearch,
              onFilterTap:       _openFilterSheet,
              showFilters:       true,
              activeFilterCount: _activeFilterCount,
              // Show city name in placeholder so user knows they're searching
              // within a filtered city.
              hintText: _cityFilter != null
                  ? 'Search in $_cityFilter...'
                  : 'Search hotels...',
            ),
          ),

          // ── City chip + active filter chips ────────────────────────────
          if (_cityFilter != null || _activeFilterCount > 0)
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.only(left: 16, right: 16, bottom: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    // City chip (removable)
                    if (_cityFilter != null)
                      _FilterChip(
                        label:     '📍 City: $_cityFilter',
                        onRemove:  _removeCityFilter,
                        color:     AppColors.primary,
                        bgColor:   const Color(0xFFE6F1FB),
                      ),

                    // Other active filter chips (read-only display)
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

          // ── Result count ───────────────────────────────────────────────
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
          // ── Use the shared card ──────────────────────────────────────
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
  final String   label;
  final VoidCallback onRemove;
  final Color    color;
  final Color    bgColor;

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
            onTap: onRemove,
            child: Icon(Icons.close_rounded, size: 14, color: color),
          ),
        ],
      ),
    );
  }
}