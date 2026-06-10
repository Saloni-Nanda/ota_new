import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class SpaDetailsPage extends StatefulWidget {
  final Map<String, dynamic> spa;
  const SpaDetailsPage({super.key, required this.spa});

  @override
  State<SpaDetailsPage> createState() => _SpaDetailsPageState();
}

class _SpaDetailsPageState extends State<SpaDetailsPage>
    with TickerProviderStateMixin {
  int _selectedDateIndex = -1;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _selectedDateIndex = _firstVisibleDateIndex();
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  // ── Date helpers ────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> get _spaDates {
    final raw = widget.spa['SpaDates'];
    if (raw is List) return raw.cast<Map<String, dynamic>>();
    return [];
  }

  int _firstVisibleDateIndex() {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);

    // Prefer exact today
    for (int i = 0; i < _spaDates.length; i++) {
      final raw = _spaDates[i]['date']?.toString() ?? '';
      try {
        final dt = DateTime.parse(raw).toLocal();
        if (DateTime(dt.year, dt.month, dt.day) == todayOnly) return i;
      } catch (_) {}
    }

    // Fallback: next future date
    for (int i = 0; i < _spaDates.length; i++) {
      final raw = _spaDates[i]['date']?.toString() ?? '';
      try {
        final dt = DateTime.parse(raw).toLocal();
        if (DateTime(dt.year, dt.month, dt.day).isAfter(todayOnly)) return i;
      } catch (_) {}
    }

    return 0;
  }

  bool _isDateVisible(String rawDate) {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      return !DateTime(dt.year, dt.month, dt.day).isBefore(todayOnly);
    } catch (_) {
      return true;
    }
  }

  bool get _hasAnyAvailableSlots {
    for (int i = 0; i < _spaDates.length; i++) {
      final date = _spaDates[i];
      final rawDate = date['date']?.toString() ?? '';
      if (!_isDateVisible(rawDate)) continue;
      
      final rawSlots = (date['Slots'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final availableSlots = rawSlots.where((slot) => !_isBookedSlot(slot)).toList();
      
      if (availableSlots.isNotEmpty) return true;
    }
    return false;
  }

  String _formatDateChip(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final today = DateTime.now();
      final isToday = dt.year == today.year &&
          dt.month == today.month &&
          dt.day == today.day;
      if (isToday) return 'Today\n${months[dt.month - 1]} ${dt.day}';
      return '${days[dt.weekday - 1]}\n${months[dt.month - 1]} ${dt.day}';
    } catch (_) {
      return raw.split('T').first;
    }
  }

  String _formatDateLong(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return '${days[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}';
    } catch (_) {
      return raw.split('T').first;
    }
  }

  // ── Slot helpers ────────────────────────────────────────────────────────────

  String _formatTime(String raw) {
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

  DateTime? _parseSlotDateTime(String dateRaw, String timeRaw) {
    if (timeRaw.trim().isEmpty) return null;
    try {
      return DateTime.parse(timeRaw).toLocal();
    } catch (_) {}

    if (dateRaw.trim().isEmpty) return null;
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
    final timeParts = value.split(':');
    if (timeParts.length < 2) return DateTime(date.year, date.month, date.day);

    var hour = int.tryParse(timeParts[0]);
    final minute = int.tryParse(timeParts[1]);
    if (hour == null || minute == null) return DateTime(date.year, date.month, date.day);

    if (normalized.endsWith('pm') && hour < 12) hour += 12;
    if (normalized.endsWith('am') && hour == 12) hour = 0;

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  bool _isBookedSlot(Map<String, dynamic> slot) {
    final value = slot['isBooked'] ?? slot['isbooked'];
    if (value == null) return false;
    if (value == true) return true;
    if (value is String) {
      final n = value.trim().toLowerCase();
      return n == 'true' || n == '1' || n == 'yes';
    }
    if (value is num) return value != 0;
    return false;
  }

  List<Map<String, dynamic>> get _filteredSlots {
    if (_spaDates.isEmpty || _selectedDateIndex < 0) return [];
    final date = _spaDates[_selectedDateIndex];
    final rawSlots =
        (date['Slots'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final now = DateTime.now();

    final filtered = rawSlots.where((slot) {
      if (_isBookedSlot(slot)) return false;
      final slotDateTime = _parseSlotDateTime(
        date['date']?.toString() ?? '',
        slot['startTime']?.toString() ?? '',
      );
      return slotDateTime == null ? true : slotDateTime.isAfter(now);
    }).toList();

    filtered.sort((a, b) {
      final aTime = _parseSlotDateTime(
          date['date']?.toString() ?? '', a['startTime']?.toString() ?? '');
      final bTime = _parseSlotDateTime(
          date['date']?.toString() ?? '', b['startTime']?.toString() ?? '');
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return aTime.compareTo(bTime);
    });

    return filtered;
  }

  // ── Booking ─────────────────────────────────────────────────────────────────

  String _spaId() =>
      widget.spa['id']?.toString() ??
      widget.spa['_id']?.toString() ??
      widget.spa['spaId']?.toString() ??
      '';

  String _slotId(Map<String, dynamic> slot) =>
      slot['id']?.toString() ??
      slot['_id']?.toString() ??
      slot['spaSlotId']?.toString() ??
      '';

  double _slotAmount(Map<String, dynamic> slot) {
    final value = slot['amount'] ?? slot['price'] ?? slot['amountValue'] ?? 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  Future<void> _onBookSlotTap(Map<String, dynamic> slot) async {
    final authCtrl = Get.find<AuthController>();
    if (!authCtrl.ensureLoggedIn(
      message: 'Login required to book spa slot',
      redirectTo: AppRoutes.spaDetails,
      args: {'spa': widget.spa},
    )) return;

    HapticFeedback.lightImpact();
    final booked = await _showBookingSheet(slot);
    if (booked == true) {
      setState(() {
        slot['isBooked'] = true;
      });
    }
  }

  Future<bool?> _showBookingSheet(Map<String, dynamic> slot) async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final amount = _slotAmount(slot);
    final currency = widget.spa['currencyCode']?.toString() ?? 'AED';
    final start = _formatTime(slot['startTime']?.toString() ?? '');
    final end = _formatTime(slot['endTime']?.toString() ?? '');
    final dateLabel = _spaDates.isNotEmpty && _selectedDateIndex >= 0
        ? _formatDateLong(_spaDates[_selectedDateIndex]['date']?.toString() ?? '')
        : '';

    return await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BookingSheet(
        formKey: formKey,
        nameController: nameController,
        emailController: emailController,
        phoneController: phoneController,
        dateLabel: dateLabel,
        start: start,
        end: end,
        amount: amount,
        currency: currency,
        spaName: widget.spa['name']?.toString() ?? 'Spa',
        onSubmit: () async {
          if (!formKey.currentState!.validate()) return false;
          final api = Get.find<ApiController>();
          final spaId = _spaId();
          final slotId = _slotId(slot);
          if (spaId.isEmpty || slotId.isEmpty) {
            Get.rawSnackbar(
                message: 'Unable to build booking payload',
                backgroundColor: Colors.red);
            return false;
          }
          final result = await api.reserveSpaSlots(
            userName: nameController.text.trim(),
            userEmail: emailController.text.trim(),
            userContactNumber: phoneController.text.trim(),
            currencyCode: currency,
            slots: [
              {'spaId': spaId, 'spaSlotId': slotId, 'amount': amount}
            ],
          );
          if (result['success'] == true) return true;
          Get.rawSnackbar(
            message: result['error']?.toString() ?? 'Booking failed',
            backgroundColor: Colors.red,
          );
          return false;
        },
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final spa = widget.spa;
    final name = spa['name']?.toString() ?? 'Spa';
    final description = spa['description']?.toString() ?? '';
    final location = spa['location']?.toString() ?? '';
    final serviceTime = spa['serviceTime']?.toString() ?? '';
    final currency = spa['currencyCode']?.toString() ?? '';
    final discountValue = spa['discountValue']?.toString() ?? '';
    final category = spa['Category'] is Map
        ? spa['Category']['name']?.toString() ?? ''
        : '';
    final subCategory = spa['SubCategory'] is Map
        ? spa['SubCategory']['name']?.toString() ?? ''
        : '';
    final images = spa['images'] as List?;
    final imageUrl =
        images != null && images.isNotEmpty ? images.first?.toString() : null;
    final slots = _filteredSlots;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: imageUrl != null && imageUrl.isNotEmpty ? 300 : 0,
              pinned: true,
              stretch: true,
              backgroundColor: AppColors.background,
              elevation: 0,
              iconTheme: IconThemeData(color: AppColors.textDark),
              leading: GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8)
                    ],
                  ),
                  child: Icon(Icons.arrow_back_ios_new_rounded,
                      size: 16, color: AppColors.textDark),
                ),
              ),
              flexibleSpace: imageUrl != null && imageUrl.isNotEmpty
                  ? FlexibleSpaceBar(
                      stretchModes: const [
                        StretchMode.zoomBackground,
                        StretchMode.fadeTitle,
                      ],
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AppColors.primary.withOpacity(0.08),
                              child: Center(
                                child: Icon(Icons.spa_outlined,
                                    size: 48,
                                    color:
                                        AppColors.primary.withOpacity(0.3)),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.primary.withOpacity(0.08),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            height: 120,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    AppColors.background,
                                    AppColors.background.withOpacity(0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (category.isNotEmpty)
                            Positioned(
                              bottom: 20,
                              left: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  category,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                        ],
                      ),
                    )
                  : null,
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                                name,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                  height: 1.2,
                                ),
                              ),
                              if (subCategory.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  subCategory,
                                  style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 13),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (discountValue.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppColors.primary.withOpacity(0.2)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  currency,
                                  style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  discountValue,
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (location.isNotEmpty)
                          _Pill(
                              icon: Icons.location_on_rounded,
                              label: location),
                        if (serviceTime.isNotEmpty)
                          _Pill(
                              icon: Icons.timer_rounded,
                              label: '$serviceTime min'),
                      ],
                    ),

                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        description,
                        style: TextStyle(
                            color: AppColors.textDark.withOpacity(0.72),
                            fontSize: 14,
                            height: 1.65),
                      ),
                    ],

                    const SizedBox(height: 28),

                    if (_hasAnyAvailableSlots) ...[
                      _SectionLabel(
                          label: 'Choose a Date',
                          icon: Icons.calendar_month_rounded),
                      const SizedBox(height: 14),

                      SizedBox(
                        height: 72,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _spaDates.length,
                          itemBuilder: (context, index) {
                            final date = _spaDates[index];
                            final rawDate = date['date']?.toString() ?? '';
                            if (!_isDateVisible(rawDate)) {
                              return const SizedBox.shrink();
                            }

                            final rawSlots = (date['Slots'] as List?)?.cast<Map<String, dynamic>>() ?? [];
                            final hasAvailableSlots = rawSlots.any((slot) => !_isBookedSlot(slot));
                            
                            if (!hasAvailableSlots) {
                              return const SizedBox.shrink();
                            }

                            final label = _formatDateChip(rawDate);
                            final lines = label.split('\n');
                            final selected = _selectedDateIndex == index;

                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedDateIndex = index);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                                margin: const EdgeInsets.only(right: 10),
                                width: 70,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.border,
                                    width: selected ? 2 : 1,
                                  ),
                                  boxShadow: selected
                                      ? [
                                          BoxShadow(
                                            color: AppColors.primary
                                                .withOpacity(0.3),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          )
                                        ]
                                      : [],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      lines.first,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white.withOpacity(0.85)
                                            : AppColors.textMuted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      lines.length > 1 ? lines[1] : '',
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : AppColors.textDark,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 28),
                    ],

                    if (slots.isNotEmpty && _hasAnyAvailableSlots) ...[
                      Row(
                        children: [
                          _SectionLabel(
                              label: 'Available Slots',
                              icon: Icons.access_time_rounded),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${slots.length} open',
                              style: TextStyle(
                                  color: Colors.green.shade600,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (!_hasAnyAvailableSlots)
                      _NoSlotsAvailableView()
                    else if (slots.isEmpty)
                      _EmptySlotsView()
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: slots.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final slot = slots[index];
                          return _SlotCard(
                            slot: slot,
                            currency: currency,
                            formatTime: _formatTime,
                            slotAmount: _slotAmount,
                            onBook: () => _onBookSlotTap(slot),
                          );
                        },
                      ),

                    const SizedBox(height: 40),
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

// ── Slot Card Widget ─────────────────────────────────────────────────────────

class _SlotCard extends StatelessWidget {
  final Map<String, dynamic> slot;
  final String currency;
  final String Function(String) formatTime;
  final double Function(Map<String, dynamic>) slotAmount;
  final VoidCallback onBook;

  const _SlotCard({
    required this.slot,
    required this.currency,
    required this.formatTime,
    required this.slotAmount,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final start = formatTime(slot['startTime']?.toString() ?? '');
    final end = formatTime(slot['endTime']?.toString() ?? '');
    final amount = slotAmount(slot);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.access_time_filled_rounded,
                color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$start – $end',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: Colors.green.shade500,
                          shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Available',
                      style: TextStyle(
                          color: Colors.green.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
             
              GestureDetector(
                onTap: onBook,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Book',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── No Slots Available View ─────────────────────────────────────────────────

class _NoSlotsAvailableView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.spa_outlined,
                size: 32, color: AppColors.primary.withOpacity(0.4)),
          ),
          const SizedBox(height: 14),
          Text(
            'No slots available',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.textDark),
          ),
          const SizedBox(height: 6),
          Text(
            'This spa currently has no available time slots.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ── Empty Slots View ─────────────────────────────────────────────────────────

class _EmptySlotsView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.event_busy_rounded,
                size: 32, color: AppColors.primary.withOpacity(0.4)),
          ),
          const SizedBox(height: 14),
          Text(
            'No slots on this date',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.textDark),
          ),
          const SizedBox(height: 6),
          Text(
            'Try selecting a different date.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ── Section Label Widget ─────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final IconData icon;
  const _SectionLabel({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 14, color: AppColors.primary),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark),
        ),
      ],
    );
  }
}

