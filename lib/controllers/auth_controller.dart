import 'dart:convert';

import 'package:get/get.dart';
import 'package:royalcontinent/controllers/wishlist_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_snackbar.dart';

class AuthController extends GetxController {
  static AuthController get to => Get.find();

  final RxBool isLoggedIn = false.obs;
  final RxString accessToken = ''.obs;
  final RxString sessionCookie = ''.obs;
  final RxString customerId = ''.obs;
  final RxString firstName = ''.obs;
  final RxString lastName = ''.obs;
  final RxString email = ''.obs;
  final RxString mobilePhone = ''.obs;
  final RxString userRole = 'Customer'.obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;
  final RxBool authInitialized = false.obs;
  final Rxn<Map<String, dynamic>> user = Rxn<Map<String, dynamic>>();
  /// Backwards-compatible alias used by older UI code.
  Rxn<Map<String, dynamic>> get customerData => user;

  final ApiController _apiController = Get.find<ApiController>();

  @override
  void onInit() {
    super.onInit();
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    final prefs = await SharedPreferences.getInstance();

    // Step 1: Load everything from SharedPreferences immediately
    accessToken.value  = prefs.getString('accessToken')  ?? '';
    sessionCookie.value= prefs.getString('sessionCookie') ?? '';
    customerId.value   = prefs.getString('customerId')   ?? '';
    firstName.value    = prefs.getString('firstName')    ?? '';
    lastName.value     = prefs.getString('lastName')     ?? '';
    email.value        = prefs.getString('email')        ?? '';
    mobilePhone.value  = prefs.getString('mobilePhone')  ?? '';
    userRole.value     = prefs.getString('userRole')     ?? 'Customer';

    isLoggedIn.value = accessToken.value.isNotEmpty || sessionCookie.value.isNotEmpty;

    // Step 2: Show the UI immediately with cached data
    authInitialized.value = true;

    // Load cached full user JSON if present
    final userJson = prefs.getString('userData') ?? '';
    if (userJson.isNotEmpty) {
      try {
        final parsed = json.decode(userJson) as Map<String, dynamic>;
        user.value = Map<String, dynamic>.from(parsed);
      } catch (_) {
        user.value = null;
      }
    }

    // Step 3: Silently refresh in background — only logout on explicit 401
    if (isLoggedIn.value) {
      final expired = await _isTokenExpired();
      if (expired) {
        await logout(showExpiredMessage: true);
      } else {
        // Refresh silently; ignore network/server errors (keep cached data)
        await refreshCurrentUser();
      }
    }
  }

  Future<bool> refreshCurrentUser() async {
    try {
      final result = await _apiController.fetchUserDetails();
      if (result['success'] == true && result['data'] is Map) {
        final prefs = await SharedPreferences.getInstance();
        await _saveUserDetails(
            Map<String, dynamic>.from(result['data']), prefs);
        return true;
      }
      // API returned an error — keep cached data, don't logout
      return false;
    } catch (_) {
      // Network error — keep cached data, don't logout
      return false;
    }
  }

  /// Returns true ONLY when the server explicitly responds with 401 Unauthorized.
  /// Network errors, 500s, timeouts etc. return false (keep the user logged in).
  Future<bool> _isTokenExpired() async {
    try {
      final result = await _apiController.fetchUserDetailsWithStatus();
      return result['statusCode'] == 401;
    } catch (_) {
      return false; // network error → assume token still valid
    }
  }

  Rxn<String> redirectRoute = Rxn<String>();
  Rxn<dynamic> redirectArgs = Rxn<dynamic>();

  void setRedirect({String? route, dynamic args}) {
    redirectRoute.value = route;
    redirectArgs.value = args;
  }

  bool ensureLoggedIn({
    String message = 'Please log in to continue',
    String? redirectTo,
    dynamic args,
  }) {
    if (isLoggedIn.value) return true;
    AppSnackbar.info(message);

    // Store where the user should go after login.
    setRedirect(route: redirectTo, args: args);

    Get.toNamed(AppRoutes.login);
    return false;
  }

  Future<bool> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    error.value = '';

