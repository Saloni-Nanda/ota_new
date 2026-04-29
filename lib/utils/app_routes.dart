import 'package:get/get.dart';
import 'package:royalcontinent/ui/home/hotels_home_page.dart';
import 'package:royalcontinent/ui/home/group_detail_page.dart';
import 'package:royalcontinent/ui/rooms/room_screen.dart';
import 'package:royalcontinent/ui/rooms/room_details_screen.dart';

class AppRoutes {
  static const home = '/';
  static const rooms = '/rooms';
  static const roomDetails = '/room-details';
  static const groupDetail = '/group-detail';

  static final routes = [
    GetPage(name: home, page: () => const HotelsHomePage()),
    GetPage(name: groupDetail, page: () => const GroupDetailPage()),
    GetPage(name: rooms, page: () => const RoomScreen()),
    GetPage(name: roomDetails, page: () => const RoomDetailsScreen()),
  ];
}
