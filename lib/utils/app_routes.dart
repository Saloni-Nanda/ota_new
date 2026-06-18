import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/ui/home/hotels_home_page.dart';

import 'package:royalcontinent/ui/home/hotels_list_page.dart';
import 'package:royalcontinent/ui/home/wishlist_page.dart';
import 'package:royalcontinent/ui/home/hotel_details_page.dart';
import 'package:royalcontinent/ui/auth/splash_page.dart';
import 'package:royalcontinent/ui/auth/login_page.dart';
import 'package:royalcontinent/ui/auth/register_page.dart';
import 'package:royalcontinent/ui/auth/forgot_password_page.dart';
import 'package:royalcontinent/ui/main_navigation_page.dart';
import 'package:royalcontinent/ui/booking/reservations_page.dart';
import 'package:royalcontinent/ui/profile/profile_page.dart';
import 'package:royalcontinent/ui/rooms/room_screen.dart';
import 'package:royalcontinent/ui/rooms/room_details_screen.dart';
import 'package:royalcontinent/ui/spa/spa_list_page.dart';
import 'package:royalcontinent/ui/spa/spa_details_page.dart';
import 'package:royalcontinent/ui/spa/spa_bookings_page.dart';


class AppRoutes {
  static const home = '/';
  static const rooms = '/rooms';
  static const roomDetails = '/room-details';
  static const batchHotels = '/batch-hotels';
  static const wishlist = '/wishlist';
  static const reservations = '/reservations';
  static const hotelDetails = '/hotel-details';

  static const spaList = '/spa-list';
  static const spaDetails = '/spa-details';
  static const spaBookings = '/spa-bookings';

  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const main = '/main';

  static const profile ='/profile';

  static final routes = [
    GetPage(name: home, page: () => const HotelsHomePage()),
    GetPage(name: rooms, page: () => const RoomScreen()),
    GetPage(name: roomDetails, page: () => const RoomDetailsScreen()),
    GetPage(name: batchHotels, page: () => const HotelsListPage()),
    GetPage(name: wishlist, page: () => const WishlistPage()),
    GetPage(name: reservations, page: () => const ReservationsPage()),
    GetPage(name:profile, page: () => const ProfilePage()),
    GetPage(name: hotelDetails, page: () => const HotelDetailsPage()),

    GetPage(
      name: spaList,
      page: () => const SpaListPage(),
    ),
    GetPage(
      name: spaDetails,
      page: () {
        final args = Get.arguments;
        final spa =
            args is Map<String, dynamic> ? args['spa'] as Map<String, dynamic>? : null;
        if (spa == null) {
          return const Scaffold(
            body: Center(child: Text('Spa details unavailable.')),
          );
        }
        return SpaDetailsPage(spa: spa);
      },
    ),
    GetPage(
      name: spaBookings,
      page: () => const SpaBookingsPage(embedded: false),
    ),

    GetPage(name: splash, page: () => const SplashPage()),
    GetPage(name: login, page: () => const LoginPage()),
    GetPage(name: register, page: () => const RegisterPage()),
    GetPage(name: forgotPassword, page: () => const ForgotPasswordPage()),
    GetPage(name: main, page: () => const MainNavigationPage()),
  ];
}

