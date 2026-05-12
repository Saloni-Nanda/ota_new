import 'package:get/get.dart';
import 'package:royalcontinent/models/booking_search_payload.dart';

class AppSearchController extends GetxController {
  final RxMap<String, dynamic> searchPayload = <String, dynamic>{}.obs;

  @override
  void onInit() {
    super.onInit();
    _resetToDefaults();
  }

  void _resetToDefaults() {
    final defaultPayload = BookingSearchPayload.defaultPayload();
    searchPayload.value = defaultPayload.toJson();
  }

  void updateSearchPayload(Map<String, dynamic> updates) {
    searchPayload.value = {
      ...searchPayload.value,
      ...updates,
    };
    searchPayload.refresh();
  }

  void setPropertyCode(String code) {
    searchPayload.value = {
      ...searchPayload.value,
      'propertyCode': code,
    };
  }

  Map<String, dynamic> get payload => Map<String, dynamic>.from(searchPayload);

  BookingSearchPayload get payloadModel =>
      BookingSearchPayload.fromJson(payload);

  void setPayloadModel(BookingSearchPayload model) {
    searchPayload.value = model.toJson();
  }

  /// Returns true when a non-empty propertyCode is present in the payload.
  bool hasSearchPayload() {
    final code = searchPayload['propertyCode'];
    return code != null && code.toString().isNotEmpty;
  }

  /// Returns an unmodifiable copy of the current search payload.
  Map<String, dynamic> getSearchPayload() =>
      Map<String, dynamic>.from(searchPayload);
}
