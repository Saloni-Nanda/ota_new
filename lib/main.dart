import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/controllers/chat_controller.dart';
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/models/booking_model.dart';
import 'package:royalcontinent/models/chat_message.dart';
import 'package:royalcontinent/services/hive_service.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');

    await Hive.initFlutter();
    Hive.registerAdapter(BookingModelAdapter());
    Hive.registerAdapter(GuestAdapter());
    Hive.registerAdapter(ChatMessageAdapter());

    final hiveService = HiveService();
    await hiveService.init();
    Get.put(hiveService, permanent: true);

    Get.put(AuthController(),      permanent: true);
    Get.put(HotelController(),     permanent: true);
    Get.put(AppSearchController(), permanent: true);
    Get.put(ChatController(),      permanent: true);
    Get.put(ApiController(),       permanent: true);

    runApp(const RoyalContinentalApp());
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Init failed: $e')),
        ),
      ),
    );
  }
}

class RoyalContinentalApp extends StatelessWidget {
  const RoyalContinentalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Royal Continental',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        scaffoldBackgroundColor: AppColors.background,
      ),
      initialRoute: AppRoutes.home,
      getPages: AppRoutes.routes,
    );
  }
}
