// lib/ui/widgets/shared_hotel_card.dart
//
// Drop this file at:  lib/ui/widgets/shared_hotel_card.dart
//
// Usage:
//   SharedHotelCard(hotel: hotels[i], onExplore: () => _openRooms(hotels[i]))

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/controllers/wishlist_controller.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class SharedHotelCard extends StatefulWidget {
  final BatchHotelProperty hotel;
  final VoidCallback onExplore;

  const SharedHotelCard({
    super.key,
    required this.hotel,
    required this.onExplore,
  });

  @override
  State<SharedHotelCard> createState() => _SharedHotelCardState();
}

class _SharedHotelCardState extends State<SharedHotelCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.975).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) => _ctrl.forward();
  void _onTapUp(TapUpDetails _) {
    _ctrl.reverse();
    widget.onExplore();
  }
  void _onTapCancel() => _ctrl.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeroImage(hotel: widget.hotel),
                _CardBody(hotel: widget.hotel),
                _CardDivider(),
                _CardFooter(onExplore: widget.onExplore),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Hero image ─────────────────────────────────────────────────────────────────
class _HeroImage extends StatelessWidget {
  final BatchHotelProperty hotel;
  const _HeroImage({required this.hotel});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Photo
          hotel.heroImageUrl != null
              ? CachedNetworkImage(
                  imageUrl: hotel.heroImageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => _ImgPlaceholder(),
                  errorWidget: (_, __, ___) => _ImgPlaceholder(),
                )
              : _ImgPlaceholder(),

          // Bottom gradient scrim using primary color
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 110,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.primary.withOpacity(0.88),
                  ],
                ),
              ),
            ),
          ),

          // Property type badge — top left
          if ((hotel.propertyType ?? '').isNotEmpty)
            Positioned(
              top: 14, left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  hotel.propertyType!.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ),

          // Star rating — top right
          if (hotel.starRating > 0)
            Positioned(
              top: 14, right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded,
                        color: AppColors.secondary, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      hotel.starRating.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Wishlist heart — bottom right
          Positioned(
            bottom: 14, right: 14,
            child: _WishlistButton(hotelId: hotel.id),
          ),

          // Hotel name + address overlaid on scrim — bottom left
          Positioned(
            bottom: 14, left: 16, right: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hotel.propertyName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (hotel.fullAddress.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded,
                          size: 11,
                          color: AppColors.secondary.withOpacity(0.9)),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          hotel.fullAddress,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.65),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card body — description only, amenities intentionally removed ──────────────
class _CardBody extends StatelessWidget {
  final BatchHotelProperty hotel;
  const _CardBody({required this.hotel});

  @override
  Widget build(BuildContext context) {
    if (hotel.description.isEmpty) return const SizedBox(height: 8);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Text(
        hotel.description,
        style: TextStyle(
          fontSize: 12.5,
          color: AppColors.textMuted,
          height: 1.6,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ── Thin divider ───────────────────────────────────────────────────────────────
class _CardDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      height: 1,
      color: AppColors.border,
    );
  }
}

// ── Explore button footer ──────────────────────────────────────────────────────
class _CardFooter extends StatefulWidget {
  final VoidCallback onExplore;
  const _CardFooter({required this.onExplore});

  @override
  State<_CardFooter> createState() => _CardFooterState();
}

class _CardFooterState extends State<_CardFooter> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onExplore();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          height: 52,
          decoration: BoxDecoration(
            color: _pressed
                ? AppColors.primary.withOpacity(0.88)
                : AppColors.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.explore_rounded,
                  color: AppColors.secondary, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Explore',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white60, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Wishlist heart button ──────────────────────────────────────────────────────
class _WishlistButton extends StatelessWidget {
  final String hotelId;
  const _WishlistButton({required this.hotelId});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final authCtrl = Get.find<AuthController>();
        authCtrl.ensureLoggedIn(
          message: 'Login required to add to wishlist',
          redirectTo: Get.currentRoute,
          args: Get.arguments,
        );
        final w = Get.find<WishlistController>();
        if (w.isInWishlist(hotelId)) {
          await w.removeFromWishlist(hotelId);
        } else {
          await w.addToWishlist(hotelId);
        }
      },
      child: Obx(() {
        final w = Get.find<WishlistController>();
        final authCtrl = Get.find<AuthController>();

        final loggedIn = authCtrl.isLoggedIn.value;
        final fav = loggedIn && w.wishlistPropertyIds.contains(hotelId);

        // When not logged in, keep the heart outlined (no red fill).
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: fav ? Colors.pink.shade50 : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 16,
            color: fav ? Colors.pinkAccent : AppColors.textMuted,
          ),
        );
      }),
    );
  }
}

// ── Image placeholder ──────────────────────────────────────────────────────────
class _ImgPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withOpacity(0.04),
      child: Center(
        child: Icon(
          Icons.hotel_rounded,
          size: 56,
          color: AppColors.primary.withOpacity(0.15),
        ),
      ),
    );
  }
}