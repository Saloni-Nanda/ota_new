import 'package:flutter/material.dart';
import 'package:royalcontinent/utils/app_theme.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/search_controller.dart'
    as search_ctrl;
import 'package:royalcontinent/controllers/hotel_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'dart:convert';
import 'payment_page.dart';
import 'package:royalcontinent/ui/widgets/dialog.dart';
import 'package:royalcontinent/ui/booking/price_breakdown_widget.dart';

class BookingPage extends StatefulWidget {
  final Map<String, dynamic> room;
  final Map<String, dynamic> ratePlan;
  final int totalGuests;
  final int adults;
  final int children;
  final String startDate;
  final String endDate;
  final String propertyId;
  final String propertyCode;
  final String hotelName;
  final List<Map<String, dynamic>>? addons;
  final bool discountApplied;
  final int discountedPrice;
  final String? guestEmail;

  const BookingPage({
    super.key,
    required this.room,
    required this.ratePlan,
    required this.totalGuests,
    required this.adults,
    required this.children,
    required this.startDate,
    required this.endDate,
    required this.propertyId,
    required this.propertyCode,
    required this.hotelName,
    this.addons,
    this.discountApplied = false,
    this.discountedPrice = 0,
    this.guestEmail,
  });

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  Map<String, dynamic>? _priceData;
  List<Map<String, dynamic>> _selectedAddons = [];
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final List<Map<String, TextEditingController>> _adultControllers = [];
  List<Map<String, TextEditingController>> _childControllers = [];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();

    if (widget.addons != null) {
      _selectedAddons = List<Map<String, dynamic>>.from(widget.addons!);
    }

    if (widget.guestEmail != null && widget.guestEmail!.isNotEmpty) {
      _emailController.text = widget.guestEmail!;
    }

    for (int i = 0; i < widget.adults; i++) {
      _adultControllers.add({
        'firstName': TextEditingController(),
        'lastName': TextEditingController(),
        'dob': TextEditingController(),
      });
    }

    // Add child controllers
    _childControllers = List.generate(
      widget.children,
      (index) => {
        'firstName': TextEditingController(),
        'lastName': TextEditingController(),
        'dob': TextEditingController(),
      },
    );

