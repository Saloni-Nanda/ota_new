import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/controllers/wishlist_controller.dart';
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_snackbar.dart';
import 'package:royalcontinent/utils/app_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';

class WishlistPage extends StatelessWidget {
  const WishlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    if (!authCtrl.isLoggedIn.value) {
      Future.microtask(() {
       Future.microtask(() {
  AuthController.to.ensureLoggedIn(
    message: 'Please log in to view wishlist',
    redirectTo: AppRoutes.wishlist,
  );
});
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final wishlistCtrl = Get.find<WishlistController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'My Wishlist',
          style: TextStyle(
            color: AppColors.textDark,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
          onPressed: () => Get.back(),
        ),
      ),
      body: Obx(() {
        final isLoading = wishlistCtrl.isLoading.value;
        final items = wishlistCtrl.wishlistItems;
        final error = wishlistCtrl.error.value;

        if (isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (error.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  error,
                  style: const TextStyle(color: AppColors.textMuted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: wishlistCtrl.fetchWishlist,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite_border,
                  size: 64,
                  color: AppColors.textMuted.withOpacity(0.5),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No items in wishlist',
                  style: TextStyle(
                    fontSize: 18,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add hotels to your wishlist to see them here',
                  style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 12),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return _WishlistHotelCard(hotel: item.property);
          },
        );
      }),
    );
  }
}

class _WishlistHotelCard extends StatelessWidget {
  final BatchHotelProperty hotel;

  const _WishlistHotelCard({required this.hotel});

  void _openRooms() {
    final authCtrl = Get.find<AuthController>();
    if (!authCtrl.ensureLoggedIn(message: 'Login required to view rooms')) {
      return;
    }
    final searchCtrl = Get.find<AppSearchController>();
    final hotelCtrl = Get.find<HotelController>();
    final now = DateTime.now();

    searchCtrl.updateSearchPayload({
      'propertyCode': hotel.propertyCode,
      'startDate': now
          .add(const Duration(days: 1))
          .toIso8601String()
          .split('T')[0],
      'endDate': now
          .add(const Duration(days: 2))
          .toIso8601String()
          .split('T')[0],
      'guests': {
        'adults': 1,
        'children': 0,
        'rooms': 1,
        'roomsArray': [
          {'adults': 1, 'children': 0, 'childAges': <int>[]},
        ],
      },
      'promocode': '',
    });

    hotelCtrl.setSelectedHotel({
      'code': hotel.propertyCode,
      'id': hotel.id,
      'name': hotel.propertyName,
    });

    Get.toNamed(AppRoutes.rooms);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left — Image
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(12),
            ),
            child: CachedNetworkImage(
              imageUrl: hotel.image.isNotEmpty ? hotel.image[0] : '',
              width: 120,
              height: 110,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                width: 120,
                height: 110,
                color: AppColors.border,
                child: const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                width: 120,
                height: 110,
                color: AppColors.border,
                child: const Icon(
                  Icons.image_not_supported,
                  color: AppColors.textMuted,
                  size: 32,
                ),
              ),
            ),
          ),

          // Right — Name + Button
          Expanded(
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Name + Heart row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                hotel.propertyName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            _WishlistHeartButton(propertyId: hotel.id),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: _openRooms,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Explore Rooms',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ),
  ),
),
        ],
      ),
    );
  }
}

class _WishlistHeartButton extends StatelessWidget {
  final String propertyId;
  const _WishlistHeartButton({required this.propertyId});

  @override
  Widget build(BuildContext context) {
    final w = Get.find<WishlistController>();
    return GestureDetector(
      onTap: () async {
        if (w.isInWishlist(propertyId)) {
          await w.removeFromWishlist(propertyId);
        } else {
          await w.addToWishlist(propertyId);
        }
      },
      child: Obx(() {
        final fav = w.wishlistPropertyIds.contains(propertyId);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: fav ? Colors.pink.shade50 : Colors.grey.shade100,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.10),
                blurRadius: 6,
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
