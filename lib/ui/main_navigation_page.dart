import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/ui/booking/reservations_page.dart';
import 'package:royalcontinent/ui/home/hotels_home_page.dart';
import 'package:royalcontinent/ui/home/hotels_list_page.dart';
import 'package:royalcontinent/ui/profile/profile_page.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = <Widget>[
    HotelsHomePage(),
   // HotelsListPage(),
    // MyBookingsPage(),
    ReservationsPage(),
    ProfilePage(),
  ];

  static const List<String> _titles = <String>[
    'Home',
    //'Explore',
    'My Bookings',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is Map<String, dynamic> && args['selectedIndex'] is int) {
      _selectedIndex = args['selectedIndex'] as int;
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          // BottomNavigationBarItem(
          //   icon: Icon(Icons.explore_outlined),
          //   activeIcon: Icon(Icons.explore),
          //   label: 'Explore',
          // ),
          BottomNavigationBarItem(
            icon: Icon(Icons.book_outlined),
            activeIcon: Icon(Icons.book),
            label: 'My Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        selectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        onTap: _onItemTapped,
      ),
    );
  }
}