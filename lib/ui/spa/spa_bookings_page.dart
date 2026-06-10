import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class SpaBookingsPage extends StatefulWidget {
  /// When [embedded] is true the widget renders without its own Scaffold/AppBar
  /// (used inside the tab in SpaListPage). When false it is a standalone page.
  final bool embedded;

  /// Called after a slot is successfully cancelled while embedded in SpaListPage,
  /// so the parent can re-fetch the spa list and update slot counts.
  final VoidCallback? onCancelSuccess;

  const SpaBookingsPage({
    super.key,
    this.embedded = false,
    this.onCancelSuccess,
  });

  @override
  // ── KEY CHANGE: made State class public (SpaBookingsPageState) so that
  // SpaListPage can access refresh() via GlobalKey<SpaBookingsPageState> ──
  State<SpaBookingsPage> createState() => SpaBookingsPageState();
}

// ── KEY CHANGE: class renamed from _SpaBookingsPageState → SpaBookingsPageState (public) ──
class SpaBookingsPageState extends State<SpaBookingsPage>
    with SingleTickerProviderStateMixin {
  late Future<List<dynamic>> _bookingFuture;
  List<dynamic>? _bookings; // local copy for instant UI mutation
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    _bookingFuture = _loadBookings();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<List<dynamic>> _loadBookings() async {
    final api = Get.find<ApiController>();
    final result = await api.fetchCustomerSpaBookings();
    if (result['success'] == true && result['data'] is List) {
      final data = List<dynamic>.from(result['data'] as List);
      if (mounted) setState(() => _bookings = data);
      return data;
    }
    throw Exception(result['error'] ?? 'Failed to load spa bookings');
  }

  void refresh() {
    setState(() {
      _bookings = null; // clear so FutureBuilder shows loading
      _bookingFuture = _loadBookings();
    });
    _animController.forward(from: 0);
  }

  Future<void> _cancelSpaSlotBooking(
    String spaBookingId,
    String slotBookingId,
  ) async {
    final api = Get.find<ApiController>();
    final result = await api.cancelSpaBooking(
      spaBookingId: spaBookingId,
      slotBookingId: slotBookingId,
    );

    if (result['success'] == true) {
      HapticFeedback.mediumImpact();
      // Remove the cancelled slot from the local list instantly — no API
      // re-fetch, no navigation.
      setState(() {
        _bookings = _bookings?.map((booking) {
          final b = Map<String, dynamic>.from(booking as Map);
          final slots = (b['SlotBookings'] as List?)
              ?.cast<Map<String, dynamic>>()
              .where((s) => s['id']?.toString() != slotBookingId)
              .toList();
          b['SlotBookings'] = slots ?? [];
          return b;
        }).where((b) {
          final slots = b['SlotBookings'] as List?;
          return slots != null && slots.isNotEmpty;
        }).toList();
      });
      _showCancelSuccess();
      // Notify parent (SpaListPage) to re-fetch spa list so slot counts update
      widget.onCancelSuccess?.call();
      return;
    }

    Get.rawSnackbar(
      message: result['error']?.toString() ?? 'Cancellation failed',
      backgroundColor: Colors.red,
    );
  }

  void _showCancelSuccess() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        backgroundColor: Colors.green.shade600,
        duration: const Duration(seconds: 3),
        content: Row(
          children: const [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text(
              'Slot cancelled successfully',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Date helpers ──────────────────────────────────────────────────────────

  String _formatDateLabel(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      const months = [
        'Jan','Feb','Mar','Apr','May','Jun',
        'Jul','Aug','Sep','Oct','Nov','Dec',
      ];
      const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      return '${days[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return raw.split('T').first;
    }
  }

  String _formatBookedOn(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      const months = [
        'Jan','Feb','Mar','Apr','May','Jun',
        'Jul','Aug','Sep','Oct','Nov','Dec',
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return raw.split('T').first;
    }
  }

  DateTime? _parseSlotDateTime(String dateRaw, String timeRaw) {
    if (dateRaw.trim().isEmpty || timeRaw.trim().isEmpty) return null;
    try {
      return DateTime.parse(timeRaw).toLocal();
    } catch (_) {}

    DateTime? date = DateTime.tryParse(dateRaw)?.toLocal();
    if (date == null) {
      final parts = dateRaw.split('T').first.split(RegExp(r'[-/]'));
      if (parts.length >= 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) date = DateTime(y, m, d);
      }
    }
    if (date == null) return null;

    final normalized = timeRaw.toLowerCase();
    final value = timeRaw.replaceAll(RegExp(r'[^0-9:apmAPM]'), '');
    final parts = value.split(':');
    if (parts.length < 2) return date;

    var hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return date;

    if (normalized.endsWith('pm') && hour < 12) hour += 12;
    if (normalized.endsWith('am') && hour == 12) hour = 0;

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  bool _isUpcomingSlotBooking(Map<String, dynamic> slotBooking) {
    final spaSlots = slotBooking['spaSlots'] as Map<String, dynamic>?;
    final dateRaw = spaSlots?['spaDate']?['date']?.toString() ?? '';
    final startRaw = spaSlots?['startTime']?.toString() ?? '';
    final slotDateTime = _parseSlotDateTime(dateRaw, startRaw);
    if (slotDateTime == null) return true;
    return slotDateTime.isAfter(DateTime.now());
  }

  List<Map<String, dynamic>> _upcomingSlotBookings(
    List<Map<String, dynamic>> slotBookings,
  ) =>
      slotBookings.where(_isUpcomingSlotBooking).toList();

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();

    final body = Obx(() {
      if (!authCtrl.isLoggedIn.value) return _buildLoginPrompt(context);
      return _buildBookingList(context);
    });

    // Standalone mode: wrap in its own Scaffold with AppBar
    if (!widget.embedded) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.textDark),
          title: Text(
            'My Spa Bookings',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
        ),
        body: body,
      );
    }

    // Embedded mode: just the body, no Scaffold
    return body;
  }

  Widget _buildLoginPrompt(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 44,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Login Required',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Please login to view and manage\nyour spa bookings.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () async {
                AuthController.to.setRedirect(
                  route: AppRoutes.spaBookings,
                  args: Get.arguments,
                );
                Get.toNamed(AppRoutes.login);
              },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text(
                'Login to Continue',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingList(BuildContext context) {
    // If we already have local data (post-load or post-cancel mutation),
    // render it directly without waiting on the future.
    if (_bookings != null) {
      return _buildList(context, _bookings!);
    }

    return FutureBuilder<List<dynamic>>(
      future: _bookingFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _LoadingView();
        }
        if (snapshot.hasError) {
          return _ErrorView(
            message: snapshot.error.toString(),
            onRetry: refresh,
          );
        }
        return _buildList(context, snapshot.data ?? []);
      },
    );
  }

  Widget _buildList(BuildContext context, List<dynamic> items) {
        final upcomingBookings = items
            .cast<Map<String, dynamic>>()
            .map((booking) {
              final slotBookings =
                  (booking['SlotBookings'] as List?)
                      ?.cast<Map<String, dynamic>>() ??
                  [];
              final upcoming = _upcomingSlotBookings(slotBookings);
              if (upcoming.isEmpty) return null;
              return {...booking, 'SlotBookings': upcoming};
            })
            .whereType<Map<String, dynamic>>()
            .toList();

        if (upcomingBookings.isEmpty) {
          return RefreshIndicator(
            onRefresh: () async => refresh(),
            color: AppColors.primary,
            child: ListView(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: _EmptyBookingsView(),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async => refresh(),
          color: AppColors.primary,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            itemCount: upcomingBookings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              return AnimatedBuilder(
                animation: _animController,
                builder: (context, child) {
                  final delay = (index * 0.12).clamp(0.0, 0.5);
                  final t = ((_animController.value - delay) / 0.5)
                      .clamp(0.0, 1.0);
                  return Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, 20 * (1 - t)),
                      child: child,
                    ),
                  );
                },
                child: _BookingCard(
                  booking: upcomingBookings[index],
                  formatDateLabel: _formatDateLabel,
                  formatBookedOn: _formatBookedOn,
                  parseSlotDateTime: _parseSlotDateTime,
                  onCancel: _cancelSpaSlotBooking,
                ),
              );
            },
          ),
        );
  }
}

