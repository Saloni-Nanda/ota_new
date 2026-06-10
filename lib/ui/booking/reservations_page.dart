import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/ui/booking/booking_details_page.dart';
import 'package:royalcontinent/ui/booking/pre_checkin_page.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class ReservationsPage extends StatefulWidget {
  const ReservationsPage({super.key});

  @override
  State<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends State<ReservationsPage>
    with SingleTickerProviderStateMixin {
  final ApiController _apiController = Get.find<ApiController>();

  late TabController _tabController;

  bool _isLoading = false;
  String? _error;
  List<dynamic> _reservations = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await _apiController.fetchReservations();
    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _reservations = (result['data'] as List?) ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _error =
            result['error']?.toString() ?? 'Failed to fetch reservations';
        _isLoading = false;
      });
    }
  }

  // ── Classify reservations ──────────────────────────────────────────────────
  // Upcoming   : confirmed / modified
  // Checked In : checked_in / checked in
  // Completed  : checked_out / checked out
  // Cancelled  : cancelled

  List<dynamic> get _upcomingReservations {
    return _reservations.where((r) {
      final map = r as Map<String, dynamic>;
      final status = map['bookingStatus']?.toString().toLowerCase() ?? '';
      return status == 'confirmed' || status == 'modified';
    }).toList();
  }

  List<dynamic> get _checkedInReservations {
    return _reservations.where((r) {
      final map = r as Map<String, dynamic>;
      final status = map['bookingStatus']?.toString().toLowerCase() ?? '';
      return status == 'checked_in' || status == 'checked in';
    }).toList();
  }

  List<dynamic> get _completedReservations {
    return _reservations.where((r) {
      final map = r as Map<String, dynamic>;
      final status = map['bookingStatus']?.toString().toLowerCase() ?? '';
      return status == 'checked_out' || status == 'checked out';
    }).toList();
  }

  List<dynamic> get _cancelledReservations {
    return _reservations.where((r) {
      final map = r as Map<String, dynamic>;
      final status = map['bookingStatus']?.toString().toLowerCase() ?? '';
      return status == 'cancelled';
    }).toList();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _formatDate(String? d) {
    if (d == null || d.isEmpty) return '—';
    try {
      return DateFormat('MMM dd, yyyy').format(DateTime.parse(d).toLocal());
    } catch (_) {
      return d.length >= 10 ? d.substring(0, 10) : d;
    }
  }

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFF2E7D32);
      case 'checked_in':
      case 'checked in':
        return const Color(0xFF1565C0);
      case 'checked_out':
      case 'checked out':
        return const Color(0xFF757575);
      case 'cancelled':
        return const Color(0xFFC62828);
      default:
        return const Color(0xFFE65100);
    }
  }

  Color _statusBg(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFFE8F5E9);
      case 'checked_in':
      case 'checked in':
        return const Color(0xFFE3F2FD);
      case 'checked_out':
      case 'checked out':
        return const Color(0xFFF5F5F5);
      case 'cancelled':
        return const Color(0xFFEF9A9A);
      default:
        return const Color(0xFFFFF3E0);
    }
  }

  IconData _statusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return Icons.check_circle_rounded;
      case 'checked_in':
      case 'checked in':
        return Icons.login_rounded;
      case 'checked_out':
      case 'checked out':
        return Icons.logout_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  // ── Tab Bar Helpers ────────────────────────────────────────────────────────

  Widget _buildScrollableTab({
    required IconData icon,
    required String label,
    int? count,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      child: Tab(
        height: 40,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (count != null && count > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    if (!authCtrl.isLoggedIn.value) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 52, color: AppColors.primary.withOpacity(0.9)),
                const SizedBox(height: 16),
                const Text(
                  'Please log in to view your reservations',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      authCtrl.ensureLoggedIn(
                        message: 'Please log in to view your reservations',
                        redirectTo: Get.currentRoute,
                        args: Get.arguments,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final body = _isLoading
        ? Center(child: CircularProgressIndicator(color: AppColors.primary))
        : _error != null
            ? _buildError()
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildList(_upcomingReservations),
                  _buildList(_checkedInReservations),
                  _buildList(_completedReservations),
                  _buildList(_cancelledReservations),
                ],
              );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.primary,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
        ),
        title: const Text(
          'My Reservations',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                height: 48,
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  indicatorSize: TabBarIndicatorSize.label,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: Colors.white70,
                  labelStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  dividerColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    _buildScrollableTab(
                      icon: Icons.upcoming_rounded,
                      label: 'Upcoming',
                      count: !_isLoading && _error == null
                          ? _upcomingReservations.length
                          : null,
                    ),
                    _buildScrollableTab(
                      icon: Icons.login_rounded,
                      label: 'Checked In',
                      count: !_isLoading && _error == null
                          ? _checkedInReservations.length
                          : null,
                    ),
                    _buildScrollableTab(
                      icon: Icons.history_rounded,
                      label: 'Completed',
                      count: !_isLoading && _error == null
                          ? _completedReservations.length
                          : null,
                    ),
                    _buildScrollableTab(
                      icon: Icons.cancel_rounded,
                      label: 'Cancelled',
                      count: !_isLoading && _error == null
                          ? _cancelledReservations.length
                          : null,
                    ),
                  ],
                ),
              ),
              Container(
                height: 1,
                color: Colors.white.withOpacity(0.2),
              ),
            ],
          ),
        ),
      ),
      body: body,
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 60, color: Color(0xFFC62828)),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<dynamic> items) {
    final bookings = items.cast<Map<String, dynamic>>().toList();

    if (bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async => _load(),
        color: AppColors.primary,
        child: ListView(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: const _EmptyReservationsView(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      color: AppColors.primary,
      backgroundColor: Colors.white,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        itemCount: bookings.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          return _ReservationCard(
            booking: bookings[index],
            onRefresh: _load,
          );
        },
      ),
    );
  }
}

