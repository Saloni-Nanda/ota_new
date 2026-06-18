import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';
import 'package:royalcontinent/ui/spa/spa_list_page.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class HotelDetailsPage extends StatelessWidget {
  const HotelDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;

    final BatchHotelProperty hotel = args is BatchHotelProperty
        ? args
        : (args is Map<String, dynamic>
            ? BatchHotelProperty.fromJson(args)
            : BatchHotelProperty(
                id: '',
                propertyCode: '',
                propertyName: '',
                propertyEmail: '',
                propertyContact: '',
                starRating: 0,
                description: '',
                image: const [],
                address: HotelAddress(
                  city: '',
                  state: '',
                  country: '',
                  latitude: 0,
                  longitude: 0,
                ),
                propertyType: null,
                propertyCategory: null,
                amenities: const [],
              ));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F8FA),
        body: CustomScrollView(
          slivers: [
            _HeroSliverAppBar(hotel: hotel),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  _SectionLabel(text: 'About This Room'),
                  const SizedBox(height: 10),
                  _AboutCard(text: hotel.description),
                  if (hotel.amenities.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _SectionLabel(text: 'Amenities'),
                    const SizedBox(height: 10),
                    _AmenitiesWrap(amenities: hotel.amenities),
                  ],
                  const SizedBox(height: 24),
                  _SectionLabel(text: 'Location'),
                  const SizedBox(height: 10),
                  _LocationCard(hotel: hotel),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: AppColors.border),
              ),
            ),
            child: _ReserveButton(hotel: hotel),
          ),
        ),
      ),
    );
  }
}

class _HeroSliverAppBar extends StatelessWidget {
  final BatchHotelProperty hotel;
  const _HeroSliverAppBar({required this.hotel});

  Future<void> _shareHotel() async {
    final lat = hotel.address.latitude;
    final lng = hotel.address.longitude;

    final text = 'Check out ${hotel.propertyName} (${hotel.fullAddress})';

    final googleMapsUrl =
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    final appleMapsUrl =
        'https://maps.apple.com/?ll=$lat,$lng&q=${hotel.propertyName.replaceAll(' ', '+')}';
    final wazeUrl = 'https://www.waze.com/ul?ll=$lat,$lng&navigate=yes';

    final shareText = '''$text

📍 Google Maps: $googleMapsUrl
📍 Apple Maps: $appleMapsUrl
📍 Waze: $wazeUrl

⭐ Rating: ${hotel.starRating}/5
🏷️ Type: ${hotel.propertyType ?? 'Hotel'}

${hotel.description.length > 200 ? '${hotel.description.substring(0, 200)}...' : hotel.description}''';

    try {
      if (hotel.heroImageUrl != null && !kIsWeb) {
        try {
          final imageFile = await _downloadImage(hotel.heroImageUrl!);
          if (imageFile != null) {
            await Share.shareXFiles([XFile(imageFile.path)], text: shareText);
          } else {
            await Share.share(shareText);
          }
        } catch (e) {
          await Share.share(shareText);
        }
      } else {
        await Share.share(shareText);
      }
    } catch (_) {}
  }

  Future<File?> _downloadImage(String imageUrl) async {
    try {
      final client = http.Client();
      final response = await client.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        final directory = await getTemporaryDirectory();
        final fileName =
            'hotel_share_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);
        client.close();
        return file;
      }
      client.close();
      return null;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: AppColors.primary,
      elevation: 0,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            hotel.heroImageUrl != null
                ? CachedNetworkImage(
                    imageUrl: hotel.heroImageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(color: AppColors.primary.withOpacity(0.6)),
                    errorWidget: (_, __, ___) =>
                        Container(color: AppColors.primary.withOpacity(0.6)),
                  )
                : Container(color: AppColors.primary.withOpacity(0.6)),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary.withOpacity(0.55),
                    Colors.transparent,
                    AppColors.primary.withOpacity(0.90),
                  ],
                  stops: const [0.0, 0.38, 1.0],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _NavBtn(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Get.back()),
                    _NavBtn(
                        icon: Icons.share_rounded, onTap: _shareHotel),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((hotel.propertyType ?? '').isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withOpacity(0.20),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.secondary.withOpacity(0.45)),
                      ),
                      child: Text(
                        hotel.propertyType!.toUpperCase(),
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                  Text(
                    hotel.propertyName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded,
                          size: 13,
                          color: AppColors.secondary.withOpacity(0.85)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          hotel.fullAddress,
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.65),
                              fontSize: 12.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hotel.starRating > 0) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.star_rounded,
                            color: AppColors.secondary, size: 14),
                        const SizedBox(width: 3),
                        Text(
                          hotel.starRating.toString(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.28),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.18)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 3, width: 30,
                  decoration: BoxDecoration(color: AppColors.primary)),
              const SizedBox(width: 3),
              Container(height: 3, width: 20,
                  decoration: BoxDecoration(color: AppColors.secondary)),
              const SizedBox(width: 3),
              Container(height: 3, width: 10,
                  decoration: BoxDecoration(color: Colors.black)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  final String text;
  const _AboutCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          text,
          style: TextStyle(
              fontSize: 13.5, color: AppColors.textMuted, height: 1.75),
        ),
      ),
    );
  }
}

