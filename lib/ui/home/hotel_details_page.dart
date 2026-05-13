// lib/ui/pages/hotel_details_page.dart
//
// Redesigned hotel details page — uses AppColors.primary & AppColors.secondary.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';
import 'package:royalcontinent/utils/app_theme.dart';
import 'package:royalcontinent/utils/app_routes.dart';

class HotelDetailsPage extends StatelessWidget {
  const HotelDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;

    // Route arguments are not always strongly typed.
    // Some pages pass `BatchHotelProperty`, others pass a raw `Map`.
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
            _HeroAppBar(hotel: hotel),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // const SizedBox(height: 20),
                  // _StatsRow(hotel: hotel),
                  // const SizedBox(height: 18),
                  // _CheckInBar(hotel: hotel),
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
                  const SizedBox(height: 32),
                  _ReserveButton(hotel: hotel),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Hero SliverAppBar ──────────────────────────────────────────────────────────
class _HeroAppBar extends StatelessWidget {
  final BatchHotelProperty hotel;
  const _HeroAppBar({required this.hotel});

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
            // Hero photo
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

            // Dual scrim: top nav area + bottom text area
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

            // Nav row — back + share
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _NavBtn(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Get.back(),
                    ),
                    _NavBtn(
                      icon: Icons.ios_share_rounded,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),

            // Hotel name, property type badge, address — bottom overlay
            Positioned(
              bottom: 20, left: 20, right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Property type kicker badge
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

                  // Property name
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

                  // Address row + star rating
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
                            fontSize: 12.5,
                          ),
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
                            fontWeight: FontWeight.w700,
                          ),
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

// ── Nav circle button ──────────────────────────────────────────────────────────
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

// ── Stats row ──────────────────────────────────────────────────────────────────
// class _StatsRow extends StatelessWidget {
//   final BatchHotelProperty hotel;
//   const _StatsRow({required this.hotel});

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: Row(
//         children: [
//           _StatTile(
//             icon: Icons.straighten_rounded,
//             value: '${hotel.roomSize ?? "—"} sqft',
//             label: 'Room size',
//           ),
//           const SizedBox(width: 10),
//           _StatTile(
//             icon: Icons.landscape_rounded,
//             value: hotel.viewType ?? 'Others',
//             label: 'View',
//           ),
//           const SizedBox(width: 10),
//           _StatTile(
//             icon: Icons.people_rounded,
//             value: '${hotel.maxOccupancy ?? 3} guests',
//             label: 'Max capacity',
//           ),
//         ],
//       ),
//     );
//   }
// }

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatTile(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.secondary, size: 22),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Check-in / Check-out bar ───────────────────────────────────────────────────
class _CheckInBar extends StatelessWidget {
  final BatchHotelProperty hotel;
  const _CheckInBar({required this.hotel});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            // Check-in block
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CHECK-IN',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: Colors.white.withOpacity(0.50),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '8 May',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'From 14:00',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.45),
                    ),
                  ),
                ],
              ),
            ),

            // Night count pill — uses secondary color
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.secondary.withOpacity(0.40)),
              ),
              child: Column(
                children: [
                  Text(
                    '1',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
                  ),
                  Text(
                    'Night',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.secondary.withOpacity(0.70),
                    ),
                  ),
                ],
              ),
            ),

            // Check-out block
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'CHECK-OUT',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: Colors.white.withOpacity(0.50),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '9 May',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Until 12:00',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.45),
                    ),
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

// ── Section label ──────────────────────────────────────────────────────────────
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
              Container(
                height: 3,
                width: 30,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  //borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 3),
              Container(
                height: 3,
                width: 20,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  //borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 3),
              Container(
                height: 3,
                width: 10,
                decoration: BoxDecoration(
                  color: Colors.black,
                 // borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── About card ─────────────────────────────────────────────────────────────────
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
            fontSize: 13.5,
            color: AppColors.textMuted,
            height: 1.75,
          ),
        ),
      ),
    );
  }
}

// ── Amenities wrap — uses primary/secondary tints ──────────────────────────────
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
            .map(
              (a) => Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 7),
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
                    color: AppColors.primary,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

// ── Location card ──────────────────────────────────────────────────────────────
class _LocationCard extends StatelessWidget {
  final BatchHotelProperty hotel;
  const _LocationCard({required this.hotel});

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
                height: 1.5,
              ),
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
            GestureDetector(
              onTap: () => _launchMaps(hotel),
              child: Container(
                width: double.infinity,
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
                    Text(
                      'Open in Maps',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Reserve button ─────────────────────────────────────────────────────────────
class _ReserveButton extends StatefulWidget {
  final BatchHotelProperty hotel;
  const _ReserveButton({required this.hotel});

  @override
  State<_ReserveButton> createState() => _ReserveButtonState();
}

class _ReserveButtonState extends State<_ReserveButton> {
  bool _pressed = false;

  void _onExplore() {
    final searchCtrl = Get.find<AppSearchController>();
    final now = DateTime.now();
    searchCtrl.updateSearchPayload({
      'propertyCode': widget.hotel.propertyCode,
      'startDate': now
          .add(const Duration(days: 1))
          .toIso8601String()
          .split('T')[0],
      'endDate': now
          .add(const Duration(days: 2))
          .toIso8601String()
          .split('T')[0],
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          _onExplore();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          height: 58,
          decoration: BoxDecoration(
            color: _pressed
                ? AppColors.primary.withOpacity(0.88)
                : AppColors.primary,
            borderRadius: BorderRadius.circular(18),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.32),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.calendar_month_rounded,
                  color: AppColors.secondary, size: 20),
              const SizedBox(width: 10),
              const Text(
                'Explore Rooms',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white54, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Maps launcher helper ───────────────────────────────────────────────────────
Future<void> _launchMaps(BatchHotelProperty hotel) async {
  final lat = hotel.address.latitude;
  final lng = hotel.address.longitude;
  final url =
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
  final uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}