// ── Reservation Card ───────────────────────────────────────────────────────────

class _ReservationCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback onRefresh;

  const _ReservationCard({
    required this.booking,
    required this.onRefresh,
  });

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    try {
      return DateFormat('MMM dd, yyyy').format(DateTime.parse(raw).toLocal());
    } catch (_) {
      return raw.length >= 10 ? raw.substring(0, 10) : raw;
    }
  }

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFF2E7D32);
      case 'checked_in':
      case 'checked in':
        return const Color(0xFF1565C0);
      case 'checked_out':
      case 'checked out':
        return const Color(0xFF757575);
      case 'cancelled':
        return const Color(0xFFC62828);
      default:
        return const Color(0xFFE65100);
    }
  }

  Color _statusBg(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFFE8F5E9);
      case 'checked_in':
      case 'checked in':
        return const Color(0xFFE3F2FD);
      case 'checked_out':
      case 'checked out':
        return const Color(0xFFF5F5F5);
      case 'cancelled':
        return const Color(0xFFEF9A9A);
      default:
        return const Color(0xFFFFF3E0);
    }
  }

  IconData _statusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return Icons.check_circle_rounded;
      case 'checked_in':
      case 'checked in':
        return Icons.login_rounded;
      case 'checked_out':
      case 'checked out':
        return Icons.logout_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  DateTime? _parseDate(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return DateTime.parse(raw).toLocal();
    } catch (_) {
      return null;
    }
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isCheckInAvailable() {
    final status = booking['bookingStatus']?.toString().toLowerCase() ?? '';
    final rawStart = booking['reservationStartDate']?.toString() ??
        booking['checkInDate']?.toString();
    final startDate = _parseDate(rawStart);
    return status == 'confirmed' && startDate != null && _isToday(startDate);
  }

  bool _isCheckOutAvailable() {
    final status = booking['bookingStatus']?.toString().toLowerCase() ?? '';
    final rawEnd = booking['reservationEndDate']?.toString() ??
        booking['checkOutDate']?.toString();
    final endDate = _parseDate(rawEnd);
    return (status == 'checked_in' || status == 'checked in') &&
        endDate != null &&
        _isToday(endDate);
  }

  Future<void> _handleCheckIn(BuildContext context) async {
    // Navigate to the full pre-check-in form page.
    // It returns `true` when check-in was completed successfully.
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PreCheckinPage(booking: booking),
      ),
    );

    if (success == true) {
      onRefresh();
    }
  }

  Future<void> _handleCheckOut(BuildContext context) async {
    final bookingCode = booking['bookingCode']?.toString() ?? '';
    if (bookingCode.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Check-out'),
        content: const Text(
            'Do you want to complete check-out for this reservation?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Check-out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final api = Get.find<ApiController>();
    final messenger = ScaffoldMessenger.of(context);

    messenger.showSnackBar(SnackBar(
      content: const Text('Processing check-out...'),
      backgroundColor: AppColors.primary,
    ));

    final result = await api.checkOutReservation(bookingCode);

    if (!context.mounted) return;
    if (result['success'] == true) {
      messenger.showSnackBar(SnackBar(
        content: Text(result['message']?.toString() ??
            'Check-out completed successfully'),
        backgroundColor: AppColors.primary,
      ));
      onRefresh();
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(
            result['message']?.toString() ?? 'Failed to complete check-out'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingCode = booking['bookingCode']?.toString() ?? '';
    final propertyCode = booking['propertyCode']?.toString() ?? '';
    final hotelName = booking['hotelName']?.toString() ??
        booking['propertyName']?.toString() ??
        'Hotel';
    final roomName = booking['roomName']?.toString() ??
        booking['roomTypeCode']?.toString() ??
        'Room';
    final ratePlanName = booking['ratePlanName']?.toString() ?? '';
    final status = booking['bookingStatus']?.toString() ?? 'unknown';

    final pricing =
        booking['PricingBrakeDown'] as Map<String, dynamic>? ?? {};
    final totalAmount = pricing['totalAmount'] ?? booking['amount'] ?? 0;
    final currency = booking['currencyCode']?.toString() ?? 'AED';

    final start = booking['reservationStartDate']?.toString() ??
        booking['checkInDate']?.toString();
    final end = booking['reservationEndDate']?.toString() ??
        booking['checkOutDate']?.toString();

    final reservationGuests = booking['reservationGuests'] as List? ?? [];
    final guestCount = reservationGuests.isNotEmpty
        ? reservationGuests.length
        : (booking['guests'] as List?)?.length ?? 1;

    final dailyList = pricing['DailyPriceBrakeDown'] as List? ?? [];
    final nights = dailyList.isNotEmpty ? dailyList.length : 1;

    final bookedAt = booking['bookedAt']?.toString() ?? '';
    final canViewDetails =
        bookingCode.isNotEmpty && propertyCode.isNotEmpty;

    final checkInAvailable = _isCheckInAvailable();
    final checkOutAvailable = _isCheckOutAvailable();
    final showActions = checkInAvailable || checkOutAvailable;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Gradient Header ────────────────────────────────────────────
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: status.toLowerCase() == 'cancelled'
                    ? [
                        const Color(0xFFC62828),
                        const Color(0xFFC62828).withOpacity(0.82),
                      ]
                    : [
                        AppColors.primary,
                        AppColors.primary.withOpacity(0.82),
                      ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _statusBg(status),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_statusIcon(status),
                                size: 13, color: _statusColor(status)),
                            const SizedBox(width: 5),
                            Text(
                              status.replaceAll('_', ' ').toUpperCase(),
                              style: TextStyle(
                                color: _statusColor(status),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        bookingCode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$currency ${totalAmount is double ? totalAmount.toStringAsFixed(2) : totalAmount.toString()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total Amount',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.65),
                          fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Body ──────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hotelName,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87),
                ),
                const SizedBox(height: 4),
                if (roomName.isNotEmpty)
                  Text(
                    ratePlanName.isNotEmpty
                        ? '$roomName  •  $ratePlanName'
                        : roomName,
                    style: TextStyle(
                        fontSize: 13, color: Colors.grey.shade600),
                  ),

                const SizedBox(height: 12),

                // Check-in / Check-out date chips
                Row(
                  children: [
                    _dateChip(Icons.login_rounded, 'Check-in',
                        _formatDate(start)),
                    const SizedBox(width: 8),
                    _dateChip(Icons.logout_rounded, 'Check-out',
                        _formatDate(end)),
                  ],
                ),

                const SizedBox(height: 10),

                // Nights & guests
                Row(
                  children: [
                    _smallChip(Icons.nights_stay_rounded,
                        '$nights Night${nights > 1 ? 's' : ''}'),
                    const SizedBox(width: 8),
                    _smallChip(Icons.people_rounded,
                        '$guestCount Guest${guestCount > 1 ? 's' : ''}'),
                  ],
                ),

                if (bookedAt.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Booked on ${_formatDate(bookedAt)}',
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],

                const SizedBox(height: 14),

                // View Details button
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: canViewDetails
                        ? () {
                            Get.to(
                              () => BookingDetailsPage(
                                bookingCode: bookingCode,
                                propertyCode: propertyCode,
                                reservationData: booking,
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.visibility_rounded, size: 18),
                    label: const Text(
                      'View Details',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          status.toLowerCase() == 'cancelled'
                              ? const Color(0xFFC62828)
                              : AppColors.primary,
                      side: BorderSide(
                          color: status.toLowerCase() == 'cancelled'
                              ? const Color(0xFFC62828)
                              : AppColors.primary,
                          width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),

                // Check-in / Check-out action buttons
                if (showActions) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: checkInAvailable
                              ? () => _handleCheckIn(context)
                              : null,
                          icon:
                              const Icon(Icons.login_rounded, size: 18),
                          label: const Text('Check-in'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                Colors.grey.shade300,
                            disabledForegroundColor: Colors.white70,
                            padding: const EdgeInsets.symmetric(
                                vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: checkOutAvailable
                              ? () => _handleCheckOut(context)
                              : null,
                          icon:
                              const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('Check-out'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                Colors.grey.shade300,
                            disabledForegroundColor: Colors.white70,
                            padding: const EdgeInsets.symmetric(
                                vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateChip(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 9,
                          color: AppColors.primary.withOpacity(0.7),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5)),
                  Text(value,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallChip(IconData icon, String label) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade700)),
        ],
      ),
    );
  }
}

// ── Empty State ────────────────────────────────────────────────────────────────

class _EmptyReservationsView extends StatelessWidget {
  const _EmptyReservationsView();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.06),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.calendar_today_rounded,
            size: 48,
            color: AppColors.primary.withOpacity(0.3),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'No reservations found',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Your bookings will appear here',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Pull down to refresh',
          style: TextStyle(
            color: AppColors.textMuted.withOpacity(0.5),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}