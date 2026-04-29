import 'package:get/get.dart';

class AppSearchController extends GetxController {
  final RxMap<String, dynamic> searchPayload = <String, dynamic>{}.obs;

  @override
  void onInit() {
    super.onInit();
    _resetToDefaults();
  }

  void _resetToDefaults() {
    final now = DateTime.now();
    searchPayload.value = {
      'propertyCode': '',
      'startDate': now.add(const Duration(days: 1)).toIso8601String().split('T')[0],
      'endDate':   now.add(const Duration(days: 2)).toIso8601String().split('T')[0],
      'numberOfRooms': 1,
      'promocode': '',
      'guests': {
        'adults': 1,
        'children': 0,
        'rooms': 1,
        'roomsArray': [
          {'adults': 1, 'children': 0, 'childAges': <int>[]},
        ],
      },
    };
  }

  void updateSearchPayload(Map<String, dynamic> updates) {
    searchPayload.addAll(updates);
  }

  void setPropertyCode(String code) {
    searchPayload['propertyCode'] = code;
  }

  Map<String, dynamic> get payload => Map<String, dynamic>.from(searchPayload);

  /// Returns true when a non-empty propertyCode is present in the payload.
  bool hasSearchPayload() {
    final code = searchPayload['propertyCode'];
    return code != null && code.toString().isNotEmpty;
  }

  /// Returns an unmodifiable copy of the current search payload.
  Map<String, dynamic> getSearchPayload() =>
      Map<String, dynamic>.from(searchPayload);
}
