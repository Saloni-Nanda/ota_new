import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';

import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/data/hotels_data.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

/// Group Detail Page — shows a group's hero header and its child hotels.
/// Navigated to from HotelsHomePage when user taps "Explore Group".
class GroupDetailPage extends StatelessWidget {
  const GroupDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    if (args == null || args is! HotelGroupData) {
      return _buildErrorScaffold('Group data not available');
    }

    final group = args;
    final primary = parseColor(group.primaryColor, AppColors.primary);
    final secondary = AppColors.secondary;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Collapsible AppBar with hero image ────────────────────
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: primary,
            leading: _NavButton(
              icon: Icons.arrow_back_ios_new_rounded,
              onTap: () => Get.back(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: _GroupHeroHeader(
                group: group,
                primaryColor: primary,
                secondaryColor: secondary,
              ),
            ),
          ),

          // ── Child Hotels Section ──────────────────────────────────
          SliverToBoxAdapter(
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
                          gradient: LinearGradient(
                            colors: [primary, secondary],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'PROPERTIES IN THIS GROUP',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 2.5,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${group.hotels.length} ${group.hotels.length == 1 ? 'Property' : 'Properties'}',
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
          ),

          // ── Child Hotel Cards ─────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _ChildHotelCard(
                  hotel: group.hotels[i],
                  groupPrimary: primary,
                  groupSecondary: secondary,
                  onExplore: () => _onExploreHotel(group.hotels[i]),
                ),
                childCount: group.hotels.length,
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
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

  Widget _buildErrorScaffold(String message) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(message, style: TextStyle(fontSize: 16, color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  Group Hero Header
// ─────────────────────────────────────────────────────────────────────────
class _GroupHeroHeader extends StatelessWidget {
  final HotelGroupData group;
  final Color primaryColor;
  final Color secondaryColor;

  const _GroupHeroHeader({
    required this.group,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // BG image
        if (group.heroImageUrl.isNotEmpty)
          CachedNetworkImage(
            imageUrl: group.heroImageUrl,
            fit: BoxFit.cover,
            errorWidget: (context, url, error) => _gradientBg(),
          )
        else
          _gradientBg(),

        // Dark overlay
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.2),
                Colors.black.withOpacity(0.65),
              ],
            ),
          ),
        ),

        // Content
        Positioned(
          bottom: 28,
          left: 20,
          right: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (group.logoUrl.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withOpacity(0.35)),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: group.logoUrl,
                    height: 28,
                    fit: BoxFit.contain,
                    errorWidget: (context, url, error) => const SizedBox(),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                group.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  shadows: [Shadow(color: Colors.black38, blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                group.heroSubtitle,
                style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _gradientBg() => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [primaryColor, primaryColor.withOpacity(0.7)],
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────
//  Nav Button
// ─────────────────────────────────────────────────────────────────────────
class _NavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(8),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  Child Hotel Card
// ─────────────────────────────────────────────────────────────────────────
class _ChildHotelCard extends StatefulWidget {
  final HotelData hotel;
  final Color groupPrimary;
  final Color groupSecondary;
  final VoidCallback onExplore;

  const _ChildHotelCard({
    required this.hotel,
    required this.groupPrimary,
    required this.groupSecondary,
    required this.onExplore,
  });

  @override
  State<_ChildHotelCard> createState() => _ChildHotelCardState();
}

class _ChildHotelCardState extends State<_ChildHotelCard> {
  bool _pressed = false;

  Color get _primary =>
      parseColor(widget.hotel.primaryColor, widget.groupPrimary);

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
                // ── Hero Image ──────────────────────────────────────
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
                              errorWidget: (context, url, error) => _imgPlaceholder(),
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
                              errorWidget: (context, url, error) => const SizedBox(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Content ─────────────────────────────────────────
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
                        widget.groupSecondary.withOpacity(0.22),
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