// ── Booking Card ──────────────────────────────────────────────────────────────

class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final String Function(String) formatDateLabel;
  final String Function(String) formatBookedOn;
  final DateTime? Function(String, String) parseSlotDateTime;
  final Future<void> Function(String, String) onCancel;

  const _BookingCard({
    required this.booking,
    required this.formatDateLabel,
    required this.formatBookedOn,
    required this.parseSlotDateTime,
    required this.onCancel,
  });

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return Colors.green.shade600;
      case 'pending':   return Colors.orange.shade600;
      case 'cancelled': return Colors.red.shade600;
      default:          return AppColors.primary;
    }
  }

  Color _statusBg(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return Colors.green.shade50;
      case 'pending':   return Colors.orange.shade50;
      case 'cancelled': return Colors.red.shade50;
      default:          return AppColors.primary.withOpacity(0.08);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return Icons.check_circle_rounded;
      case 'pending':   return Icons.schedule_rounded;
      case 'cancelled': return Icons.cancel_rounded;
      default:          return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingId    = booking['id']?.toString() ?? '';
    final currency     = booking['currencyCode']?.toString() ?? '';
    final totalAmount  = booking['totalAmount']?.toString() ?? '0';
    final status       = booking['status']?.toString() ?? 'unknown';
    final createdAt    = booking['createdAt']?.toString() ?? '';
    final slotBookings =
        (booking['SlotBookings'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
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
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.receipt_long_rounded,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Booking #${bookingId.split('-').first.toUpperCase()}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      if (createdAt.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Booked on ${formatBookedOn(createdAt)}',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _statusBg(status),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_statusIcon(status),
                              size: 11, color: _statusColor(status)),
                          const SizedBox(width: 4),
                          Text(
                            status.capitalizeFirst ?? status,
                            style: TextStyle(
                              color: _statusColor(status),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$currency $totalAmount',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Divider(height: 1, color: AppColors.border),

          // Slot rows
          ...slotBookings.asMap().entries.map((entry) {
            final isLast = entry.key == slotBookings.length - 1;
            return Column(
              children: [
                _SlotRow(
                  slotBooking: entry.value,
                  bookingId: bookingId,
                  currency: currency,
                  onCancel: onCancel,
                ),
                if (!isLast)
                  Divider(
                      height: 1,
                      color: AppColors.border.withOpacity(0.5)),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// ── Slot Row ──────────────────────────────────────────────────────────────────

class _SlotRow extends StatelessWidget {
  final Map<String, dynamic> slotBooking;
  final String bookingId;
  final String currency;
  final Future<void> Function(String, String) onCancel;

  const _SlotRow({
    required this.slotBooking,
    required this.bookingId,
    required this.currency,
    required this.onCancel,
  });

  String _timeOnly(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      final hour = dt.hour;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour % 12 == 0 ? 12 : hour % 12;
      return '$displayHour:$minute $period';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final spa          = slotBooking['spa'] as Map<String, dynamic>?;
    final spaSlots     = slotBooking['spaSlots'] as Map<String, dynamic>?;
    final slotDate     = spaSlots?['spaDate']?['date']?.toString() ?? '';
    final start        = spaSlots?['startTime']?.toString() ?? '';
    final end          = spaSlots?['endTime']?.toString() ?? '';
    final slotAmount   = slotBooking['amount']?.toString() ?? '';
    final slotBookingId = slotBooking['id']?.toString() ?? '';
    final spaName      = spa?['name']?.toString() ?? 'Spa service';
    final dateFormatted = slotDate.split('T').first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                Icon(Icons.spa_rounded, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(spaName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 6),
                _DetailRow(
                    icon: Icons.calendar_today_rounded,
                    label: dateFormatted),
                const SizedBox(height: 3),
                _DetailRow(
                    icon: Icons.access_time_rounded,
                    label: '${_timeOnly(start)} – ${_timeOnly(end)}'),
                const SizedBox(height: 8),
                Text(
                  '$currency $slotAmount',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          _CancelButton(
            onPressed: () async {
              final confirmed =
                  await _showCancelDialog(context, spaName);
              if (confirmed == true &&
                  bookingId.isNotEmpty &&
                  slotBookingId.isNotEmpty) {
                await onCancel(bookingId, slotBookingId);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<bool?> _showCancelDialog(
      BuildContext context, String spaName) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.event_busy_rounded,
                  color: Colors.red.shade400, size: 20),
            ),
            const SizedBox(width: 12),
            const Text('Cancel Slot?',
                style:
                    TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          ],
        ),
        content: Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Text(
            'Are you sure you want to cancel your booking at $spaName? This action cannot be undone.',
            style: TextStyle(
                color: AppColors.textMuted, height: 1.5, fontSize: 14),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Keep it',
                style: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade500,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 10),
            ),
            child: const Text('Yes, Cancel',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _DetailRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12, color: AppColors.textMuted),
        const SizedBox(width: 5),
        Text(label,
            style:
                TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    );
  }
}

class _CancelButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _CancelButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.red.shade500,
        side: BorderSide(color: Colors.red.shade200),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: Colors.red.shade50,
      ),
      child: const Text('Cancel',
          style:
              TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

// ── Empty Bookings ────────────────────────────────────────────────────────────

class _EmptyBookingsView extends StatelessWidget {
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
          child: Icon(Icons.spa_outlined,
              size: 48, color: AppColors.primary.withOpacity(0.3)),
        ),
        const SizedBox(height: 20),
        Text(
          'No upcoming bookings',
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark),
        ),
        const SizedBox(height: 8),
        Text(
          'Your upcoming spa sessions\nwill appear here.',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: AppColors.textMuted, fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 6),
        Text(
          'Pull down to refresh',
          style: TextStyle(
              color: AppColors.textMuted.withOpacity(0.5), fontSize: 12),
        ),
      ],
    );
  }
}

// ── Loading ───────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (_, __) => _ShimmerCard(),
    );
  }
}

class _ShimmerCard extends StatefulWidget {
  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final shimmer = Color.lerp(
            Colors.grey.shade100, Colors.grey.shade200, _anim.value)!;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: shimmer,
                          borderRadius: BorderRadius.circular(12))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                            height: 14,
                            width: 140,
                            decoration: BoxDecoration(
                                color: shimmer,
                                borderRadius: BorderRadius.circular(7))),
                        const SizedBox(height: 8),
                        Container(
                            height: 11,
                            width: 100,
                            decoration: BoxDecoration(
                                color: shimmer,
                                borderRadius: BorderRadius.circular(6))),
                      ],
                    ),
                  ),
                  Container(
                      width: 70,
                      height: 28,
                      decoration: BoxDecoration(
                          color: shimmer,
                          borderRadius: BorderRadius.circular(14))),
                ],
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: AppColors.border),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                          color: shimmer,
                          borderRadius: BorderRadius.circular(10))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                            height: 13,
                            width: 120,
                            decoration: BoxDecoration(
                                color: shimmer,
                                borderRadius: BorderRadius.circular(6))),
                        const SizedBox(height: 8),
                        Container(
                            height: 11,
                            width: 160,
                            decoration: BoxDecoration(
                                color: shimmer,
                                borderRadius: BorderRadius.circular(6))),
                        const SizedBox(height: 6),
                        Container(
                            height: 11,
                            width: 130,
                            decoration: BoxDecoration(
                                color: shimmer,
                                borderRadius: BorderRadius.circular(6))),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Error ─────────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wifi_off_rounded,
                  size: 36, color: Colors.red.shade400),
            ),
            const SizedBox(height: 20),
            Text(
              'Could not load bookings',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textMuted, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}