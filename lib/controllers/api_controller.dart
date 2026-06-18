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

      if (country != null && country.isNotEmpty)
        queryParams['country'] = country;
      if (starRating != null && starRating.isNotEmpty)
        queryParams['starRating'] = starRating.join(',');
      if (amenities != null && amenities.isNotEmpty)
        queryParams['amenities'] = amenities.join(',');
      if (propertyType != null && propertyType.isNotEmpty)
        queryParams['propertyType'] = propertyType.join(',');
      if (propertyCategory != null && propertyCategory.isNotEmpty)
        queryParams['propertyCategory'] = propertyCategory.join(',');

      final url = _buildUrl(
  '/ota/properties/autocomplete/locations',
  queryParameters: queryParams,
);
final response = await http
    .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
    .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);
     if (response.statusCode == 200 && decoded['success'] == true) {
       final props =
    (decoded['data'] as List?)
        ?.cast<Map<String, dynamic>>() ?? [];

        final seen = <String>{};
        final result = <String>[];

        for (final p in props) {
         final city = p['propertyAddress']?['city']?.toString();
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

  Future<Map<String, dynamic>> fetchSpasForProperty(String propertyCode) async {
    try {
      final url = _buildUrl('/spa/property/code/$propertyCode');
      final response = await http
          .get(Uri.parse(url), headers: _getAuthHeaders())
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {
          'success': true,
          'data': decoded['data'],
          'message': decoded['message'] ?? 'Spas retrieved successfully',
        };
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch spas',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> reserveSpaSlots({
    required String userName,
    required String userEmail,
    required String userContactNumber,
    required List<Map<String, dynamic>> slots,
    required String currencyCode,
  }) async {
    try {
      final payload = {
        'userName': userName,
        'userEmail': userEmail,
        'userContactNumber': userContactNumber,
        'slots': slots,
        'currencyCode': currencyCode,
      };

      final response = await http
          .post(
            Uri.parse(_buildUrl('/spa/reservation')),
            headers: _getAuthHeaders(),
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {
          'success': true,
          'data': decoded['data'],
          'message': decoded['message'] ?? 'Spa reservation confirmed',
        };
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to book spa slot',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> fetchCustomerSpaBookings() async {
    try {
      final response = await http
          .get(
            Uri.parse(_buildUrl('/spa/reservation/customer')),
            headers: _getAuthHeaders(),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {
          'success': true,
          'data': decoded['data'],
          'message':
              decoded['message'] ??
              'Customer spa bookings retrieved successfully',
        };
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to fetch spa bookings',
      };
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> cancelSpaBooking({
    required String spaBookingId,
    required String slotBookingId,
  }) async {
    try {
      final response = await http
          .put(
            Uri.parse(_buildUrl('/spa/reservation/cancel/$spaBookingId')),
            headers: _getAuthHeaders(),
            body: json.encode({'spaSlotsId': slotBookingId}),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {
          'success': true,
          'data': decoded['data'],
          'message': decoded['message'] ?? 'Spa booking cancelled successfully',
        };
      }

      return {
        'success': false,
        'error': decoded['message'] ?? 'Failed to cancel spa booking',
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
            Uri.parse(
              _buildUrl(
                '/property-management/property/$propertyId/payment-details',
              ),
            ),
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
      final authCtrl = Get.find<AuthController>();
      final customerId = authCtrl.customerId.value;

      if (customerId.isNotEmpty) {
        payload['customerId'] = customerId;
      }

      final response = await http
          .post(
            Uri.parse(_buildUrl('/reservations')),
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

      final url = _buildUrl(
        '/reservations/check-in/$reservationCode',
      );

      final response = await http
          .patch(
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

      final url = _buildUrl(
        '/addon/addon-datewise/available',
        queryParameters: queryParams,
      );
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

  /// Check loyalty/discount eligibility for a guest (email + propertyId)
  /// [defaultPercentage] is used as the fallback when the API response
  /// does not include a discount value — it should match the value shown
  /// on the loyalty card so both displays stay in sync.
  Future<Map<String, dynamic>> checkLoyaltyDiscount({
    required String email,
    required String propertyId,
    int defaultPercentage = 10,
  }) async {
    try {
      final url = _buildUrl('/loyalty/guest/check-discount');

      final response = await http
          .post(
            Uri.parse(url),
            headers: _getAuthHeaders(),
            body: json.encode({'propertyId': propertyId}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>? ?? {};
        final msg = (data['message'] as String? ?? '').toLowerCase();

        if (msg.contains('already registered')) {
          final pct =
              (data['data']?['discount']?['value'] as num?)?.toInt() ?? defaultPercentage;
          return {'eligible': true, 'percentage': pct};
        }

        if (data['success'] == true && data['data'] != null) {
          final d = data['data'];
          if (d['isLoyaltyMember'] == true) {
            final pct = (d['discount']?['value'] as num?)?.toInt() ?? defaultPercentage;
            return {'eligible': true, 'percentage': pct};
          }
        }
      }
    } catch (_) {}
    return {'eligible': false};
  }

  /// Register a loyalty guest (includes metadata with first_name and last_name)
  /// [defaultPercentage] is used as the fallback when the API response
  /// does not include a discount value — it should match the value shown
  /// on the loyalty card so both displays stay in sync.
  Future<Map<String, dynamic>> registerLoyaltyGuest({
    required String propertyId,
    required String firstName,
    required String lastName,
    int defaultPercentage = 10,
  }) async {
    try {
      final url = _buildUrl('/loyalty/guest/register');

      final response = await http
          .post(
            Uri.parse(url),
            headers: _getAuthHeaders(),
            body: json.encode({
              'propertyId': propertyId,
              'metadata': {
                'first_name': firstName,
                'last_name': lastName,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>? ?? {};
        final msg = (data['message'] as String? ?? '').toLowerCase();

        if (msg.contains('already registered')) {
          final pct =
              (data['data']?['discount']?['value'] as num?)?.toInt() ?? defaultPercentage;
          return {'eligible': true, 'percentage': pct};
        }

        if (data['success'] == true) {
          final d = data['data'];
          final pct = (d?['discount']?['value'] as num?)?.toInt() ?? defaultPercentage;
          return {'eligible': true, 'percentage': pct};
        }

        return {
          'eligible': false,
          'message': data['message'] ?? 'Not eligible',
        };
      }
      return {'eligible': false, 'message': 'Server error'};
    } catch (_) {
      return {'eligible': false, 'message': 'Network error. Try again.'};
    }
  }

  Future<Map<String, dynamic>> fetchReservations() async {
    try {
      final url = _buildUrl('/reservations');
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

  Future<Map<String, dynamic>> checkOutReservation(
    String reservationCode,
  ) async {
    try {
      final url = _buildUrl('/reservations/check-out/$reservationCode');
      final response = await http
          .patch(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {
          'success': true,
          'message': decoded['message'] ?? 'Check-out completed successfully',
          'data': decoded['data'],
        };
      }

      return {
        'success': false,
        'message': decoded['message'] ?? 'Failed to complete check-out',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ----------------------------------------------------------

  Future<Map<String, dynamic>> fetchBookingDetails({
    required String bookingCode,
    required String propertyCode,
  }) async {
    try {
      final url = _buildUrl(
        '/reservations/$bookingCode',
        queryParameters: {'propertyCode': propertyCode},
      );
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
      if (country != null && country.isNotEmpty)
        queryParams['country'] = country;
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

      if (response.statusCode == 200 && decoded['success'] == true) {
        return {'success': true, 'data': decoded};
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

  Future<Map<String, dynamic>> registerCustomer(
    Map<String, dynamic> payload,
  ) async {
    try {
      final url = _buildUrl('/customer/register');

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
        return {
          'success': true,
          'data': decoded['data'],
          'message': decoded['message'],
        };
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

  Future<Map<String, dynamic>> loginCustomer(
    Map<String, dynamic> payload,
  ) async {
    try {
      final url = _buildUrl('/customer/login');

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

      final setCookieHeader =
          response.headers['set-cookie'] ??
          response.headers['Set-Cookie'] ??
          '';
      final cookie = setCookieHeader
          .split(';')
          .firstWhere(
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
      final url = _buildUrl('/customer/forget-password');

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
        return {
          'success': true,
          'data': decoded['data'],
          'message': decoded['message'],
        };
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
      final url = _buildUrl('/customer/verify-otp');

      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'email': email,
              'otp': otp,
              'password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return {
          'success': true,
          'data': decoded['data'],
          'message': decoded['message'],
        };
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
  /// Uses the `/ota/users` endpoint.
  Future<Map<String, dynamic>> fetchUserDetails() async {
    try {
      final candidatePaths = ['/customer/me'];
      Map<String, dynamic>? lastError;

      for (final path in candidatePaths) {
        final url = _buildUrl(path);
        try {
          final response = await http
              .get(Uri.parse(url), headers: _getAuthHeaders())
              .timeout(const Duration(seconds: 15));

          final decoded = json.decode(response.body);

          if (response.statusCode == 200 && decoded['success'] == true) {
            // Add a convenience field `loyaltyPrograms` built from
            // `CreationGuest` so UI code can read a flattened list.
            final raw = decoded['data'] as Map<String, dynamic>? ?? {};
            final transformed = Map<String, dynamic>.from(raw);

            try {
              final creation = (raw['CreationGuest'] as List?) ?? [];
              final loyaltyPrograms = creation.map((cg) {
                final m = cg as Map<String, dynamic>;
                final cfg = (m['CreationLoyaltyConfig'] as Map<String, dynamic>?) ?? {};

                return {
                  'id': cfg['id'] ?? m['creationLoyaltyConfigId'] ?? m['id'],
                  'guestLevel': m['guestLevel'],
                  'noOfBookings': m['noOfBookings'],
                  'metaData': m['metaData'] ?? {},
                  'creationLoyaltyConfigId': m['creationLoyaltyConfigId'],
                  'creationLoyaltyConfig': cfg,
                };
              }).toList(growable: false);

              transformed['loyaltyPrograms'] = loyaltyPrograms;
            } catch (_) {
              // Ignore transform errors and fall back to raw data
            }

            return {'success': true, 'data': transformed};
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

      return lastError ??
          {'success': false, 'error': 'Failed to fetch user details'};
    } catch (e) {
      return {'success': false, 'error': 'Error: $e'};
    }
  }

  /// Same as [fetchUserDetails] but also returns the raw HTTP [statusCode].
  /// Used by AuthController to distinguish a real 401 (token expired/invalid)
  /// from a network error or server failure — only 401 should trigger logout.
  Future<Map<String, dynamic>> fetchUserDetailsWithStatus() async {
    try {
      final url = _buildUrl('/customer/me');
      final response = await http
          .get(Uri.parse(url), headers: _getAuthHeaders())
          .timeout(const Duration(seconds: 15));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        final raw = decoded['data'] as Map<String, dynamic>? ?? {};
        final transformed = Map<String, dynamic>.from(raw);

        try {
          final creation = (raw['CreationGuest'] as List?) ?? [];
          final loyaltyPrograms = creation.map((cg) {
            final m = cg as Map<String, dynamic>;
            final cfg = (m['CreationLoyaltyConfig'] as Map<String, dynamic>?) ?? {};

            return {
              'id': cfg['id'] ?? m['creationLoyaltyConfigId'] ?? m['id'],
              'guestLevel': m['guestLevel'],
              'noOfBookings': m['noOfBookings'],
              'metaData': m['metaData'] ?? {},
              'creationLoyaltyConfigId': m['creationLoyaltyConfigId'],
              'creationLoyaltyConfig': cfg,
            };
          }).toList(growable: false);

          transformed['loyaltyPrograms'] = loyaltyPrograms;
        } catch (_) {}

        return {
          'success': true,
          'statusCode': response.statusCode,
          'data': transformed,
        };
      }

      return {
        'success': false,
        'statusCode': response.statusCode,
        'error': decoded['message'] ?? 'Failed to fetch user details',
      };
    } catch (e) {
      // Network error, timeout, etc. — return statusCode 0 so caller
      // knows this is NOT a 401 and should NOT logout.
      return {'success': false, 'statusCode': 0, 'error': 'Error: $e'};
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

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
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
          .delete(Uri.parse(url), headers: _getAuthHeaders())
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

  Future<Map<String, dynamic>> fetchCalendarPrices({
  required String propertyCode,
  required String startDate,
  required String endDate,
}) async {
  try {
    final response = await http
        .post(
          Uri.parse(_buildUrl('/booking-engine/calendar-prices')),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'propertyCode': propertyCode,
            'startDate': startDate,
            'endDate': endDate,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final decoded = json.decode(response.body);

    if (response.statusCode == 200 && decoded['success'] == true) {
      return {
        'success': true,
        'data': Map<String, double>.from(
          (decoded['data'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, (v as num).toDouble()),
          ),
        ),
        'currencyCode': decoded['currencyCode'] ?? 'INR',
      };
    }

    return {
      'success': false,
      'error': decoded['message'] ?? 'Failed to fetch calendar prices',
    };
  } catch (e) {
    return {'success': false, 'error': 'Error: $e'};
  }
}
}
