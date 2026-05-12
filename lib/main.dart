import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/controllers/chat_controller.dart';
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/controllers/wishlist_controller.dart';
import 'package:royalcontinent/models/booking_model.dart';
import 'package:royalcontinent/models/chat_message.dart';
import 'package:royalcontinent/services/hive_service.dart';
import 'package:royalcontinent/ui/home/hotels_home_page.dart';
import 'package:royalcontinent/ui/auth/splash_page.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RoyalContinentalApp());
}

class RoyalContinentalApp extends StatelessWidget {
  const RoyalContinentalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Revchill-direct',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: const AppInitializer(),
      getPages: AppRoutes.routes,
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  late final Future<void> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeApp();
  }

  Future<void> _initializeApp() async {
    await dotenv.load(fileName: '.env');

    await Hive.initFlutter();
    Hive.registerAdapter(BookingModelAdapter());
    Hive.registerAdapter(GuestAdapter());
    Hive.registerAdapter(ChatMessageAdapter());

    final hiveService = HiveService();
    await hiveService.init();
    Get.put(hiveService, permanent: true);
    Get.put(ApiController(), permanent: true);
    Get.put(AuthController(), permanent: true);
    Get.put(HotelController(), permanent: true);
    Get.put(AppSearchController(), permanent: true);
    Get.put(WishlistController(), permanent: true);
    Get.put(ChatController(), permanent: true);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Init failed: ${snapshot.error}'),
            ),
          );
        }

        return const SplashPage();
      },
    );
  }
}
