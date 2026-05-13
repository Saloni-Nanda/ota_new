import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/data/hotels_data.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';

class HotelController extends GetxController {
  // Raw-map form — used by search_widget, rooms_list, booking screens
  final Rx<Map<String, dynamic>?> selectedHotel = Rx<Map<String, dynamic>?>(null);

  // Typed form — used by home page
  final Rx<HotelData?> selectedHotelTyped = Rx<HotelData?>(null);

  final Rx<Map<String, dynamic>?> currentConfig = Rx<Map<String, dynamic>?>(null);
  final Rx<Map<String, dynamic>?> rootConfig = Rx<Map<String, dynamic>?>(null);

  final RxList<HotelData> childHotels = <HotelData>[].obs;

  // API-driven hotel list
  final RxList<BatchHotelProperty> apiHotels = <BatchHotelProperty>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchHotelsFromApi();
  }

  // ── Fetch from API ─────────────────────────────────────────────────────

  Future<void> fetchHotelsFromApi({HotelFilters? filters}) async {
    isLoading.value = true;
    error.value = '';
    try {
      final apiController = Get.find<ApiController>();
      final result = await apiController.fetchBatchHotels(
        page: 1,
        limit: 50,
        search: (filters?.searchQuery?.isNotEmpty ?? false) ? filters!.searchQuery : null,
        city: (filters?.city?.isNotEmpty ?? false) ? filters!.city : null,
        country: (filters?.country?.isNotEmpty ?? false) ? filters!.country : null,
        starRating: (filters?.starRatings.isNotEmpty ?? false) ? filters!.starRatings : null,
        amenities: (filters?.amenities.isNotEmpty ?? false) ? filters!.amenities : null,
        propertyType: (filters?.propertyTypes.isNotEmpty ?? false) ? filters!.propertyTypes : null,
        propertyCategory: (filters?.propertyCategories.isNotEmpty ?? false) ? filters!.propertyCategories : null,
      );
      if (result['success'] == true) {
        final response = BatchHotelsResponse.fromJson(result['data']);
        apiHotels.clear();
        apiHotels.addAll(response.properties);
      } else {
        error.value = result['error'] ?? 'Failed to load hotels';
      }
    } catch (e) {
      error.value = 'Error: $e';
    } finally {
      isLoading.value = false;
    }
  }

  // ── Typed API (home page) ──────────────────────────────────────────────

  void selectHotel(HotelData hotel) {
    selectedHotelTyped.value = hotel;
    final raw = _toRawMap(hotel);
    selectedHotel.value = raw;
    currentConfig.value = raw['config'] as Map<String, dynamic>?;
    rootConfig.value ??= currentConfig.value;
  }

  // ── Legacy map-based API (search_widget, rooms_list_widget, etc.) ──────

  void setSelectedHotel(Map<String, dynamic> hotel) {
    selectedHotel.value = hotel;
    currentConfig.value = hotel['config'] as Map<String, dynamic>? ?? {};
    rootConfig.value ??= currentConfig.value;
    final typed = hotelById(hotel['id']?.toString() ?? '');
    if (typed != null) selectedHotelTyped.value = typed;
  }

  void setChildHotels(List<dynamic> hotels) {
    final typed = hotels
        .whereType<Map<String, dynamic>>()
        .map((m) => hotelById(m['id']?.toString() ?? ''))
        .whereType<HotelData>()
        .toList();
    if (typed.isNotEmpty) childHotels.assignAll(typed);
  }

  void setConfig(Map<String, dynamic> cfg, {bool isRoot = false}) {
    currentConfig.value = cfg;
    if (isRoot || rootConfig.value == null) rootConfig.value = cfg;
  }

  Map<String, dynamic>? getConfig() => currentConfig.value;
  Map<String, dynamic>? getRootConfig() => rootConfig.value;
  Map<String, dynamic>? getSelectedHotel() => selectedHotel.value;
  Map<String, dynamic>? getSelectedHotelConfig() =>
      selectedHotel.value?['config'] as Map<String, dynamic>?;

  bool hasSelectedHotel() => selectedHotel.value != null;
  bool hasChildHotels() =>
      (currentConfig.value?['childHotels'] as List?)?.isNotEmpty == true;

  void clearSelectedHotel() {
    selectedHotel.value = null;
    selectedHotelTyped.value = null;
  }

  void selectHotelById(String id) {
    final h = hotelById(id);
    if (h != null) selectHotel(h);
  }

  static Map<String, dynamic> _toRawMap(HotelData h) => {
        'id': h.id,
        'code': h.code,
        'name': h.name,
        'slug': h.slug,
        'type': h.type,
        'config': {
          'branding': {
            'logo': h.logoUrl,
            'primaryColor': h.primaryColor,
            'secondaryColor': h.secondaryColor,
            'splashImage': h.splashImageUrl,
          },
          'contact': {'address': h.address, 'phone': h.phone},
          'about': {'description': h.aboutDescription},
          'amenities': h.amenities.map((a) => {'label': a}).toList(),
        },
      };
}