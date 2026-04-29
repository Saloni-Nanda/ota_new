import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';

import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/data/hotels_data.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

/// Home page — shows Hotel Groups (horizontal) + Standalone Hotels (vertical).
/// Groups: tap → group detail → child hotels → explore → rooms.
/// Hotels: tap → rooms directly.
class HotelsHomePage extends StatefulWidget {
  const HotelsHomePage({super.key});

  @override
  State<HotelsHomePage> createState() => _HotelsHomePageState();
}

class _HotelsHomePageState extends State<HotelsHomePage> {
  final List<HotelGroupData> _groups = kAllGroups;
  final List<HotelData> _standaloneHotels = getStandaloneHotels();

  void _onExploreGroup(HotelGroupData group) {
    Get.toNamed(AppRoutes.groupDetail, arguments: group);
  }

  void _onExploreHotel(HotelData hotel) {
    final hotelCtrl = Get.find<HotelController>();
    final searchCtrl = Get.find<AppSearchController>();

    hotelCtrl.selectHotel(hotel);

    final now = DateTime.now();
    searchCtrl.updateSearchPayload({
      'propertyCode': hotel.code,
      'startDate': now.add(const Duration(days: 1)).toIso8601String().split('T')[0],
      'endDate': now.add(const Duration(days: 2)).toIso8601String().split('T')[0],
      'guests': {
        'adults': 1,
        'children': 0,
        'rooms': 1,
        'roomsArray': [
          {'adults': 1, 'children': 0, 'childAges': <int>[]},
        ],
      },
      'numberOfRooms': 1,
      'promocode': '',
    });

    Get.toNamed(AppRoutes.rooms);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Home Hero ─────────────────────────────────────────────
          _buildHomeHero(),

          // ── Hotel Groups Section ───────────────────────────────────
          if (_groups.isNotEmpty) ...[
            _buildSectionHeader('HOTEL GROUPS', 'Curated Collections'),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 280,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _groups.length,
                  itemBuilder: (ctx, i) => _GroupCard(
                    group: _groups[i],
                    onTap: () => _onExploreGroup(_groups[i]),
                  ),
                ),
              ),
            ),
          ],

          // ── Standalone Hotels Section ─────────────────────────────
          if (_standaloneHotels.isNotEmpty) ...[
            _buildSectionHeader('OUR HOTELS', 'Individual Properties'),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _StandaloneHotelCard(
                    hotel: _standaloneHotels[i],
                    onExplore: () => _onExploreHotel(_standaloneHotels[i]),
                  ),
                  childCount: _standaloneHotels.length,
                ),
              ),
            ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  // ── Section header sliver ────────────────────────────────────
  Widget _buildSectionHeader(String label, String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w300,
                color: AppColors.textDark,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Home Hero SliverAppBar ───────────────────────────────────
  Widget _buildHomeHero() {
    return SliverAppBar(
      expandedHeight: 320,
      pinned: true,
      backgroundColor: AppColors.primary,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Background image
            Image.asset(
              'assets/images/home_bg.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: AppColors.primary,
              ),
            ),
            // Dark overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.black.withOpacity(0.6),
                  ],
                ),
              ),
            ),
            // Content
            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.secondary.withOpacity(0.4),
                      ),
                    ),
                    child: const Text(
                      'WELCOME',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Discover Your\nPerfect Stay',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      shadows: [Shadow(color: Colors.black38, blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${kAllHotels.length} premium hotels across Dubai',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  GROUP CARD  (horizontal scroll)
// ═══════════════════════════════════════════════════════════════════════════
class _GroupCard extends StatefulWidget {
  final HotelGroupData group;
  final VoidCallback onTap;

  const _GroupCard({required this.group, required this.onTap});

  @override
  State<_GroupCard> createState() => _GroupCardState();
}

class _GroupCardState extends State<_GroupCard> {
  bool _pressed = false;

  Color get _primary => parseColor(widget.group.primaryColor, AppColors.primary);

  @override
  Widget build(BuildContext context) {
    final group = widget.group;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 260,
          margin: const EdgeInsets.only(right: 16, bottom: 8, top: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _primary.withOpacity(0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero image
                SizedBox(
                  height: 150,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      group.heroImageUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: group.heroImageUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => _imgPlaceholder(),
                            )
                          : _imgPlaceholder(),
                      // Gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.6),
                            ],
                          ),
                        ),
                      ),
                      // Property count badge
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${group.hotels.length} ${group.hotels.length == 1 ? 'Hotel' : 'Hotels'}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      // Logo
                      Positioned(
                        bottom: 12,
                        left: 12,
                        child: group.logoUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: group.logoUrl,
                                height: 24,
                                fit: BoxFit.contain,
                                errorWidget: (_, __, ___) => const SizedBox(),
                              )
                            : const SizedBox(),
                      ),
                    ],
                  ),
                ),
                // Text content
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        group.heroSubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.explore_rounded, size: 14, color: _primary),
                          const SizedBox(width: 6),
                          Text(
                            'Explore Group',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _primary,
                            ),
                          ),
                          Icon(Icons.arrow_forward_rounded, size: 14, color: _primary),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        color: _primary.withOpacity(0.15),
        child: Center(
          child: Icon(Icons.apartment_rounded,
              size: 40, color: _primary.withOpacity(0.3)),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════════════════
//  STANDALONE HOTEL CARD  (vertical list)
// ═══════════════════════════════════════════════════════════════════════════
class _StandaloneHotelCard extends StatefulWidget {
  final HotelData hotel;
  final VoidCallback onExplore;

  const _StandaloneHotelCard({required this.hotel, required this.onExplore});

  @override
  State<_StandaloneHotelCard> createState() => _StandaloneHotelCardState();
}

class _StandaloneHotelCardState extends State<_StandaloneHotelCard> {
  bool _pressed = false;

  Color get _primary => parseColor(widget.hotel.primaryColor, AppColors.primary);

  @override
  Widget build(BuildContext context) {
    final hotel = widget.hotel;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onExplore();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: _primary.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero Image
                SizedBox(
                  height: 200,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      hotel.heroImageUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: hotel.heroImageUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => _imgPlaceholder(),
                              errorWidget: (_, __, ___) => _imgPlaceholder(),
                            )
                          : _imgPlaceholder(),

                      // Bottom gradient
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.5),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Type badge
                      Positioned(
                        top: 14,
                        left: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: _primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            hotel.type,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),

                      // Logo on image
                      if (hotel.logoUrl.isNotEmpty)
                        Positioned(
                          bottom: 12,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: CachedNetworkImage(
                              imageUrl: hotel.logoUrl,
                              height: 22,
                              fit: BoxFit.contain,
                              errorWidget: (_, __, ___) => const SizedBox(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hotel.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          height: 1.2,
                        ),
                      ),
                      if (hotel.address.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 13, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                hotel.address,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.grey[600],
                                    height: 1.4),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (hotel.aboutDescription.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          hotel.aboutDescription,
                          style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey[600],
                              height: 1.55),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (hotel.amenities.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: hotel.amenities
                              .take(4)
                              .map((a) => _AmenityBadge(label: a, color: _primary))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),

                // Divider
                Container(
                  margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        _primary.withOpacity(0.22),
                        AppColors.secondary.withOpacity(0.22),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.3, 0.7, 1],
                    ),
                  ),
                ),

                // Explore button
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: _ExploreButton(
                    onTap: widget.onExplore,
                    primaryColor: _primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        color: _primary.withOpacity(0.08),
        child: Center(
          child: Icon(Icons.hotel_rounded,
              size: 48, color: _primary.withOpacity(0.3)),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────
//  Amenity Badge
// ─────────────────────────────────────────────────────────────────────────
class _AmenityBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _AmenityBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  Explore Button
// ─────────────────────────────────────────────────────────────────────────
class _ExploreButton extends StatefulWidget {
  final VoidCallback onTap;
  final Color primaryColor;
  const _ExploreButton({required this.onTap, required this.primaryColor});

  @override
  State<_ExploreButton> createState() => _ExploreButtonState();
}

class _ExploreButtonState extends State<_ExploreButton> {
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        height: 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _pressed
                ? [
                    widget.primaryColor.withOpacity(0.8),
                    widget.primaryColor.withOpacity(0.8),
                  ]
                : [widget.primaryColor, widget.primaryColor.withOpacity(0.85)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: _pressed
              ? []
              : [
                  BoxShadow(
                    color: widget.primaryColor.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.explore_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text(
              'Explore',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }
}

