import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/ui/booking/booking_details_page.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_snackbar.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage>
    with SingleTickerProviderStateMixin {
  final AuthController _authCtrl = Get.find<AuthController>();
  final HotelController _hotelController = Get.find<HotelController>();
  final TextEditingController _bookingCodeController = TextEditingController();
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  String? _selectedPropertyCode;
  bool _isFetchingHotels = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));

    _loadHotelsIfNeeded();
  }

  @override
  void dispose() {
    _bookingCodeController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadHotelsIfNeeded() async {
    setState(() {
      _errorMessage = null;
      _isFetchingHotels = true;
    });

    try {
      if (_hotelController.apiHotels.isEmpty) {
        await _hotelController.fetchHotelsFromApi();
      }
      if (_hotelController.apiHotels.isNotEmpty) {
        _selectedPropertyCode = _hotelController.apiHotels.first.propertyCode;
      }
    } catch (_) {
      _errorMessage = 'Failed to load hotels. Please try again.';
    } finally {
      if (mounted) {
        setState(() => _isFetchingHotels = false);
        _animController.forward(from: 0);
      }
    }
  }

  void _onFetchBooking() {
    final bookingCode = _bookingCodeController.text.trim();
    final propertyCode = _selectedPropertyCode;

    if (propertyCode == null || propertyCode.isEmpty) {
      setState(() => _errorMessage = 'Please select a hotel first.');
      return;
    }
    if (bookingCode.isEmpty) {
      setState(() => _errorMessage = 'Please enter your booking code.');
      return;
    }
    setState(() => _errorMessage = null);

    Get.to(() => BookingDetailsPage(
          bookingCode: bookingCode,
          propertyCode: propertyCode,
        ));
  }

  @override
  Widget build(BuildContext context) {
    if (!_authCtrl.isLoggedIn.value) {
      Future.microtask(() {
        AppSnackbar.info('Please log in to view your bookings');
        Get.offNamed(AppRoutes.login);
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeaderLabel(),
                      const SizedBox(height: 28),
                      _buildFormCard(),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        _buildErrorBanner(),
                      ],
                      const SizedBox(height: 24),
                      _buildFetchButton(),
                      if (_isFetchingHotels) ...[
                        const SizedBox(height: 32),
                        const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                            strokeWidth: 2,
                          ),
                        ),
                      ],
                      if (!_isFetchingHotels &&
                          _hotelController.apiHotels.isEmpty)
                        _buildEmptyState(),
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

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      pinned: true,
      expandedHeight: 160,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Subtle decorative gradient top band
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary.withOpacity(0.07),
                    AppColors.background,
                  ],
                ),
              ),
            ),
            // Decorative circle accent
            Positioned(
              top: -30,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withOpacity(0.05),
                ),
              ),
            ),
            Positioned(
              bottom: 20,
              left: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'My Bookings',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // 3-bar accent matching app's SectionLabel style
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 3,
                        width: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        height: 3,
                        width: 32,
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        height: 3,
                        width: 20,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // leading: GestureDetector(
      //   onTap: () => Get.back(),
      //   child: Container(
      //     margin: const EdgeInsets.all(8),
      //     decoration: BoxDecoration(
      //       color: AppColors.border.withOpacity(0.5),
      //       borderRadius: BorderRadius.circular(10),
      //     ),
      //     child: Icon(Icons.arrow_back_ios_new_rounded,
      //         size: 16, color: AppColors.textDark),
      //   ),
      // ),
    );
  }

  Widget _buildHeaderLabel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Find Your Reservation',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Select your hotel and enter the booking code from your confirmation email.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textMuted,
            height: 1.55,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Hotel Property', Icons.hotel_rounded),
          const SizedBox(height: 8),
          _buildHotelDropdown(),
          const SizedBox(height: 20),
          _buildFieldLabel('Booking Code', Icons.confirmation_number_rounded),
          const SizedBox(height: 8),
          _buildBookingCodeField(),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }

  Widget _buildHotelDropdown() {
    return Obx(() {
      final hotels = _hotelController.apiHotels;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: hotels.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Loading hotels…',
                    style: TextStyle(color: AppColors.textMuted)),
              )
            : DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedPropertyCode,
                  icon: Icon(Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primary),
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  items: hotels
                      .map((hotel) => DropdownMenuItem(
                            value: hotel.propertyCode,
                            child: Text(hotel.propertyName),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedPropertyCode = value);
                  },
                ),
              ),
      );
    });
  }

  Widget _buildBookingCodeField() {
    return TextField(
      controller: _bookingCodeController,
      textCapitalization: TextCapitalization.characters,
      keyboardType: TextInputType.text,
      style: TextStyle(
        color: AppColors.textDark,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
      ),
      decoration: InputDecoration(
        hintText: 'e.g. RC-123456',
        hintStyle: TextStyle(
          color: AppColors.textMuted.withOpacity(0.5),
          letterSpacing: 0.5,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        suffixIcon: Icon(Icons.qr_code_rounded,
            color: AppColors.textMuted, size: 20),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: Colors.red.shade600, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFetchButton() {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: _onFetchBooking,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.search_rounded, size: 20),
            SizedBox(width: 8),
            Text(
              'Fetch Booking Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.hotel_rounded,
                size: 32, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            'No Hotels Available',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'Please reload or try again later.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _loadHotelsIfNeeded,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reload Hotels'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: BorderSide(color: AppColors.primary),
              padding:
                  const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}