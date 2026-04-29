import 'package:get/get.dart';
import 'package:royalcontinent/data/hotels_data.dart';

class HotelController extends GetxController {
  // Raw-map form — used by search_widget, rooms_list, booking screens
  final Rx<Map<String, dynamic>?> selectedHotel = Rx<Map<String, dynamic>?>(null);

  // Typed form — used by home page
  final Rx<HotelData?> selectedHotelTyped = Rx<HotelData?>(null);

  final Rx<Map<String, dynamic>?> currentConfig = Rx<Map<String, dynamic>?>(null);
  final Rx<Map<String, dynamic>?> rootConfig = Rx<Map<String, dynamic>?>(null);

  final RxList<HotelData> childHotels = <HotelData>[].obs;

  @override
  void onInit() {
    super.onInit();
    childHotels.assignAll(kAllHotels);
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
