// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter_dotenv/flutter_dotenv.dart';
// import 'package:get/get.dart';
// import 'package:http/http.dart' as http;
// import 'package:royalcontinent/controllers/auth_controller.dart';
// import '../services/hive_service.dart';

// class ApiController extends GetxController {
//   final HiveService hiveService = Get.find<HiveService>();
  
//   @override
//   void onInit() {
//     super.onInit();
//   }

//   Map<String, String> _getAuthHeaders() {
//     final authCtrl = Get.find<AuthController>();
//     final token = authCtrl.accessToken.value;
//     return {
//       'Content-Type': 'application/json',
//       if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
//     };
//   }

//   Uri _buildUri(String url, {Map<String, String>? queryParameters}) {
//     final resolvedUrl = _resolveLocalhost(url);
//     return Uri.parse(resolvedUrl).replace(queryParameters: queryParameters);
//   }

//   String _resolveLocalhost(String url) {
//     if (!url.contains('localhost') && !url.contains('127.0.0.1')) {
//       return url;
//     }

//     if (Platform.isAndroid) {
//       final localHostIp = dotenv.env['LOCAL_API_HOST'];
//       if (localHostIp != null && localHostIp.isNotEmpty) {
//         return url.replaceFirst(
//           RegExp(r'http://(localhost|127\.0\.0\.1)'),
//           'http://$localHostIp',
//         );
//       }
//       return url.replaceFirst(
//         RegExp(r'http://(localhost|127\.0\.0\.1)'),
//         'http://10.0.2.2',
//       );
//     }

//     return url;
//   }

//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> fetchRooms(Map<String, dynamic> payload) async {
//     // print('api url for fetch room $_baseUrl/booking-engine/fetch-rooms');
//    // print('fetchroom method called');
//     try {
//       final response = await http
//           .post(
//             Uri.parse(
//               '${dotenv.env['API_BASE_URL']!}/booking-engine/fetch-rooms',
//             ),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 10));