    try {
      final result = await _apiController.registerCustomer({
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
      });

      if (result['success'] == true) {
        // Handle response similar to login - auto-login after registration
        final message = (result['message'] as String?)?.trim();
        if (message != null && message.isNotEmpty) {
          AppSnackbar.success(message);
        }

        final dataDynamic = result['data'];
        Map<String, dynamic> data = {};
        if (dataDynamic is Map) {
          data = Map<String, dynamic>.from(dataDynamic as Map);
        }

        // Extract token from response (same as login)
        String token = (data['accessToken'] as String?) ??
            (data['token'] as String?) ??
            ((data['user'] is Map)
                ? (data['user'] as Map)['accessToken'] as String?
                : null) ??
            ((data['customer'] is Map)
                ? (data['customer'] as Map)['accessToken'] as String?
                : null) ??
            '';

        final prefs = await SharedPreferences.getInstance();
        isLoggedIn.value = true;

        if (token.isNotEmpty) {
          await prefs.setString('accessToken', token);
          accessToken.value = token;
        }

        // Save user details (same as login)
        await _saveUserDetails(data, prefs);

        // Handle cookie if present (same as login)
        if (result['cookie'] is String &&
            (result['cookie'] as String).isNotEmpty) {
          final cookieValue = result['cookie'] as String;
          await prefs.setString('sessionCookie', cookieValue);
          sessionCookie.value = cookieValue;

          if (token.isEmpty) {
            final cookieToken = _extractTokenFromCookie(cookieValue);
            if (cookieToken.isNotEmpty) {
              token = cookieToken;
              await prefs.setString('accessToken', token);
              accessToken.value = token;
            }
          }
        }

        // Fetch and save complete user details (same as login)
        final userResult = await _apiController.fetchUserDetails();
        if (userResult['success'] == true) {
          final userDataDynamic = userResult['data'];
          if (userDataDynamic is Map) {
            final userData = Map<String, dynamic>.from(userDataDynamic);
            await _saveUserDetails(userData, prefs);
          }
        }

        return true;
      } else {
        // Handle error response (same as login)
        final message = (result['message'] as String?) ??
            (result['error'] as String?) ??
            'Registration failed';
        error.value = message;
        return false;
      }
    } catch (e) {
      const message = 'An unexpected error occurred. Please try again.';
      error.value = message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  String get fullName {
    final first = firstName.value.trim();
    final last = lastName.value.trim();
    if (first.isEmpty && last.isEmpty) return '';
    if (first.isEmpty) return last;
    if (last.isEmpty) return first;
    return '$first $last';
  }

  String get greetingName {
    if (firstName.value.isNotEmpty) return firstName.value;
    if (email.value.isNotEmpty) return email.value.split('@').first;
    return 'Guest';
  }

  String get displayRole =>
      userRole.value.isNotEmpty ? userRole.value : 'Customer';

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    error.value = '';

    try {
      final result = await _apiController.loginCustomer({
        'email': email,
        'password': password,
      });

      if (result['success'] == true) {
        final message = (result['message'] as String?)?.trim();
        if (message != null && message.isNotEmpty) {
          AppSnackbar.success(message);
        }

        final dataDynamic = result['data'];
        Map<String, dynamic> data = {};
        if (dataDynamic is Map) {
          data = Map<String, dynamic>.from(dataDynamic as Map);
        }

        String token = (data['accessToken'] as String?) ??
            (data['token'] as String?) ??
            ((data['user'] is Map)
                ? (data['user'] as Map)['accessToken'] as String?
                : null) ??
            ((data['customer'] is Map)
                ? (data['customer'] as Map)['accessToken'] as String?
                : null) ??
            '';

        final prefs = await SharedPreferences.getInstance();
        isLoggedIn.value = true;

        await prefs.setString('accessToken', token);
        accessToken.value = token;

        await _saveUserDetails(data, prefs);

        if (result['cookie'] is String &&
            (result['cookie'] as String).isNotEmpty) {
          final cookieValue = result['cookie'] as String;
          await prefs.setString('sessionCookie', cookieValue);
          sessionCookie.value = cookieValue;

          if (token.isEmpty) {
            final cookieToken = _extractTokenFromCookie(cookieValue);
            if (cookieToken.isNotEmpty) {
              token = cookieToken;
              await prefs.setString('accessToken', token);
              accessToken.value = token;
            }
          }
        }

        final userResult = await _apiController.fetchUserDetails();
        if (userResult['success'] == true) {
          final userDataDynamic = userResult['data'];
          if (userDataDynamic is Map) {
            final userData = Map<String, dynamic>.from(userDataDynamic);
            await _saveUserDetails(userData, prefs);
          }
        }

        return true;
      } else {
        final message = (result['message'] as String?) ??
            (result['error'] as String?) ??
            'Login failed';
        error.value = message;
        return false;
      }
    } catch (e) {
      const message = 'An unexpected error occurred. Please try again.';
      error.value = message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _saveUserDetails(
      Map<String, dynamic> data, SharedPreferences prefs) async {
    final userData = _extractUserData(data);
    final userCustomerId = userData['customerId'] ?? '';
    firstName.value = userData['firstName'] ?? '';
    lastName.value = userData['lastName'] ?? '';
    email.value = userData['email'] ?? '';
    mobilePhone.value = userData['mobilePhone'] ?? '';
    userRole.value = userData['userRole'] ?? 'Customer';
    customerId.value = userCustomerId;

    // Store the full raw user object for screens that need more data
    try {
      final raw = (data.containsKey('user') && data['user'] is Map)
          ? Map<String, dynamic>.from(data['user'] as Map)
          : (data.containsKey('customer') && data['customer'] is Map)
              ? Map<String, dynamic>.from(data['customer'] as Map)
              : Map<String, dynamic>.from(data);
      user.value = raw;
      await prefs.setString('userData', json.encode(raw));
    } catch (_) {
      user.value = null;
      await prefs.remove('userData');
    }

    await prefs.setString('customerId', userCustomerId);
    await prefs.setString('firstName', firstName.value);
    await prefs.setString('lastName', lastName.value);
    await prefs.setString('email', email.value);
    await prefs.setString('mobilePhone', mobilePhone.value);
    await prefs.setString('userRole', userRole.value);
  }

  String _extractTokenFromCookie(String cookie) {
    final parts = cookie.split(';');
    for (final part in parts) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final keyValue = trimmed.split('=');
      if (keyValue.length < 2) continue;
      final name = keyValue.first.trim();
      final value = keyValue.sublist(1).join('=').trim();
      if (name == 'revvChillOtaAccess' && value.isNotEmpty) return value;
    }
    if (parts.isNotEmpty) {
      final firstPair = parts.first.trim().split('=');
      if (firstPair.length >= 2) return firstPair.sublist(1).join('=').trim();
    }
    return '';
  }

  Map<String, String> _extractUserData(Map<String, dynamic> data) {
    var payload = data;
    if (payload.containsKey('user') && payload['user'] is Map) {
      payload = Map<String, dynamic>.from(payload['user'] as Map);
    } else if (payload.containsKey('customer') && payload['customer'] is Map) {
      payload = Map<String, dynamic>.from(payload['customer'] as Map);
    }

    final rawFirstName = payload['firstName']?.toString() ??
        payload['first_name']?.toString() ??
        '';
    final rawLastName = payload['lastName']?.toString() ??
        payload['last_name']?.toString() ??
        '';
    final rawFullName = payload['name']?.toString() ??
        payload['fullName']?.toString() ??
        payload['displayName']?.toString() ??
        payload['userName']?.toString() ??
        '';
    final parsedName = _parseUserFullName(rawFullName);

    final firstName = rawFirstName.isNotEmpty
        ? rawFirstName
        : parsedName['firstName'] ?? '';
    final lastName = rawLastName.isNotEmpty
        ? rawLastName
        : parsedName['lastName'] ?? '';

    return {
      'customerId': payload['id']?.toString() ??
          payload['customerId']?.toString() ??
          '',
      'firstName': firstName,
      'lastName': lastName,
      'email': payload['email']?.toString() ??
          payload['userEmail']?.toString() ??
          payload['emailAddress']?.toString() ??
          payload['user_email']?.toString() ??
          '',
      'mobilePhone': payload['mobilePhone']?.toString() ??
          payload['phone']?.toString() ??
          payload['phoneNumber']?.toString() ??
          payload['mobile']?.toString() ??
          '',
      'userRole': payload['role']?.toString() ??
          payload['userRole']?.toString() ??
          payload['user_role']?.toString() ??
          'Customer',
    };
  }

  Map<String, String> _parseUserFullName(String? fullName) {
    if (fullName == null || fullName.trim().isEmpty) {
      return {'firstName': '', 'lastName': ''};
    }

    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return {'firstName': parts.first, 'lastName': ''};
    }

    return {
      'firstName': parts.first,
      'lastName': parts.sublist(1).join(' '),
    };
  }