class _AmenitiesWrap extends StatelessWidget {
  final List amenities;
  const _AmenitiesWrap({required this.amenities});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: amenities
            .map((a) => Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.15)),
                  ),
                  child: Text(
                    a.name,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  final BatchHotelProperty hotel;
  const _LocationCard({required this.hotel});

  void _showMapOptions(BuildContext context) {
    final lat = hotel.address.latitude;
    final lng = hotel.address.longitude;
    final name = hotel.propertyName;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2)),
            ),
            ListTile(
              leading: const Icon(Icons.map, color: Color(0xFF4285F4)),
              title: const Text('Google Maps'),
              subtitle: const Text('Navigate with Google Maps'),
              onTap: () {
                Navigator.pop(context);
                _launchGoogleMaps(lat, lng);
              },
            ),
            if (!Platform.isAndroid)
              ListTile(
                leading: const Icon(Icons.map, color: Color(0xFF34A853)),
                title: const Text('Apple Maps'),
                subtitle: const Text('Navigate with Apple Maps'),
                onTap: () {
                  Navigator.pop(context);
                  _launchAppleMaps(lat, lng, name);
                },
              ),
            ListTile(
              leading:
                  const Icon(Icons.directions_car, color: Color(0xFF33C3FF)),
              title: const Text('Waze'),
              subtitle: const Text('Navigate with Waze'),
              onTap: () {
                Navigator.pop(context);
                _launchWaze(lat, lng);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _launchGoogleMaps(double lat, double lng) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchAppleMaps(
      double lat, double lng, String name) async {
    final encodedName = name.replaceAll(' ', '+');
    final uri =
        Uri.parse('https://maps.apple.com/?ll=$lat,$lng&q=$encodedName');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchWaze(double lat, double lng) async {
    final uri =
        Uri.parse('https://www.waze.com/ul?ll=$lat,$lng&navigate=yes');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hotel.fullAddress,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                  height: 1.5),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.my_location_rounded,
                    color: AppColors.secondary, size: 15),
                const SizedBox(width: 6),
                Text(
                  'Lat ${hotel.address.latitude.toStringAsFixed(4)},  '
                  'Lng ${hotel.address.longitude.toStringAsFixed(4)}',
                  style: TextStyle(
                      fontSize: 12.5, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showMapOptions(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.primary.withOpacity(0.15)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.map_rounded,
                              color: AppColors.secondary, size: 17),
                          const SizedBox(width: 8),
                          Text('Open in Maps',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _launchGoogleMaps(
                        hotel.address.latitude, hotel.address.longitude),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.green.withOpacity(0.15)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_car,
                              color: Colors.green[700], size: 17),
                          const SizedBox(width: 8),
                          Text('Directions',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.green[700])),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Reserve Button ────────────────────────────────────────────────────────────

class _ReserveButton extends StatefulWidget {
  final BatchHotelProperty hotel;
  const _ReserveButton({required this.hotel});

  @override
  State<_ReserveButton> createState() => _ReserveButtonState();
}

class _ReserveButtonState extends State<_ReserveButton> {
  bool _roomsPressed = false;
  bool _spaPressed = false;

  void _onExplore() {
    final authCtrl = Get.find<AuthController>();
    if (!authCtrl.ensureLoggedIn(
      message: 'Login required to view rooms',
      redirectTo: AppRoutes.hotelDetails,
      args: widget.hotel,
    )) return;

    final searchCtrl = Get.find<AppSearchController>();
    final now = DateTime.now();
    searchCtrl.updateSearchPayload({
      'propertyCode': widget.hotel.propertyCode,
      'startDate':
          now.add(const Duration(days: 1)).toIso8601String().split('T')[0],
      'endDate':
          now.add(const Duration(days: 2)).toIso8601String().split('T')[0],
      'guests': {
        'adults': 1,
        'children': 0,
        'rooms': 1,
        'roomsArray': [
          {'adults': 1, 'children': 0, 'childAges': <int>[]},
        ],
      },
      'promocode': '',
    });

    final hotelCtrl = Get.find<HotelController>();
    hotelCtrl.selectedHotel.value = {
      'code': widget.hotel.propertyCode,
      'id': widget.hotel.id,
      'name': widget.hotel.propertyName,
    };

    Get.toNamed(AppRoutes.rooms);
  }

  void _onExploreSpa() {
    Get.to(() => const SpaListPage(), arguments: {
      'propertyCode': widget.hotel.propertyCode,
      'propertyName': widget.hotel.propertyName,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          // ── Explore Rooms ──────────────────────────────────────────────────
          Expanded(
            child: GestureDetector(
              onTapDown: (_) => setState(() => _roomsPressed = true),
              onTapUp: (_) {
                setState(() => _roomsPressed = false);
                _onExplore();
              },
              onTapCancel: () => setState(() => _roomsPressed = false),
              child: AnimatedScale(
                scale: _roomsPressed ? 0.97 : 1.0,
                duration: const Duration(milliseconds: 110),
                child: Container(
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _roomsPressed
                        ? AppColors.primary.withOpacity(0.88)
                        : AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: _roomsPressed
                        ? []
                        : [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.30),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                  ),
                  child: Row(
                    children: [
                      // Icon box
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.bed_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Text
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                           
                            const Text(
                              'Explore Rooms',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white.withOpacity(0.45),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // ── Explore Spa ────────────────────────────────────────────────────
          Expanded(
            child: GestureDetector(
              onTapDown: (_) => setState(() => _spaPressed = true),
              onTapUp: (_) {
                setState(() => _spaPressed = false);
                _onExploreSpa();
              },
              onTapCancel: () => setState(() => _spaPressed = false),
              child: AnimatedScale(
                scale: _spaPressed ? 0.97 : 1.0,
                duration: const Duration(milliseconds: 110),
                child: Container(
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _spaPressed
                        ? AppColors.secondary.withOpacity(0.88)
                        : AppColors.secondary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: _spaPressed
                        ? []
                        : [
                            BoxShadow(
                              color: AppColors.secondary.withOpacity(0.30),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                  ),
                  child: Row(
                    children: [
                      // Icon box
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.spa_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Text
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                          
                            const Text(
                              'Explore Spa',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white.withOpacity(0.45),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}