// //print('payload for fetch room: $payload');
//       final decoded = json.decode(response.body);
//       //print('fetch room response: $decoded');

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {
//           'success': true,
//           'data': {
//             'propertyDetails': decoded['data']['propertyDetails'],
//             'rooms': decoded['data']['rooms'],
//             'searchCriteria': decoded['data']['searchCriteria'],
//           },
//         };
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to fetch rooms',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> getPrice(Map<String, dynamic> payload) async {

//     try {
//       // Print the payload being sent
//      // print('========== GET PRICE PAYLOAD ==========');
//       //print(
//       //  'URL: https://bookings.revchilltech.com/api/v1/booking-engine/pricing/get-price',
//       //);
//      // print('Payload: ${json.encode(payload)}');
//      // print('Formatted Payload:');
//       _prettyPrintJson(payload);
//      // print('=======================================');
//       final response = await http
//           .post(
//             Uri.parse(
//               '${dotenv.env['API_BASE_URL']!}/booking-engine/pricing/get-price',
//             ),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 10));

//       final decoded = json.decode(response.body);
//       // Print the response
//      // print('========== GET PRICE RESPONSE ==========');
//      // print('Status Code: ${response.statusCode}');
//      // print('Response Body: ${response.body}');
//      // print('Formatted Response:');
//       _prettyPrintJson(decoded);
//      // print('========================================');

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to get price',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // Helper method to pretty print JSON
//   void _prettyPrintJson(Map<String, dynamic> json) {
//     try {
//       String prettyString = const JsonEncoder.withIndent('  ').convert(json);
//      // print(prettyString);
//     } catch (e) {
//      // print('Error formatting JSON: $e');
//      // print(json);
//     }
//   }

//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> fetchPaymentDetails(String propertyId) async {

//     try {
//      // print("propertyId from controller : $propertyId");
//       final response = await http
//           .get(
//             Uri.parse(
//               '${dotenv.env['API_BASE_URL']!}/property-management/property/$propertyId/payment-details',
//             ),
//             headers: {'Content-Type': 'application/json'},
//           )
//           .timeout(const Duration(seconds: 10));

//       final decoded = json.decode(response.body);
//      // print(decoded);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to fetch payment details',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }
//   // ── Fetch Wishlist ──────────────────────────────────────────────────────

//   Future<Map<String, dynamic>> fetchWishlist() async {
//     try {
//       final uri = _buildUri(
//         'http://localhost:8080/api/v1/ota/wishlist/property',
//       );

//       final response = await http
//           .get(uri, headers: _getAuthHeaders())
//           .timeout(const Duration(seconds: 15));

//       final decoded = json.decode(response.body);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to fetch wishlist',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }
//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> completeBooking(
//     Map<String, dynamic> payload,
//   ) async {

//     try {
//      // print('=== COMPLETE BOOKING DEBUG ===');
//      // print('Payload being sent: ${json.encode(payload)}');

//       final response = await http
//           .post(
//             Uri.parse(
//               '${dotenv.env['API_BASE_URL']!}/reservations',
//             ),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 15));

//       //print('Status code: ${response.statusCode}');
//       //print('Response body: ${response.body}');

//       final decoded = json.decode(response.body);

//       if ((response.statusCode == 200 || response.statusCode == 201) &&
//           decoded['success'] == true) {
//         try {
//          // print('Saving to Hive...');
//           await hiveService.saveBooking(decoded);
//          // print('Hive save successful');
//           return {'success': true, 'data': decoded['data']};
//         } catch (hiveError) {
//          // print('Hive save failed: $hiveError');
//           // Still return success since API call worked
//           return {'success': true, 'data': decoded['data']};
//         }
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to complete booking',
//       };
//     } catch (e) {
//      // print('Exception in completeBooking: $e');
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }
//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> checkInReservation(
//     String reservationCode,
//     Map<String, Map<String, dynamic>> guestDocument,
//   ) async {

//     try {
//       // Convert the nested map to JSON
//       final payload = {'guestDocument': guestDocument};
//       final requestBody = json.encode(payload);

//       // Print the request body being sent
//      // print('=== REQUEST ===');
//      // print(
//      //   'URL: $_pmsUrl/pms/front-office/reservations/check-in/$reservationCode',
//      // );
//      // print('Method: POST');
//      // print('Headers: {\'Content-Type\': \'application/json\'}');
//      // print('Request Body: $requestBody');

//       final uri = Uri.parse(
//         '${dotenv.env['API_BASE_URL']!}/pms/front-office/reservations/check-in/$reservationCode',
//       );

//       final response = await http
//           .post(
//             uri,
//             headers: {'Content-Type': 'application/json'},
//             body: requestBody,
//           )
//           .timeout(const Duration(seconds: 15));

//       // Print the response received
//      // print('\n=== RESPONSE ===');
//      // print('Status Code: ${response.statusCode}');
//      // print('Response Headers: ${response.headers}');
//      // print('Response Body: ${response.body}');
//      // print('================\n');

//       final decoded = json.decode(response.body);

//       if ((response.statusCode == 200 || response.statusCode == 201) &&
//           decoded['success'] == true) {
//         return {
//           'success': true,
//           'message': decoded['message'] ?? 'Check-in completed successfully',
//           'data': decoded['data'],
//         };
//       }

//       return {
//         'success': false,
//         'message': decoded['message'] ?? 'Failed to complete check-in',
//       };
//     } catch (e) {
//      // print('\n=== ERROR ===');
//      // print('Error: $e');
//      // print('=============\n');
//       return {'success': false, 'message': 'Error: $e'};
//     }
//   }

//   Future<void> chatWithSSE(
//     Map<String, dynamic> payload,
//     Function(String event, Map<String, dynamic> data) onEvent,
//     Function(String error) onError,
//     Function() onDone,
//   ) async {