    _getPrice();
  }

  void _showSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[600],
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 20, left: 16, right: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
        elevation: 6,
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    for (var controllers in _adultControllers) {
      controllers['firstName']?.dispose();
      controllers['lastName']?.dispose();
      controllers['dob']?.dispose();
    }
    for (var controllers in _childControllers) {
      controllers['firstName']?.dispose();
      controllers['lastName']?.dispose();
      controllers['dob']?.dispose();
    }
    super.dispose();
  }

  Future<void> _getPrice() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final BuildContext currentContext = context; // capture context before async

    try {
      final Map<String, dynamic> payload = {
        "propertyCode":
            (Get.find<HotelController>().getSelectedHotel()?['code']
                as String?) ??
            widget.propertyCode,
        "invTypeCode":
            widget.room['invTypeCode'] ??
            widget.room['roomTypeCode'] ??
            widget.room['room_type'] ??
            '',
        "ratePlanCode": widget.ratePlan['ratePlanCode'] ?? '',
        "startDate": widget.startDate,
        "endDate": widget.endDate,
        "noOfAdults": widget.adults,
        "noOfChildren": widget.children,
        "noOfRooms": 1,
        "promoCode": "",
      };

      // Add guest email if discount applied
      if (widget.discountApplied &&
          widget.guestEmail != null &&
          widget.guestEmail!.isNotEmpty) {
        payload['guestEmail'] = widget.guestEmail;
      }

      if (_selectedAddons.isNotEmpty) {
        payload['parsedAddons'] = _buildParsedAddons(_selectedAddons);
      }

      final includedAddons = _extractIncludedAddonIds(widget.ratePlan);
      if (includedAddons.isNotEmpty) {
        payload['includedAddons'] = includedAddons;
      }

      // Add guestDistribution from fetchRoomsAPI searchCriteria.guests equivalent (roomsArray)
      final searchController = Get.find<search_ctrl.AppSearchController>();
      payload['guestDistribution'] =
          searchController.searchPayload['guests']['roomsArray'];

      // Add child ages at root level
      List<int> childAges = [];
      for (var controllers in _childControllers) {
        final dob = controllers['dob']?.text ?? '';
        if (dob.isNotEmpty) {
          final age = (DateTime.now().difference(DateTime.parse(dob)).inDays ~/ 365);
          childAges.add(age);
        }
      }
      payload['childAges'] = childAges;

      final result = await Get.find<ApiController>().getPrice(payload);

      if (!mounted) return; // check after await

      if (result['success'] == true) {
        setState(() {
          _priceData = result['data'] as Map<String, dynamic>?;
          _isLoading = false;
        });
      } else {
        _showError(
          currentContext,
          result['error'] ?? result['message'] ?? 'Failed to get price',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showError(currentContext, 'Error getting price: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _buildAddonAvailability(
    String startDate,
    String endDate,
    int quantity,
  ) {
    final start = DateTime.parse(startDate);
    final end = DateTime.parse(endDate);
    final current = DateTime.utc(start.year, start.month, start.day);
    final last = DateTime.utc(end.year, end.month, end.day);
    final availability = <Map<String, dynamic>>[];

    for (var date = current;
        !date.isAfter(last);
        date = date.add(const Duration(days: 1))) {
      availability.add({
        'date': '${date.toIso8601String().split('T')[0]}T00:00:00.000Z',
        'quantity': quantity,
      });
    }

    return availability;
  }

  List<Map<String, dynamic>> _buildParsedAddons(
    List<Map<String, dynamic>> addons,
  ) {
    final grouped = <String, Map<String, dynamic>>{};

    for (final addon in addons) {
      final addOnId = (addon['id'] ?? addon['addOnId'] ?? '').toString();
      final selectedDate =
          addon['selectedDate'] ?? addon['date'] ?? (addon['dates'] is List ? (addon['dates'] as List).cast<String?>().firstWhere((d) => d != null, orElse: () => null) : null);
      if (addOnId.isEmpty || selectedDate == null) continue;

      final quantity = addon['quantity'] as int? ?? 1;
      final dateString = selectedDate.toString();

      final entry = grouped.putIfAbsent(addOnId, () {
        return {
          'addOnId': addOnId,
          'availability': <Map<String, dynamic>>[],
        };
      });

      (entry['availability'] as List<Map<String, dynamic>>).add({
        'date': _formatAddonDate(dateString),
        'quantity': quantity,
      });
    }

    return grouped.values.toList();
  }

  String _formatAddonDate(String raw) {
    try {
      final date = DateTime.parse(raw);
      final dateOnly = DateTime.utc(date.year, date.month, date.day);
      return '${dateOnly.toIso8601String().split('T')[0]}T00:00:00.000Z';
    } catch (_) {
      return raw;
    }
  }

  List<String> _extractIncludedAddonIds(Map<String, dynamic> ratePlan) {
    final addonIds = <String>{};

    void addId(dynamic value) {
      if (value == null) return;
      final id = value is String ? value : value is num ? value.toString() : null;
      if (id != null && id.isNotEmpty) {
        addonIds.add(id);
      }
    }

    void collectFromAddonList(dynamic listValue) {
      if (listValue is! List) return;
      for (final item in listValue) {
        if (item is Map<String, dynamic>) {
          addId(item['id'] ?? item['addOnId'] ?? item['addonId']);
          if (item['addon'] is Map<String, dynamic>) {
            addId((item['addon'] as Map<String, dynamic>)['id'] ??
                (item['addon'] as Map<String, dynamic>)['addOnId'] ??
                (item['addon'] as Map<String, dynamic>)['addonId']);
          }
        }
      }
    }

    if (ratePlan['comboLevel'] is Map<String, dynamic>) {
      final comboLevel = ratePlan['comboLevel'] as Map<String, dynamic>;
      collectFromAddonList(comboLevel['addons']);
      collectFromAddonList(comboLevel['addOns']);
    }

    collectFromAddonList(ratePlan['addons']);
    collectFromAddonList(ratePlan['addOns']);

    return addonIds.toList();
  }

  // Helper method for pretty printing
  void _prettyPrintJson(dynamic json) {
    try {
      String prettyString = const JsonEncoder.withIndent('  ').convert(json);
      // print(prettyString);
    } catch (e) {
      print('Error formatting JSON: $e');
      print(json);
    }
  }

  void _showError(BuildContext context, String message) {
    if (!mounted) return;

    setState(() => _isLoading = false);

    showErrorDialog(
      context,
      message,
      onPressed: () {
        Navigator.of(context).pop(); // Pop the dialog
        Get.offNamed('/rooms'); // Navigate directly to rooms page
      },
    );
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
    bool isAdult,
  ) async {
    final DateTime today = DateTime.now();

    DateTime firstDate;
    DateTime maxDate;
    DateTime initialDate;

    if (isAdult) {
      // Adult: min age 16 (maxDate=today-16yrs), max age 100 (firstDate=today-100yrs)
      firstDate = DateTime(today.year - 100, today.month, today.day);
      maxDate = DateTime(today.year - 16, today.month, today.day);
      initialDate = DateTime.now().subtract(Duration(days: 365 * 17));
    } else {
      // Child: age 0 (maxDate=today) to max age 12 (firstDate=today-12yrs)
      firstDate = DateTime(today.year - 15, today.month, today.day);
      maxDate = today;
      initialDate = DateTime.now().subtract(Duration(days: 365 * 1));
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: maxDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(colorScheme: ColorScheme.light(primary: AppColors.primary)),
          child: child!,
        );
      },
    );

    if (picked != null) {
      controller.text = picked.toIso8601String().split('T')[0];
    }
  }

  int _calculateNights() {
    try {
      final start = DateTime.parse(widget.startDate);
      final end = DateTime.parse(widget.endDate);
      return end.difference(start).inDays;
    } catch (e) {
      return 1;
    }
  }

  double _calculateAddonsTotal() {
    if (_selectedAddons.isEmpty) return 0;
    return _selectedAddons.fold<double>(
      0,
      (sum, addon) =>
          sum +
          ((addon['price'] as num) * (addon['quantity'] as num)).toDouble(),
    );
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  double _roomPriceTotalAmount(Map<String, dynamic> data) {
    if (data['roomPrice'] is Map<String, dynamic>) {
      return _toDouble((data['roomPrice'] as Map<String, dynamic>)['totalAmount']);
    }
    if (data['roomPrice'] is List && (data['roomPrice'] as List).isNotEmpty) {
      final first = (data['roomPrice'] as List).first;
      if (first is Map<String, dynamic>) {
        return _toDouble(first['totalAmount']);
      }
    }
    if (data['roomprice'] is Map<String, dynamic>) {
      return _toDouble((data['roomprice'] as Map<String, dynamic>)['totalAmount']);
    }
    if (data['roomprice'] is List && (data['roomprice'] as List).isNotEmpty) {
      final first = (data['roomprice'] as List).first;
      if (first is Map<String, dynamic>) {
        return _toDouble(first['totalAmount']);
      }
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    if (!authCtrl.isLoggedIn.value) {
      Future.microtask(() {
        AuthController.to.ensureLoggedIn(
          message: 'Please log in to continue',
          redirectTo: Get.currentRoute.isNotEmpty ? Get.currentRoute : AppRoutes.login,
          args: Get.arguments,
        );
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final addonsTotal = _calculateAddonsTotal();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Same as your custom back button
        Get.back();
        Get.back();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F3EE),
        body: Column(
          children: [
            _buildRoyalHeader(),
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGuestSection(),
                        const SizedBox(height: 10),
                        _buildContactSection(),
                        if (_selectedAddons.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _buildAddonsSection(addonsTotal),
                        ],
                        if (_priceData != null) ...[
                          const SizedBox(height: 10),
                          _buildPriceSummarySection(addonsTotal),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildRoyalFooter(),
      ),
    );
  }

  // ─── Royal Header ────────────────────────────────────────────────────────────

  Widget _buildRoyalHeader() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => {Get.back(), Get.back()},
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'RESERVATION',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 4,
                        ),
                      ),
                    ),
                  ),
                  if (widget.discountApplied)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_offer_rounded,
                            color: Colors.white,
                            size: 12,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '10% OFF',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
            _buildHotelBanner(),
          ],
        ),
      ),
    );
  }

  Widget _buildHotelBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.hotelName.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _pillBadge(
                          icon: Icons.bed_outlined,
                          label:
                              widget.room['room_type'] ??
                              widget.room['invTypeCode'] ??
                              'Room',
                        ),
                        const SizedBox(width: 8),
                        _pillBadge(
                          icon: Icons.nights_stay_outlined,
                          label: '${_calculateNights()} Nights',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      color: Colors.white70,
                      size: 14,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.startDate.substring(5).replaceAll('-', '/'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      height: 1,
                      width: 28,
                      color: Colors.white30,
                    ),
                    Text(
                      widget.endDate.substring(5).replaceAll('-', '/'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildProgressRow(),
        ],
      ),
    );
  }

  Widget _pillBadge({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressRow() {
    return Row(
      children: [
        _progressStep(label: 'Room', isActive: false, isDone: true),
        _progressConnector(isDone: true),
        _progressStep(label: 'Details', isActive: true, isDone: false),
        _progressConnector(isDone: false),
        _progressStep(label: 'Payment', isActive: false, isDone: false),
      ],
    );
  }

  Widget _progressStep({
    required String label,
    required bool isActive,
    required bool isDone,
  }) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone
                ? AppColors.secondary
                : isActive
                ? Colors.white
                : Colors.white.withOpacity(0.2),
            border: Border.all(
              color: isActive ? Colors.white : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, color: Colors.white, size: 14)
                : isActive
                ? Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: isActive || isDone
                ? Colors.white
                : Colors.white.withOpacity(0.5),
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _progressConnector({required bool isDone}) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDone
                ? [AppColors.secondary, AppColors.secondary.withOpacity(0.5)]
                : [
                    Colors.white.withOpacity(0.2),
                    Colors.white.withOpacity(0.1),
                  ],
          ),
        ),
      ),
    );
  }

  // ─── Sections ─────────────────────────────────────────────────────────────────

  Widget _buildGuestSection() {
    return _buildRoyalCard(
      sectionTitle: 'GUEST INFORMATION',
      sectionIcon: Icons.person_outline_rounded,
      child: Column(
        children: [
          // Adults
          if (widget.adults > 0) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'ADULTS (${widget.adults})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary.withOpacity(0.7),
                ),
              ),
            ),
            ...List.generate(widget.adults, (index) {
              return Column(
                children: [
                  if (index > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            height: 1,
                            width: 24,
                            color: AppColors.primary.withOpacity(0.15),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'GUEST ${index + 1}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary.withOpacity(0.5),
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              height: 1,
                              color: AppColors.primary.withOpacity(0.15),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildElegantField(
                          controller: _adultControllers[index]['firstName']!,
                          label: 'First Name',
                          icon: Icons.badge_outlined,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'First name is required';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildElegantField(
                          controller: _adultControllers[index]['lastName']!,
                          label: 'Last Name',
                          icon: Icons.badge_outlined,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Last name is required';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _selectDate(
                      context,
                      _adultControllers[index]['dob']!,
                      true,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    child: IgnorePointer(
                      child: _buildElegantField(
                        controller: _adultControllers[index]['dob']!,
                        label: 'Date of Birth',
                        icon: Icons.cake_outlined,
                        readOnly: true,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
          // Children
          if (widget.children > 0) ...[
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'CHILDREN (${widget.children})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary.withOpacity(0.7),
                ),
              ),
            ),
            ...List.generate(widget.children, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'CHILD ${index + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (index == 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Optional batch',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        // Add remove button if needed later
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildElegantField(
                            controller: _childControllers[index]['firstName']!,
                            label: 'First Name (optional)',
                            icon: Icons.child_care_outlined,
                            validator: (value) {
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildElegantField(
                            controller: _childControllers[index]['lastName']!,
                            label: 'Last Name (optional)',
                            icon: Icons.child_care_outlined,
                            validator: (value) {
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => _selectDate(
                        context,
                        _childControllers[index]['dob']!,
                        false,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      child: IgnorePointer(
                        child: _buildElegantField(
                          controller: _childControllers[index]['dob']!,
                          label: 'Date of Birth',
                          icon: Icons.cake_outlined,
                          readOnly: true,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildContactSection() {
    return _buildRoyalCard(
      sectionTitle: 'CONTACT DETAILS',
      sectionIcon: Icons.alternate_email_rounded,
      child: Column(
        children: [
          _buildElegantField(
            controller: _emailController,
            label: 'Email Address',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter an email address';
              }
              if (!RegExp(
                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
              ).hasMatch(value)) {
                return 'Please enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          _buildElegantField(
            controller: _phoneController,
            label: 'Phone Number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a phone number';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAddonsSection(double addonsTotal) {
    return _buildRoyalCard(
      sectionTitle: 'SELECTED PRIVILEGES',
      sectionIcon: Icons.workspace_premium_outlined,
      child: Column(
        children: _selectedAddons.map((addon) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.03),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withOpacity(0.12)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.workspace_premium_outlined,
                    color: AppColors.secondary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        addon['name'] ?? 'Add-on',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      if (addon['variant'] != null &&
                          addon['variant'].toString().isNotEmpty)
                        Text(
                          addon['variant'],
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary.withOpacity(0.5),
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '×${addon['quantity']}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${addon['currencyCode'] ?? 'USD'} ${addon['price']}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPriceSummarySection(double addonsTotal) {
    final roomPriceTotal = _roomPriceTotalAmount(_priceData!);
    return _buildRoyalCard(
      sectionTitle: 'PRICE SUMMARY',
      sectionIcon: Icons.receipt_long_outlined,
      child: Column(
        children: [
          PriceBreakdownWidget(priceData: _priceData!),

          if (roomPriceTotal > 0)
            _buildSummaryRow(
              icon: Icons.room_service_outlined,
              label: 'Room Total',
              value:
                  '${_priceData?['currencyCode'] ?? 'USD'} ${roomPriceTotal.toStringAsFixed(2)}',
            ),

          if (addonsTotal > 0)
            _buildSummaryRow(
              icon: Icons.workspace_premium_outlined,
              label: 'Total Add-ons',
              value:
                  '${_priceData?['currencyCode'] ?? 'USD'} ${addonsTotal.toInt()}',
            ),

          if (widget.discountApplied) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.secondary.withOpacity(0.08),
                    AppColors.secondary.withOpacity(0.03),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.secondary.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.verified_outlined,
                      color: AppColors.secondary,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Exclusive Discount Applied',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.secondary,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Text(
                          'You are saving 10% on this reservation',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.secondary.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.primary.withOpacity(0.08)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: AppColors.primary.withOpacity(0.6)),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary.withOpacity(0.7),
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Royal Card Wrapper ───────────────────────────────────────────────────────

  Widget _buildRoyalCard({
    required String sectionTitle,
    required IconData sectionIcon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.04),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: AppColors.primary.withOpacity(0.08)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(sectionIcon, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 12),
                Text(
                  sectionTitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(18), child: child),
        ],
      ),
    );
  }

  // ─── Elegant Text Field ───────────────────────────────────────────────────────

  Widget _buildElegantField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool readOnly = false,
    TextInputType? keyboardType,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      maxLength: maxLength,
      style: TextStyle(
        color: readOnly ? AppColors.primary.withOpacity(0.5) : AppColors.primary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      cursorColor: AppColors.secondary,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: AppColors.primary.withOpacity(0.5),
          fontSize: 13,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
        ),
        floatingLabelStyle: TextStyle(
          color: AppColors.primary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Icon(
            icon,
            size: 18,
            color: readOnly
                ? AppColors.primary.withOpacity(0.3)
                : AppColors.secondary,
          ),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 44,
        ),
        filled: true,
        fillColor: readOnly ? AppColors.primary.withOpacity(0.03) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.primary.withOpacity(0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.primary.withOpacity(0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.secondary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.8),
        ),
        errorStyle: const TextStyle(fontSize: 11),
        counterText: '',
      ),
      validator: validator,
    );
  }

  // ─── Royal Footer ─────────────────────────────────────────────────────────────

  Widget _buildRoyalFooter() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.primary.withOpacity(0.1)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => Get.toNamed('/rooms'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    side: BorderSide(color: AppColors.primary.withOpacity(0.25)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'CANCEL',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary.withOpacity(0.5),
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _proceedToPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withOpacity(0.4),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'PROCEED TO PAYMENT',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Business Logic (unchanged) ───────────────────────────────────────────────

  void _proceedToPayment() {
    if (!_formKey.currentState!.validate()) {
      _showSnackbar('Please fill in all required fields');
      return;
    }

    // Debug: Check propertyCode
    print('=== PROCEED TO PAYMENT DEBUG ===');
    print('widget.propertyCode: ${widget.propertyCode}');
    print('widget.propertyId: ${widget.propertyId}');
    print('widget.room["propertyCode"]: ${widget.room['propertyCode']}');
    print('================================');

    // Ensure we have a valid propertyCode
    String finalPropertyCode = widget.propertyCode;
    if (finalPropertyCode.isEmpty) {
      // Try to get from room data
      if (widget.room['propertyCode'] != null &&
          widget.room['propertyCode'].toString().isNotEmpty) {
        finalPropertyCode = widget.room['propertyCode'].toString();
        print('Using propertyCode from room: $finalPropertyCode');
      } else {
        // Try to get from hotel controller
        final hotelController = Get.find<HotelController>();
        final hotel = hotelController.getSelectedHotel();
        if (hotel != null &&
            hotel['code'] != null &&
            hotel['code'].toString().isNotEmpty) {
          finalPropertyCode = hotel['code'].toString();
          print('Using propertyCode from hotel controller: $finalPropertyCode');
        } else {
          print('WARNING: No valid propertyCode found!');
        }
      }
    }

    List<Map<String, dynamic>> guestDetails = [];
    // Add adults
    for (var controllers in _adultControllers) {
      guestDetails.add({
        'type': 'adult',
        'firstName': controllers['firstName']?.text ?? '',
        'lastName': controllers['lastName']?.text ?? '',
        'dateOfBirth': controllers['dob']?.text ?? '',
      });
    }
    // Add children
    for (var controllers in _childControllers) {
      final dob = controllers['dob']?.text ?? '';
      guestDetails.add({
        'type': 'child',
        'firstName': controllers['firstName']?.text ?? '',
        'lastName': controllers['lastName']?.text ?? '',
        'dateOfBirth': dob,
        'age': dob.isNotEmpty
            ? (DateTime.now().difference(DateTime.parse(dob)).inDays ~/ 365)
            : 0,
      });
    }

    final searchController = Get.find<search_ctrl.AppSearchController>();
    final roomsArray = searchController.searchPayload['guests']['roomsArray'];
    final roomName = widget.room['roomName'] ??
        widget.room['room_name'] ??
        widget.room['name'] ??
        widget.ratePlan['ratePlanName'] ??
        widget.ratePlan['name'] ??
        '';
    final promoText = searchController.searchPayload['promocode'] as String? ?? '';
    final currencyCode = widget.ratePlan['currencyCode'] ??
        _priceData?['currencyCode'] ??
        'USD';

    final bookingDetails = {
      'propertyCode': finalPropertyCode,
      'reservationStartDate': widget.startDate,
      'reservationEndDate': widget.endDate,
      'hotelName': widget.hotelName,
      'roomName': roomName,
      'roomTypeCode':
          widget.room['invTypeCode'] ??
          widget.room['roomTypeCode'] ??
          widget.room['room_type'] ??
          '',
      'bookingUserEmail': _emailController.text.trim(),
      'bookingUserPhone': _phoneController.text.trim(),
      'numberOfRooms': roomsArray is List ? roomsArray.length : 1,
      'finalPrice': _priceData,
      'promoCode': promoText,
      'currencyCode': currencyCode,
      'guests': {
        'rooms': roomsArray is List ? roomsArray.length : 1,
        'adults': widget.adults,
        'children': widget.children,
        'roomsArray': roomsArray,
      },
      'guestDetails': guestDetails,
      'ratePlanCode': widget.ratePlan['ratePlanCode'] ?? '',
      'paymentMethod': 'pay_at_hotel',
      'bookingSource': 'direct',
      'selectedPromotions': [],
      'selectedAddons': _selectedAddons.map((addon) {
        final price = (addon['price'] as num?) ?? 0;
        final quantity = (addon['quantity'] as num?) ?? 1;
        final dates = addon['dates'] as List? ?? [];
        return {
          'addonId': addon['id'] ?? '',
          'addonName': addon['name'] ?? '',
          'addonCode': addon['addonCode'] ?? '',
          'availabilityId': addon['availabilityId'] ?? '',
          'date': addon['selectedDate'] ?? widget.startDate,
          'price': price,
          'quantity': quantity,
          'totalPrice': price * quantity,
          'type': addon['postingRhythm'] ?? 'per_stay',
        };
      }).toList(),
      'platforms': 'web',
      'isLoyalityGuest': widget.discountApplied,
    };

    Get.to(
      () => PaymentPage(
        priceData: _priceData!,
        paymentData: {},
        bookingDetails: bookingDetails,
        propertyId: widget.propertyId,
      ),
    );
  }

  String _formatDateForApi(String date) {
    try {
      DateTime dateTime = DateTime.parse(date);
      List<String> months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      List<String> days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
      String dayName = days[dateTime.weekday % 7];
      String monthName = months[dateTime.month - 1];
      String day = dateTime.day.toString().padLeft(2, '0');
      String year = dateTime.year.toString();
      return '$dayName $monthName $day $year';
    } catch (e) {
      return date;
    }
  }

  String _getDayOfWeek(String date) {
    try {
      DateTime dateTime = DateTime.parse(date);
      List<String> days = [
        'Sunday',
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ];
      return days[dateTime.weekday % 7];
    } catch (e) {
      return 'Saturday';
    }
  }
}