// ── Pill Widget ──────────────────────────────────────────────────────────────

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Pill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
                color: AppColors.textDark,
                fontSize: 12,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ── Booking Bottom Sheet ─────────────────────────────────────────────────────

class _BookingSheet extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final String dateLabel;
  final String start;
  final String end;
  final double amount;
  final String currency;
  final String spaName;
  final Future<bool> Function() onSubmit;

  const _BookingSheet({
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.phoneController,
    required this.dateLabel,
    required this.start,
    required this.end,
    required this.amount,
    required this.currency,
    required this.spaName,
    required this.onSubmit,
  });

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  bool _isSubmitting = false;
  bool _isSuccess = false;

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    final success = await widget.onSubmit();
    if (!mounted) return;
    if (success) {
      HapticFeedback.mediumImpact();
      setState(() {
        _isSubmitting = false;
        _isSuccess = true;
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.of(context).pop(true);
    } else {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
        top: 8,
      ),
      child: SingleChildScrollView(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _isSuccess
              ? _SuccessView(spaName: widget.spaName)
              : _FormView(sheet: this),
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  final String spaName;
  const _SuccessView({required this.spaName});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child:
                Icon(Icons.check_rounded, size: 44, color: Colors.green.shade500),
          ),
          const SizedBox(height: 20),
          const Text(
            'Booking Confirmed!',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Your slot at $spaName\nhas been successfully reserved.',
            textAlign: TextAlign.center,
            style:
                TextStyle(color: AppColors.textMuted, height: 1.5, fontSize: 14),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.primary.withOpacity(0.1),
            ),
          ),
          const SizedBox(height: 10),
          Text('Redirecting...',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _FormView extends StatelessWidget {
  final _BookingSheetState sheet;
  const _FormView({required this.sheet});

  @override
  Widget build(BuildContext context) {
    final w = sheet.widget;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 8, bottom: 22),
            decoration: BoxDecoration(
              color: AppColors.textMuted.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        Text('Complete Booking',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark)),
        const SizedBox(height: 2),
        Text(w.spaName,
            style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child:
                    const Icon(Icons.spa_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.dateLabel,
                        style:
                            TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    const SizedBox(height: 3),
                    Text('${w.start} – ${w.end}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                  ],
                ),
              ),
             
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text('Your Details',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark)),
        const SizedBox(height: 14),
        Form(
          key: w.formKey,
          child: Column(
            children: [
              _BookingField(
                controller: w.nameController,
                label: 'Full name',
                icon: Icons.person_outline_rounded,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
              const SizedBox(height: 10),
              _BookingField(
                controller: w.emailController,
                label: 'Email address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Email is required';
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(v.trim())) return 'Enter a valid email';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              _BookingField(
                controller: w.phoneController,
                label: 'Phone number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Phone number is required'
                    : null,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                onPressed: sheet._isSubmitting ? null : sheet._submit,
                child: sheet._isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 16),
                          SizedBox(width: 8),
                          Text('Confirm Booking',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BookingField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _BookingField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.primary, width: 1.5)),
        filled: true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}