//     try {
//       final client = http.Client();

//       final request = http.Request(
//         'POST',
//         Uri.parse(
//           'https://disyllabic-christene-siphonophorous.ngrok-free.dev/chat',
//         ),
//       );

//       request.headers['Content-Type'] = 'application/json';
//       request.headers['Accept'] = 'text/event-stream';
//       request.headers['Cache-Control'] = 'no-cache';
//       request.body = json.encode(payload);

//       final response = await client.send(request);

//       if (response.statusCode != 200) {
//         onError('Failed to connect: ${response.statusCode}');
//         client.close();
//         return;
//       }

//       String currentEvent = 'message';

//       response.stream
//           .transform(utf8.decoder)
//           .transform(const LineSplitter())
//           .listen(
//             (line) {
//               if (line.isEmpty) {
//                 currentEvent = 'message';
//                 return;
//               }

//               if (line.startsWith('event: ')) {
//                 currentEvent = line.substring(7).trim();
//               } else if (line.startsWith('data: ')) {
//                 final dataStr = line.substring(6).trim();
//                 try {
//                   final data = json.decode(dataStr) as Map<String, dynamic>;
//                   onEvent(currentEvent, data);
//                 } catch (e) {
//                  // print('Error parsing SSE data: $e');
//                  // print('Raw data: $dataStr');
//                 }
//               }
//             },
//             onError: (error) {
//               onError('Stream error: $error');
//               client.close();
//             },
//             onDone: () {
//               onDone();
//               client.close();
//             },
//             cancelOnError: false,
//           );
//     } catch (e) {
//       onError('Connection error: $e');
//     }
//   }

//   Future<Map<String, dynamic>> setBokingState(
//     Map<String, dynamic> payload,
//   ) async {

//     try {
//       final response = await http
//           .post(
//             Uri.parse(
//               'https://disyllabic-christene-siphonophorous.ngrok-free.dev/booking/state',
//             ),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 15));

//       final decoded = json.decode(response.body);

//       if ((response.statusCode == 200 || response.statusCode == 201) &&
//           decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to set the booking state',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> getAvailableAddons({
//     required String propertyCode,
//     required String startDate,
//     required String endDate,
//     required String ratePlanCode,
//   }) async {

//     try {
//       final queryParams = {
//         'propertyCode': propertyCode,
//         'startDate': startDate,
//         'endDate': endDate,
//         'ratePlanCode': ratePlanCode,
//       };

//       final uri = Uri.parse(
//         '${dotenv.env['API_BASE_URL']!}/addon/addon-datewise/available',
//       ).replace(queryParameters: queryParams);

//      // print('Addon API URL: $uri');

//       final response = await http
//           .get(uri, headers: {'Content-Type': 'application/json'})
//           .timeout(const Duration(seconds: 10));

//      // print('Addon API Response: ${response.statusCode} - ${response.body}');

//       final decoded = json.decode(response.body);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to fetch addons',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // Add this method to your existing ApiController class

//   Future<Map<String, dynamic>> fetchBookingDetails({
//     required String bookingCode,
//     required String propertyCode,
//   }) async {

//     try {
//       final uri = Uri.parse(
//         '${dotenv.env['API_BASE_URL']!}/reservations/$bookingCode',
//       ).replace(queryParameters: {'propertyCode': propertyCode});

//      // print('Fetching booking details from: $uri');

//       final response = await http
//           .get(uri, headers: {'Content-Type': 'application/json'})
//           .timeout(const Duration(seconds: 10));

//       //print(
//       //  'Booking details response: ${response.statusCode} - ${response.body}',
//       // );
 
