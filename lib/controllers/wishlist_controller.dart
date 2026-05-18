import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';

class WishlistController extends GetxController {
  final ApiController _apiController = Get.find<ApiController>();
  final AuthController _authController = Get.find<AuthController>();

  final RxList<WishlistItem> wishlistItems = <WishlistItem>[].obs;

  /// Reactive set of all wished propertyIds.
  /// Used by the UI to instantly toggle wishlist heart color.
  final RxSet<String> wishlistPropertyIds = <String>{}.obs;

  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  @override
  void onInit() {
    super.onInit();
    if (_authController.isLoggedIn.value) {
      fetchWishlist();
    } else {
      clearWishlist();
    }

    ever(_authController.isLoggedIn, (bool loggedIn) {
      if (loggedIn) {
        fetchWishlist();
      } else {
        clearWishlist();
      }
    });
  }

  void clearWishlist() {
    wishlistItems.clear();
    wishlistPropertyIds.clear();
    error.value = '';
    isLoading.value = false;
  }

  Future<void> fetchWishlist() async {
    isLoading.value = true;
    error.value = '';
    try {
      final result = await _apiController.fetchWishlist();
      if (result['success'] == true) {
        final data = result['data'] as List;
        final items = data
            .map((item) => WishlistItem.fromJson(item as Map<String, dynamic>))
            .toList();

        wishlistItems.value = items;
        // Keep the reactive set in sync for instant heart toggle.
        wishlistPropertyIds.value = items.map((e) => e.propertyId).toSet();
      } else {
        error.value = result['error'] ?? 'Failed to load wishlist';
      }
    } catch (e) {
      error.value = 'Error: $e';
    } finally {
      isLoading.value = false;
    }
  }

  bool isInWishlist(String propertyId) {
    return wishlistPropertyIds.contains(propertyId);
  }

  Future<void> addToWishlist(String propertyId) async {
    try {
      final result = await _apiController.addToWishlist(propertyId);
      if (result['success'] == true) {
        await fetchWishlist(); // Refresh the list
      } else {
        error.value = result['error'] ?? 'Failed to add to wishlist';
      }
    } catch (e) {
      error.value = 'Error: $e';
    }
  }

  Future<void> removeFromWishlist(String propertyId) async {
    try {
      final result = await _apiController.removeFromWishlist(propertyId);
      if (result['success'] == true) {
        await fetchWishlist(); // Refresh the list
      } else {
        error.value = result['error'] ?? 'Failed to remove from wishlist';
      }
    } catch (e) {
      error.value = 'Error: $e';
    }
  }
}

class WishlistItem {
  final String id;
  final String customerId;
  final String propertyId;
  final DateTime createdAt;
  final BatchHotelProperty property;

  WishlistItem({
    required this.id,
    required this.customerId,
    required this.propertyId,
    required this.createdAt,
    required this.property,
  });

  // ✅ Fix
  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    return WishlistItem(
      id: json['id']?.toString() ?? '',
      customerId: json['otaGuestId']?.toString() ?? '', // ✅ key is 'otaGuestId'
      propertyId: json['propertyId']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      property: BatchHotelProperty.fromJson(
        (json['Property'] as Map<String, dynamic>?) ?? {}, // ✅ capital 'P'
      ),
    );
  }
}
