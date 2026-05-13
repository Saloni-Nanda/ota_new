import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/ui/booking/booking_details_page.dart';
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
    _tabController = TabController(length: 3, vsync: this);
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
  // Upcoming  : confirmed / checked_in and checkout is today or future
  // Completed : checked_out, or checkout is in the past
  // Cancelled : status is cancelled

  List<dynamic> get _upcomingReservations {
    final now = DateTime.now();
    return _reservations.where((r) {
      final map = r as Map<String, dynamic>;
      final status = map['bookingStatus']?.toString().toLowerCase() ?? '';
      if (status == 'cancelled') return false;
      if (status == 'checked_out') return false;

      final checkOutRaw =
          map['checkOutDate'] ?? map['reservationEndDate'];
      if (checkOutRaw != null) {
        try {
          final checkOut = DateTime.parse(checkOutRaw.toString());
          if (checkOut.isBefore(now)) return false;
        } catch (_) {}
      }
      return true;
    }).toList();
  }

  List<dynamic> get _completedReservations {
    final now = DateTime.now();
    return _reservations.where((r) {
      final map = r as Map<String, dynamic>;
      final status = map['bookingStatus']?.toString().toLowerCase() ?? '';
      if (status == 'cancelled') return false;
      if (status == 'checked_out') return true;

      final checkOutRaw =
          map['checkOutDate'] ?? map['reservationEndDate'];
      if (checkOutRaw != null) {
        try {
          final checkOut = DateTime.parse(checkOutRaw.toString());
          if (checkOut.isBefore(now)) return true;
        } catch (_) {}
      }
      return false;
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
                      count: !_isLoading && _error == null ? _upcomingReservations.length : null,
                    ),
                    _buildScrollableTab(
                      icon: Icons.history_rounded,
                      label: 'Completed',
                      count: !_isLoading && _error == null ? _completedReservations.length : null,
                    ),
                    _buildScrollableTab(
                      icon: Icons.cancel_rounded,
                      label: 'Cancelled',
                      count: !_isLoading && _error == null ? _cancelledReservations.length : null,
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
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? _buildError()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList(_upcomingReservations, isUpcoming: true),
                    _buildList(_completedReservations, isUpcoming: false),
                    _buildList(_cancelledReservations, isUpcoming: false, isCancelled: true),
                  ],
                ),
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

  Widget _buildList(List<dynamic> list, {required bool isUpcoming, bool isCancelled = false}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: isCancelled 
                    ? const Color(0xFFC62828).withOpacity(0.08)
                    : AppColors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCancelled
                    ? Icons.cancel_rounded
                    : isUpcoming
                        ? Icons.upcoming_rounded
                        : Icons.history_rounded,
                size: 40,
                color: isCancelled ? const Color(0xFFC62828) : AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isCancelled
                  ? 'No cancelled reservations'
                  : isUpcoming
                      ? 'No upcoming reservations'
                      : 'No completed reservations',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              isCancelled
                  ? 'Cancelled bookings will appear here.'
                  : isUpcoming
                      ? 'Your future bookings will appear here.'
                      : 'Your past bookings will appear here.',
              style:
                  TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      backgroundColor: Colors.white,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final r = list[index] as Map<String, dynamic>? ?? {};
          return _buildReservationCard(r, isUpcoming: isUpcoming);
        },
      ),
    );
  }

  Widget _buildReservationCard(Map<String, dynamic> r,
      {required bool isUpcoming}) {
    final bookingCode = r['bookingCode']?.toString() ?? '';
    final propertyCode = r['propertyCode']?.toString() ?? '';
    final hotelName = r['hotelName']?.toString() ?? 'Hotel';
    final roomName = r['roomName']?.toString() ??
        r['roomTypeCode']?.toString() ??
        '';
    final ratePlanName = r['ratePlanName']?.toString() ?? '';
    final status = r['bookingStatus']?.toString() ?? '';
    final currency = r['currencyCode']?.toString() ?? 'AED';
    final bookedAt = r['bookedAt']?.toString() ?? '';

    final pricing =
        r['PricingBrakeDown'] as Map<String, dynamic>? ?? {};
    final totalAmount = pricing['totalAmount'] ?? r['amount'] ?? 0;

    final checkIn = r['checkInDate'] ?? r['reservationStartDate'];
    final checkOut = r['checkOutDate'] ?? r['reservationEndDate'];

    final reservationGuests = r['reservationGuests'] as List? ?? [];
    final guestCount = reservationGuests.isNotEmpty
        ? reservationGuests.length
        : (r['guests'] as List?)?.length ?? 1;

    final dailyList =
        pricing['DailyPriceBrakeDown'] as List? ?? [];
    final nights = dailyList.isNotEmpty ? dailyList.length : 1;

    final statusColor = _statusColor(status);
    final canViewDetails =
        bookingCode.isNotEmpty && propertyCode.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: status == 'CANCELLED' || status == 'cancelled'
                    ? LinearGradient(
                        colors: [
                          const Color(0xFFC62828),
                          const Color(0xFFC62828).withOpacity(0.82),
                        ],
                      )
                    : LinearGradient(
                        colors: [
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: statusColor.withOpacity(0.5)),
                          ),
                          child: Text(
                            status.isNotEmpty
                                ? status
                                    .toUpperCase()
                                    .replaceAll('_', ' ')
                                : 'CONFIRMED',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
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

            // ── Body ──────────────────────────────────────────────
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
                          fontSize: 13,
                          color: Colors.grey.shade600),
                    ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      _dateChip(Icons.login_rounded, 'Check-in',
                          _formatDate(checkIn)),
                      const SizedBox(width: 8),
                      _dateChip(Icons.logout_rounded, 'Check-out',
                          _formatDate(checkOut)),
                    ],
                  ),

                  const SizedBox(height: 10),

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
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500),
                    ),
                  ],

                  const SizedBox(height: 14),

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
                                  reservationData: r,
                                ),
                              );
                            }
                          : null,
                      icon: const Icon(Icons.visibility_rounded,
                          size: 18),
                      label: const Text(
                        'View Details',
                        style: TextStyle(
                            fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: status == 'CANCELLED' || status == 'cancelled'
                            ? const Color(0xFFC62828)
                            : AppColors.primary,
                        side: BorderSide(
                            color: status == 'CANCELLED' || status == 'cancelled'
                                ? const Color(0xFFC62828)
                                : AppColors.primary, 
                            width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(12)),
                      ),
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