//       final decoded = json.decode(response.body);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to fetch booking details',
//       };
//     } catch (e) {
//       //print('Error fetching booking details: $e');
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> updateBooking({
//     required String bookingCode,
//     required Map<String, dynamic> payload,
//   }) async {

//     try {
//      // print('=== UPDATE BOOKING DEBUG ===');
//      // print('Booking Code: $bookingCode');
//      // print('Payload being sent: ${json.encode(payload)}');

//       final response = await http
//           .patch(
//             Uri.parse(
//               '${dotenv.env['API_BASE_URL']!}/pms/front-office/reservations/update/$bookingCode',
//             ),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 15));

//      // print('Status code: ${response.statusCode}');
//      // print('Response body: ${response.body}');

//       final decoded = json.decode(response.body);

//       if ((response.statusCode == 200 || response.statusCode == 201) &&
//           decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to update booking',
//       };
//     } catch (e) {
//       //print('Exception in updateBooking: $e');
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

// // ----------------------------------------------------------
//   // Batch Hotels API
//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> fetchBatchHotels({
//   int page = 1,
//   int limit = 20,
//   String? search,
//   String? city,
//   String? country,
//   List<double>? starRating,
//   List<String>? amenities,
//   List<String>? propertyType,
//   List<String>? propertyCategory,
// }) async {
//   try {
//     // All values must be String for Uri.replace(queryParameters:)
//     final queryParams = <String, String>{
//       'page': page.toString(),
//       'limit': limit.toString(),
//     };

//     if (search != null && search.isNotEmpty) queryParams['search'] = search;
//     if (city != null && city.isNotEmpty) queryParams['city'] = city;
//     if (country != null && country.isNotEmpty) queryParams['country'] = country;
//     if (starRating != null && starRating.isNotEmpty) {
//       queryParams['starRating'] = starRating.join(',');
//     }
//     if (amenities != null && amenities.isNotEmpty) {
//       queryParams['amenities'] = amenities.join(',');
//     }
//     if (propertyType != null && propertyType.isNotEmpty) {
//       queryParams['propertyType'] = propertyType.join(',');
//     }
//     if (propertyCategory != null && propertyCategory.isNotEmpty) {
//       queryParams['propertyCategory'] = propertyCategory.join(',');
//     }

//     final uri = _buildUri(
//       'http://localhost:8080/api/v1/ota/properties',
//       queryParameters: queryParams,
//     );

//     final response = await http
//         .get(uri, headers: {'Content-Type': 'application/json'})
//         .timeout(const Duration(seconds: 15));

//     final decoded = json.decode(response.body);

//     if (response.statusCode == 200 && decoded['status'] == 'success') {
//       return {'success': true, 'data': decoded['data']};
//     }

//     return {
//       'success': false,
//       'error': decoded['message'] ?? 'Failed to fetch hotels',
//     };
//   } catch (e) {
//     return {'success': false, 'error': 'Error: $e'};
//   }
// }

//   // ----------------------------------------------------------

//   Future<Map<String, dynamic>> cancelBooking({
//     required String reservationId,
//     required Map<String, dynamic> payload,
//   }) async {

//     try {
//      // print('=== CANCEL BOOKING DEBUG ===');
//      // print('Reservation ID: $reservationId');
//     //  print('Payload being sent: ${json.encode(payload)}');

//       final response = await http
//           .put(
//             Uri.parse(
//               '${dotenv.env['API_BASE_URL']!}/pms/front-office/reservations/cancel/$reservationId',
//             ),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 15));

//      // print('Status code: ${response.statusCode}');
//      // print('Response body: ${response.body}');

//       final decoded = json.decode(response.body);

//       if ((response.statusCode == 200 || response.statusCode == 201) &&
//           decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to cancel booking',
//       };
//     } catch (e) {
//      // print('Exception in cancelBooking: $e');
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // ── Register Customer ──────────────────────────────────────────────────────

//   Future<Map<String, dynamic>> registerCustomer(Map<String, dynamic> payload) async {
//     try {
//       print('=== REGISTER CUSTOMER DEBUG ===');
//       print('URL: ${_resolveLocalhost('http://localhost:8080/api/v1/batch-hotels/customers/register')}');
//       print('Payload: $payload');

//       final response = await http
//           .post(
//             _buildUri('http://localhost:8080/api/v1/ota/users/register'),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 15));

//       print('Status code: ${response.statusCode}');
//       print('Response body: ${response.body}');

//       final decoded = json.decode(response.body);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data'], 'message': decoded['message']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to register',
//       };
//     } catch (e) {
//       print('Exception in registerCustomer: $e');
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // ── Login Customer ─────────────────────────────────────────────────────────

//   Future<Map<String, dynamic>> loginCustomer(Map<String, dynamic> payload) async {
//     try {
//       print('=== LOGIN CUSTOMER DEBUG ===');
//       print('URL: ${_resolveLocalhost('http://localhost:8080/api/v1/ota/users/login')}');
//       print('Payload: $payload');

//       final response = await http
//           .post(
//             _buildUri('http://localhost:8080/api/v1/batch-hotels/customers/login'),
//             headers: {'Content-Type': 'application/json'},
//             body: json.encode(payload),
//           )
//           .timeout(const Duration(seconds: 15));

//       print('Status code: ${response.statusCode}');
//       print('Response body: ${response.body}');

//       final decoded = json.decode(response.body);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'data': decoded['data'], 'message': decoded['message']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to login',
//       };
//     } catch (e) {
//       print('Exception in loginCustomer: $e');
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // ── Add to Wishlist ────────────────────────────────────────────────────────

//   Future<Map<String, dynamic>> addToWishlist(String propertyId) async {
//     try {
//       final response = await http
//           .post(
//             _buildUri('http://localhost:8080/api/v1/ota/wishlist/property'),
//             headers: _getAuthHeaders(),
//             body: json.encode({'propertyId': propertyId}),
//           )
//           .timeout(const Duration(seconds: 15));

//       final decoded = json.decode(response.body);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'message': decoded['message']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to add to wishlist',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }

//   // ── Remove from Wishlist ───────────────────────────────────────────────────

//   Future<Map<String, dynamic>> removeFromWishlist(String propertyId) async {
//     try {
//       final response = await http
//           .delete(
//             _buildUri('http://localhost:8080/api/v1/ota/wishlist/property/$propertyId'),
//             headers: _getAuthHeaders(),
//           )
//           .timeout(const Duration(seconds: 15));

//       final decoded = json.decode(response.body);

//       if (response.statusCode == 200 && decoded['success'] == true) {
//         return {'success': true, 'message': decoded['message']};
//       }

//       return {
//         'success': false,
//         'error': decoded['message'] ?? 'Failed to remove from wishlist',
//       };
//     } catch (e) {
//       return {'success': false, 'error': 'Error: $e'};
//     }
//   }
// }


import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:royalcontinent/controllers/auth_controller.dart';
class ApiController extends GetxController {


  /// Location autocomplete (cities)
  ///
  /// Endpoint example returns:
  /// Autocomplete cities — accepts the same filters as fetchBatchHotels so
  /// results are scoped to whatever the user has already filtered by.
  Future<List<String>> autocompleteCities(
    String cityQuery, {
    String? country,
    List<double>? starRating,
    List<String>? amenities,
    List<String>? propertyType,
    List<String>? propertyCategory,
  }) async {
    try {
      final query = cityQuery.trim();
      if (query.isEmpty) return const [];

      final queryParams = <String, String>{'city': query};

      if (country != null && country.isNotEmpty) queryParams['country'] = country;
      if (starRating != null && starRating.isNotEmpty) queryParams['starRating'] = starRating.join(',');
      if (amenities != null && amenities.isNotEmpty) queryParams['amenities'] = amenities.join(',');
      if (propertyType != null && propertyType.isNotEmpty) queryParams['propertyType'] = propertyType.join(',');
      if (propertyCategory != null && propertyCategory.isNotEmpty) queryParams['propertyCategory'] = propertyCategory.join(',');

      final uri = Uri.parse(
        'https://bookings-revchilltech.trip-swift.ai/api/v1/ota/properties/autocomplete/locations',
      ).replace(queryParameters: queryParams);

      final response = await http
          .get(uri, headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);
      if (response.statusCode == 200 && decoded['status'] == 'success') {
        final props =
            (decoded['data']?['properties'] as List?)?.cast<Map<String, dynamic>>() ?? [];

        final seen = <String>{};
        final result = <String>[];

        for (final p in props) {
          final city = p['address']?['city']?.toString();
          if (city == null || city.isEmpty) continue;
          final key = city.trim();
          if (seen.add(key)) result.add(key);
        }

        return result.take(8).toList();
      }

      return const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  void onInit() {
    super.onInit();
  }

  Map<String, String> _getAuthHeaders() {
    final authCtrl = Get.find<AuthController>();
    final token = authCtrl.accessToken.value;
    final sessionCookie = authCtrl.sessionCookie.value;

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      if (sessionCookie.isNotEmpty) 'Cookie': sessionCookie,
    };
    return headers;
  }

  String _buildUrl(String path, {Map<String, String>? queryParameters}) {
    final baseUrl = dotenv.env['API_BASE_URL']!;
    var url = '$baseUrl$path';
    
    if (queryParameters != null && queryParameters.isNotEmpty) {
      final uri = Uri.parse(url).replace(queryParameters: queryParameters);
      url = uri.toString();
    }
    
    return _resolveLocalhost(url);
  }

  String _resolveLocalhost(String url) {
    if (!url.contains('localhost') && !url.contains('127.0.0.1')) {
      return url;
    }

    if (Platform.isAndroid) {
      final localHostIp = dotenv.env['LOCAL_API_HOST'];
      if (localHostIp != null && localHostIp.isNotEmpty) {
        return url.replaceFirst(
          RegExp(r'http://(localhost|127\.0\.0\.1)'),
          'http://$localHostIp',
        );
      }
      return url.replaceFirst(
        RegExp(r'http://(localhost|127\.0\.0\.1)'),
        'http://10.0.2.2',
      );
    }

    return url;
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> fetchRooms(Map<String, dynamic> payload) async {
    try {
      final response = await http
          .post(
            Uri.parse(_buildUrl('/booking-engine/fetch-rooms')),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {
          'success': true,
          'data': {
            'propertyDetails': decoded['data']['propertyDetails'],
            'rooms': decoded['data']['rooms'],
            'searchCriteria': decoded['data']['searchCriteria'],
          },
        };
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch rooms',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> getPrice(Map<String, dynamic> payload) async {
    try {
      final response = await http
          .post(
            Uri.parse(_buildUrl('/booking-engine/pricing/get-price')),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to get price',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> fetchPaymentDetails(String propertyId) async {
    try {
      final response = await http
          .get(
            Uri.parse(_buildUrl('/property-management/property/$propertyId/payment-details')),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch payment details',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ── Fetch Wishlist ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>> fetchWishlist() async {
    try {
      final url = _buildUrl('/ota/wishlist/property');
      final response = await http
          .get(Uri.parse(url), headers: _getAuthHeaders())
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch wishlist',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> completeBooking(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse(_buildUrl('/ota/reservations')),
            headers: _getAuthHeaders(),
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to complete booking',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> checkInReservation(
    String reservationCode,
    Map<String, Map<String, dynamic>> guestDocument,
  ) async {
    try {
      final payload = {'guestDocument': guestDocument};
      final requestBody = json.encode(payload);

      final url = _buildUrl('/pms/front-office/reservations/check-in/$reservationCode');
      
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: requestBody,
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {
          'success': true,
          'message': decoded['message'] ?? 'Check-in completed successfully',
          'data': decoded['data'],
        };
      }

      return {
        'success': false,
        'message': decoded['message'] ?? 'Failed to complete check-in',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<void> chatWithSSE(
    Map<String, dynamic> payload,
    Function(String event, Map<String, dynamic> data) onEvent,
    Function(String error) onError,
    Function() onDone,
  ) async {
    try {
      final client = http.Client();

      final request = http.Request(
        'POST',
        Uri.parse(
          'https://disyllabic-christene-siphonophorous.ngrok-free.dev/chat',
        ),
      );

      request.headers['Content-Type'] = 'application/json';
      request.headers['Accept'] = 'text/event-stream';
      request.headers['Cache-Control'] = 'no-cache';
      request.body = json.encode(payload);

      final response = await client.send(request);

      if (response.statusCode != 200) {
        onError('Failed to connect: ${response.statusCode}');
        client.close();
        return;
      }

      String currentEvent = 'message';

      response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            (line) {
              if (line.isEmpty) {
                currentEvent = 'message';
                return;
              }

              if (line.startsWith('event: ')) {
                currentEvent = line.substring(7).trim();
              } else if (line.startsWith('data: ')) {
                final dataStr = line.substring(6).trim();
                try {
                  final data = json.decode(dataStr) as Map<String, dynamic>;
                  onEvent(currentEvent, data);
                } catch (e) {
                  // Error parsing SSE data
                }
              }
            },
            onError: (error) {
              onError('Stream error: $error');
              client.close();
            },
            onDone: () {
              onDone();
              client.close();
            },
            cancelOnError: false,
          );
    } catch (e) {
      onError('Connection error: $e');
    }
  }

  Future<Map<String, dynamic>> setBokingState(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse(
              'https://disyllabic-christene-siphonophorous.ngrok-free.dev/booking/state',
            ),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to set the booking state',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> getAvailableAddons({
    required String propertyCode,
    required String startDate,
    required String endDate,
    required String ratePlanCode,
  }) async {
    try {
      final queryParams = {
        'propertyCode': propertyCode,
        'startDate': startDate,
        'endDate': endDate,
        'ratePlanCode': ratePlanCode,
      };

      final url = _buildUrl('/addon/addon-datewise/available', queryParameters: queryParams);
      final response = await http
          .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch addons',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> fetchReservations() async {
    try {
      final url = _buildUrl('/ota/reservations');
      final response = await http
          .get(Uri.parse(url), headers: _getAuthHeaders())
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'data': decoded['data'] ?? []};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch reservations',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> fetchBookingDetails({
    required String bookingCode,
    required String propertyCode,
  }) async {
    try {
      final url = _buildUrl('/reservations/$bookingCode', queryParameters: {'propertyCode': propertyCode});
      final response = await http
          .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));
 
      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch booking details',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> updateBooking({
    required String bookingCode,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final url = _buildUrl('/reservations/update/$bookingCode');
      
      final response = await http
          .patch(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to update booking',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------
  // Batch Hotels API
  // ----------------------------------------------------------

  Future<Map<String, dynamic>> fetchBatchHotels({
    int page = 1,
    int limit = 20,
    String? search,
    String? city,
    String? country,
    List<double>? starRating,
    List<String>? amenities,
    List<String>? propertyType,
    List<String>? propertyCategory,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (city != null && city.isNotEmpty) queryParams['city'] = city;
      if (country != null && country.isNotEmpty) queryParams['country'] = country;
      if (starRating != null && starRating.isNotEmpty) {
        queryParams['starRating'] = starRating.join(',');
      }
      if (amenities != null && amenities.isNotEmpty) {
        queryParams['amenities'] = amenities.join(',');
      }
      if (propertyType != null && propertyType.isNotEmpty) {
        queryParams['propertyType'] = propertyType.join(',');
      }
      if (propertyCategory != null && propertyCategory.isNotEmpty) {
        queryParams['propertyCategory'] = propertyCategory.join(',');
      }

      final url = _buildUrl('/ota/properties', queryParameters: queryParams);
      final response = await http
          .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['status'] == 'success') {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch hotels',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> cancelBooking({
    required String reservationId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final url = _buildUrl('/reservations/cancel/$reservationId');
      
      final response = await http
          .put(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {'success': true, 'data': decoded['data']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to cancel booking',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ── Register Customer ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>> registerCustomer(Map<String, dynamic> payload) async {
    try {
      final url = _buildUrl('/ota/users/');
      
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {'success': true, 'data': decoded['data'], 'message': decoded['message']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to register',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ── Login Customer ─────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loginCustomer(Map<String, dynamic> payload) async {
    try {
      final url = _buildUrl('/ota/users/login');
      
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final rawBody = response.body?.trim() ?? '';
      Map<String, dynamic> decoded = {};
      if (rawBody.isNotEmpty) {
        try {
          decoded = json.decode(rawBody) as Map<String, dynamic>;
        } catch (_) {
          decoded = {};
        }
      }

      final setCookieHeader = response.headers['set-cookie'] ?? response.headers['Set-Cookie'] ?? '';
      final cookie = setCookieHeader.split(';').firstWhere(
        (value) => value.isNotEmpty,
        orElse: () => setCookieHeader,
      );

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {
          'success': true,
          'data': decoded['data'],
          'message': decoded['message'],
          'cookie': cookie,
        };
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to login',
        'cookie': cookie,
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  /// Send OTP to email for password reset.
  Future<Map<String, dynamic>> sendOtp({required String email}) async {
    try {
      final url = _buildUrl('/ota/users/send-otp');
      
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'email': email}),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {'success': true, 'data': decoded['data'], 'message': decoded['message']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to send OTP',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  /// Verify OTP and set new password.
  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final url = _buildUrl('/ota/users/verify-otp');

      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'email': email,
              'otp': otp,
              'newPassword': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {'success': true, 'data': decoded['data'], 'message': decoded['message']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to verify OTP',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  /// Fetch authenticated user details.

  ///
  /// Uses the legacy `/ota/users` endpoint first and falls back to `/users`
  /// if the first endpoint is unavailable.
  Future<Map<String, dynamic>> fetchUserDetails() async {
    try {
      final candidatePaths = ['/ota/users'];
      Map<String, dynamic>? lastError;

      for (final path in candidatePaths) {
        final url = _buildUrl(path);
        try {
          final response = await http
              .get(Uri.parse(url), headers: _getAuthHeaders())
              .timeout(const Duration(seconds: 15));

          final decoded = json.decode(response.body);

          if (response.statusCode == 200 && decoded['success'] == true) {
            return {'success': true, 'data': decoded['data']};
          }

          lastError = {
            'success': false,
            'error': decoded['message'] ?? 'Failed to fetch user details',
          };

          if (response.statusCode == 404) {
            continue;
          }
        } catch (e) {
          lastError = {'success': false, 'error': 'Error: $e'};
        }
      }

      return lastError ?? {'success': false, 'error': 'Failed to fetch user details'};
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }


  // ── Add to Wishlist ────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> addToWishlist(String propertyId) async {
    try {
      final url = _buildUrl('/ota/wishlist/property');
      
      final response = await http
          .post(
            Uri.parse(url),
            headers: _getAuthHeaders(),
            body: json.encode({'propertyId': propertyId}),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) && decoded['success'] == true) {
        return {'success': true, 'message': decoded['message']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to add to wishlist',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  // ── Remove from Wishlist ───────────────────────────────────────────────────

  Future<Map<String, dynamic>> removeFromWishlist(String propertyId) async {
    try {
      final url = _buildUrl('/ota/wishlist/property/$propertyId');
      
      final response = await http
          .delete(
            Uri.parse(url),
            headers: _getAuthHeaders(),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'message': decoded['message']};
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to remove from wishlist',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }
}