import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:royalcontinent/controllers/api_controller.dart';

class AuthController extends GetxController {
  static AuthController get to => Get.find();

  final RxBool isLoggedIn = false.obs;
  final RxString accessToken = ''.obs;
  final RxString sessionCookie = ''.obs;
  final RxString firstName = ''.obs;
  final RxString lastName = ''.obs;
  final RxString email = ''.obs;
  final RxString mobilePhone = ''.obs;
  final RxString userRole = 'Customer'.obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  final ApiController _apiController = Get.find<ApiController>();

  final RxBool authInitialized = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadAuthState();
  }


  Future<void> _loadAuthState() async {
    final prefs = await SharedPreferences.getInstance();


    // Debug: print stored SharedPreferences keys/values to terminal.
    // (Useful to confirm token/cookie-derived token and user fields.)
    // Ignore in release builds.
    // Using print() so it definitely exists in this controller.
    // ignore: avoid_print
    print('--- SharedPreferences Auth State ---');
    for (final key in prefs.getKeys()) {
      // ignore: avoid_print
      print('$key = ${prefs.getString(key) ?? prefs.getBool(key) ?? prefs.getInt(key) ?? prefs.getDouble(key)}');
    }
    // ignore: avoid_print
    print('--- End SharedPreferences Dump ---');


    accessToken.value = prefs.getString('accessToken') ?? '';
    sessionCookie.value = prefs.getString('sessionCookie') ?? '';
    firstName.value = prefs.getString('firstName') ?? '';
    lastName.value = prefs.getString('lastName') ?? '';
    email.value = prefs.getString('email') ?? '';
    mobilePhone.value = prefs.getString('mobilePhone') ?? '';
    userRole.value = prefs.getString('userRole') ?? 'Customer';
    isLoggedIn.value = accessToken.value.isNotEmpty || sessionCookie.value.isNotEmpty;

    if (isLoggedIn.value) {
      final ok = await refreshCurrentUser();
      if (!ok) {
        // Token/session exists but API says access denied/invalid.
        await logout();
      }
    }

    authInitialized.value = true;
  }


  Future<bool> refreshCurrentUser() async {
    try {
      final result = await _apiController.fetchUserDetails();
      if (result['success'] == true && result['data'] is Map) {
        final prefs = await SharedPreferences.getInstance();
        await _saveUserDetails(Map<String, dynamic>.from(result['data']), prefs);
        return true;
      }

      // Backend returned success=false or unexpected payload.
      return false;
    } catch (_) {
      return false;
    }
  }



  Future<bool> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String mobilePhone,
    bool promotionalEmailEnabled = true,
  }) async {
    isLoading.value = true;
    error.value = '';

    try {
      final result = await _apiController.registerCustomer({
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
        'mobilePhone': mobilePhone,
        'promotionalEmailEnabled': promotionalEmailEnabled,
      });

      if (result['success'] == true) {
        return true;
      } else {
        error.value = result['message'] ?? 'Registration failed';
        return false;
      }
    } catch (e) {
      error.value = 'Error: $e';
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
    if (email.value.isNotEmpty) {
      return email.value.split('@').first;
    }
    return 'Guest';
  }

  String get displayRole {
    return userRole.value.isNotEmpty ? userRole.value : 'Customer';
  }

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
        final dataDynamic = result['data'];

        // Backend sometimes returns success without a `data` object.
        // Avoid hard-casting null -> Map and crashing.
        // For cookie-based login flows, `data` can be absent; in that case
        // we proceed to home page and fetch user details from `/ota/users`.
        Map<String, dynamic> data = {};
        if (dataDynamic is Map) {
          data = Map<String, dynamic>.from(dataDynamic as Map);
        }


        // Prefer token from response, but support cookie-based auth if token is not present.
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

        // If cookie-based auth is used, backend may not return an accessToken.
        // We still mark the user as logged in and attempt to fetch user details.
        isLoggedIn.value = true;

        // Backend may use cookie-based sessions; the response may not provide a
        // real token string, so we also try to persist the raw token fields.
        await prefs.setString('accessToken', token);
        accessToken.value = token;

        if (result['cookie'] is String && (result['cookie'] as String).isNotEmpty) {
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

        // Debug
        // ignore: avoid_print
        print('Login stored accessToken token="${token}" sessionCookie="${sessionCookie.value}"');

        // Always fetch user data from `/ota/users` after login
        // (works for both token and cookie-based auth).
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
        error.value = result['message'] ?? 'Login failed';
        return false;
      }
    } catch (e) {
      error.value = 'Error: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _saveUserDetails(Map<String, dynamic> data, SharedPreferences prefs) async {
    final userData = _extractUserData(data);
    firstName.value = userData['firstName'] ?? '';
    lastName.value = userData['lastName'] ?? '';
    email.value = userData['email'] ?? '';
    mobilePhone.value = userData['mobilePhone'] ?? '';
    userRole.value = userData['userRole'] ?? 'Customer';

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
      if (name == 'revvChillOtaAccess' && value.isNotEmpty) {
        return value;
      }
    }

    if (parts.isNotEmpty) {
      final firstPair = parts.first.trim().split('=');
      if (firstPair.length >= 2) {
        return firstPair.sublist(1).join('=').trim();
      }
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

    return {
      'firstName': payload['firstName']?.toString() ?? '',
      'lastName': payload['lastName']?.toString() ?? '',
      'email': payload['email']?.toString() ?? '',
      'mobilePhone': payload['mobilePhone']?.toString() ?? payload['phone']?.toString() ?? '',
      'userRole': payload['role']?.toString() ?? payload['userRole']?.toString() ?? 'Customer',
    };
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('accessToken');
    await prefs.remove('sessionCookie');
    await prefs.remove('firstName');
    await prefs.remove('lastName');
    await prefs.remove('email');
    await prefs.remove('mobilePhone');
    await prefs.remove('userRole');
    accessToken.value = '';
    sessionCookie.value = '';
    firstName.value = '';
    lastName.value = '';
    email.value = '';
    mobilePhone.value = '';
    userRole.value = 'Customer';
    isLoggedIn.value = false;
  }
}