  Future<void> logout({bool showExpiredMessage = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('accessToken');
    await prefs.remove('sessionCookie');
    await prefs.remove('customerId');
    await prefs.remove('firstName');
    await prefs.remove('lastName');
    await prefs.remove('email');
    await prefs.remove('mobilePhone');
    await prefs.remove('userRole');
    accessToken.value = '';
    sessionCookie.value = '';
    customerId.value = '';
    firstName.value = '';
    lastName.value = '';
    email.value = '';
    mobilePhone.value = '';
    userRole.value = 'Customer';
    isLoggedIn.value = false;

    if (Get.isRegistered<WishlistController>()) {
      Get.find<WishlistController>().clearWishlist();
    }

    if (showExpiredMessage) {
      AppSnackbar.warning(
        'Your session has expired. Please sign in again.',
        actionLabel: 'OK',
      );
    }
  }

  /// Send OTP to email for password reset.
  Future<bool> sendOtpForPasswordReset({required String email}) async {
    isLoading.value = true;
    error.value = '';

    try {
      final result = await _apiController.sendOtp(email: email);
      if (result['success'] == true) {
        return true;
      }
      error.value = result['message'] ?? result['error'] ?? 'Failed to send OTP';
      return false;
    } catch (_) {
      error.value = 'An unexpected error occurred. Please try again.';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Verify OTP and set new password.
  Future<bool> verifyOtpAndResetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    isLoading.value = true;
    error.value = '';

    try {
      final result = await _apiController.verifyOtp(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );

      if (result['success'] == true) {
        return true;
      }

      error.value = result['message'] ?? result['error'] ?? 'Failed to verify OTP';
      return false;
    } catch (_) {
      error.value = 'An unexpected error occurred. Please try again.';
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}