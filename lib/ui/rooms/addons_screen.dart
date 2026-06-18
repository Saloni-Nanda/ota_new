import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:royalcontinent/utils/app_theme.dart';
import 'package:get/get.dart';

class AddonsScreen extends StatefulWidget {
  const AddonsScreen({super.key});

  @override
  State<AddonsScreen> createState() => _AddonsScreenState();
}

class _AddonsScreenState extends State<AddonsScreen> {
  final Map<String, int> _dateQuantities = {};
  // ── Parse arguments ───────────────────────────────────────

  late final List<dynamic> _addons;
  late final Function(List<Map<String, dynamic>>) _onAdd;
  late final VoidCallback _onSkip;
  late final Map<String, Map<String, dynamic>> _groupedAddons;
  late final int _nightsCount;
  late final String _currency;
  late final String _checkIn;
  late final String _checkOut;

  @override
  void initState() {
    super.initState();

    final args = Get.arguments as Map<String, dynamic>;
    _addons = args['addons'] as List<dynamic>;
    _onAdd = args['onAdd'] as Function(List<Map<String, dynamic>>);
    _onSkip = args['onSkip'] as VoidCallback;

    _groupedAddons = _buildGroupedAddons(_addons);
    _nightsCount = _groupedAddons.isEmpty
        ? 1
        : (_groupedAddons.values.first['dates'] as List).length;
    _currency = _groupedAddons.isNotEmpty
        ? _groupedAddons.values.first['currencyCode'] as String
        : 'USD';

    _checkIn = args['startDate'] as String? ?? '';
    _checkOut = args['endDate'] as String? ?? '';
    print('CheckIn: $_checkIn | CheckOut: $_checkOut');
  }

  Map<String, Map<String, dynamic>> _buildGroupedAddons(List<dynamic> addons) {
    final args = Get.arguments as Map<String, dynamic>;
    final endDate = args['endDate'] as String? ?? '';

    // ── Compute the last valid night (endDate - 1 day) ──
    DateTime? lastValidNight;
    if (endDate.isNotEmpty) {
      try {
        lastValidNight = DateTime.parse(
          endDate,
        ).subtract(const Duration(days: 1));
      } catch (_) {}
    }
    // ────────────────────────────────────────────────────

    final Map<String, Map<String, dynamic>> grouped = {};
    for (var addon in addons) {
      if (addon == null) continue;
      final addonMap = addon is Map<String, dynamic> ? addon : null;
      if (addonMap == null) continue;
      final addonData = addonMap['addon'] as Map<String, dynamic>?;
      if (addonData == null) continue;
      final addonId = addonData['id'];
      if (addonId == null) continue;

      final addonDate = addonMap['date']?.toString() ?? '';

      // ── Skip any date AFTER the last valid night ──
      // ── Skip any date AFTER the last valid night ──
      if (lastValidNight != null && addonDate.isNotEmpty) {
        try {
          final d = DateTime.parse(addonDate);
          // Compare date only, ignore time component
          final dDateOnly = DateTime(d.year, d.month, d.day);
          final lastDateOnly = DateTime(
            lastValidNight.year,
            lastValidNight.month,
            lastValidNight.day,
          );
          if (dDateOnly.isAfter(lastDateOnly)) continue;
        } catch (_) {}
      }
      // ─────────────────────────────────────────────

      if (!grouped.containsKey(addonId)) {
        final imgs = addonData['images'] as List? ?? [];
        grouped[addonId] = {
          'id': addonId,
          'availabilityId': addonMap['id'],
          'name': addonData['name'] ?? 'Add-on',
          'description': addonData['description'] ?? '',
          'price': addonMap['price'] ?? 0,
          'currencyCode': addonMap['currencyCode'] ?? 'USD',
          'postingRhythm': addonData['postingRhythm'] ?? 'per_night',
          'image': imgs.isNotEmpty ? imgs[0] : '',
          'category': addonData['category']?['name'] ?? '',
          'variant': addonData['addonVariant']?['name'] ?? '',
          'addonCode': addonData['code'] ?? addonData['addonCode'] ?? '',
          'dates': [addonMap['date']],
          'totalNights': 1,
        };
      } else {
        final existing = grouped[addonId]!;
        final dates = List<String>.from(existing['dates']);
        dates.add(addonDate);
        existing['dates'] = dates;
        existing['totalNights'] = dates.length;
      }
    }
    return grouped;
  }
  // ── Helpers ───────────────────────────────────────────────

  int _totalQtyForAddon(String id) {
    return _dateQuantities.entries
        .where((e) => e.key.startsWith('$id::'))
        .fold(0, (sum, e) => sum + e.value);
  }

  String _rhythmText(String r) {
    switch (r) {
      case 'per_night':
        return 'per night';
      case 'per_person_per_night':
        return 'per person / night';
      case 'per_stay':
        return 'one-time';
      default:
        return 'per stay';
    }
  }

  List<Map<String, dynamic>> _selected() {
    final List<Map<String, dynamic>> s = [];
    _groupedAddons.forEach((id, addon) {
      final dates = (addon['dates'] as List?)?.cast<String>() ?? [];
      for (final date in dates) {
        final qty = _dateQuantities['$id::$date'] ?? 0;
        if (qty > 0) {
          final entry = Map<String, dynamic>.from(addon);
          entry['quantity'] = qty;
          entry['selectedDate'] = date;
          s.add(entry);
        }
      }
    });
    return s;
  }

  // ── Build ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final sel = _selected();
    final totalItems = sel.fold<int>(0, (s, a) => s + (a['quantity'] as int));
    final totalPrice = sel.fold<double>(
      0,
      (s, a) => s + (a['price'] as num) * (a['quantity'] as int),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // ── Header ──────────────────────────────────────
            _buildHeader(),

            // ── Addon list ───────────────────────────────────
            Expanded(
              child: _groupedAddons.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: _groupedAddons.length,
                      itemBuilder: (_, i) {
                        final addon = _groupedAddons.values.elementAt(i);
                        final id = addon['id'].toString();
                        return _buildAddonCard(addon, id);
                      },
                    ),
            ),

            // ── Bottom CTA ───────────────────────────────────
            _buildBottomBar(sel, totalItems, totalPrice),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Back button
              GestureDetector(
                onTap: () {
                  Get.offNamed('/rooms');
                  // _onSkip();
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enhance Your Stay',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '$_nightsCount Night${_nightsCount > 1 ? 's' : ''} · Optional extras',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Decorative rule
          Row(
            children: [
              Container(width: 36, height: 2.5, color: AppColors.primary),
              const SizedBox(width: 5),
              Container(width: 12, height: 2.5, color: AppColors.secondary),
              const SizedBox(width: 5),
              Container(
                width: 5,
                height: 2.5,
                color: AppColors.secondary.withOpacity(0.4),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Addon Card ────────────────────────────────────────────

  Widget _buildAddonCard(Map<String, dynamic> addon, String id) {
    final isSelected = _totalQtyForAddon(id) > 0;
    final image = addon['image'].toString();
    final description = addon['description'] as String? ?? '';
    final rhythm = _rhythmText(addon['postingRhythm'] as String? ?? '');
    final category = addon['category'] as String? ?? '';
    final variant = addon['variant'] as String? ?? '';
    final addonDates = (addon['dates'] as List?)?.cast<String>() ?? [];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? AppColors.primary : Colors.grey[200]!,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? AppColors.primary.withOpacity(0.08)
                : Colors.black.withOpacity(0.04),
            blurRadius: isSelected ? 16 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Image with overlay ──────────────────────────────────
          Stack(
            children: [
              // Main image
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(19),
                  topRight: Radius.circular(19),
                ),
                child: SizedBox(
                  height: 260,
                  width: double.infinity,
                  child: Image.network(
                    image.isNotEmpty
                        ? image
                        : 'https://duve.com/wp-content/uploads/2022/12/Hotel-Amenities-1.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.primary.withOpacity(0.08),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.spa_outlined,
                              color: AppColors.primary.withOpacity(0.3),
                              size: 48,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No Image Available',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Gradient overlay for better text visibility
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.6),
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(19),
                      bottomRight: Radius.circular(19),
                    ),
                  ),
                ),
              ),

              // Category pill on image
              if (category.isNotEmpty)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.label_outline,
                          size: 12,
                          color: Colors.white.withOpacity(0.8),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          category,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withOpacity(0.9),
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Selection badge
              if (isSelected)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),

              // Price badge on image
              Positioned(
                bottom: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_currency ${addon['price']}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        rhythm,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Name on image overlay
              Positioned(
                bottom: 16,
                left: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      addon['name'] as String,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                        shadows: [
                          Shadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (variant.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        variant,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                          shadows: [
                            Shadow(
                              color: Colors.black26,
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // ── Description ──────────────────────────────────────
          if (description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      description,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          // ── Divider + Stepper ──────────────────────────────
          Container(height: 1, color: Colors.grey[100]),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: addonDates.length > 1
                ? _buildPerDateSteppers(addon, id)
                : _buildSingleStepper(addon, id),
          ),
        ],
      ),
    );
  }

  // ── Single Stepper (for one-time add-ons) ───────────────────────
  Widget _buildSingleStepper(Map<String, dynamic> addon, String id) {
    // single night — use the first date as key
    final date =
        ((addon['dates'] as List?)?.cast<String>() ?? []).firstOrNull ?? id;
    final key = '$id::$date';
    final qty = _dateQuantities[key] ?? 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        qty > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Total: $_currency ${(addon['price'] as num) * qty}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              )
            : Row(
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    size: 16,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Add to your stay',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
        Row(
          children: [
            _stepperBtn(
              icon: Icons.remove_rounded,
              enabled: qty > 0,
              onTap: () => setState(() => _dateQuantities[key] = qty - 1),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 36,
              alignment: Alignment.center,
              child: Text(
                '$qty',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: qty > 0 ? AppColors.primary : AppColors.textDark,
                ),
              ),
            ),
            _stepperBtn(
              icon: Icons.add_rounded,
              enabled: true,
              onTap: () => setState(() => _dateQuantities[key] = qty + 1),
            ),
          ],
        ),
      ],
    );
  }

  // ── Per-date Steppers ────────────────────────────────────

  Widget _buildPerDateSteppers(Map<String, dynamic> addon, String id) {
    final dates = (addon['dates'] as List?)?.cast<String>() ?? [];
    final price = addon['price'] as num;
    final totalQty = _totalQtyForAddon(id);
    final totalNightPrice = totalQty * price;

    String fmt(String raw) {
      try {
        final d = DateTime.parse(raw);
        const months = [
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
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return '${d.day} ${months[d.month - 1]}, ${days[d.weekday - 1]}';
      } catch (_) {
        return raw;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select add-ons per night',
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[500],
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        ...dates.map((date) {
          final key = '$id::$date';
          final qty = _dateQuantities[key] ?? 0;
          final active = qty > 0;
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: active
                  ? AppColors.primary.withOpacity(0.07)
                  : Colors.grey[50],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: active ? AppColors.primary : Colors.grey[200]!,
                width: active ? 1 : 0.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      active ? Icons.calendar_today : Icons.calendar_today_outlined,
                      size: 12,
                      color: active ? AppColors.primary : Colors.grey[400],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      fmt(date),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active ? AppColors.primary : AppColors.textDark,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _stepperBtn(
                      icon: Icons.remove_rounded,
                      enabled: qty > 0,
                      onTap: () =>
                          setState(() => _dateQuantities[key] = qty - 1),
                      size: 28,
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 30,
                      alignment: Alignment.center,
                      child: Text(
                        '$qty',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: active ? AppColors.primary : AppColors.textDark,
                        ),
                      ),
                    ),
                    _stepperBtn(
                      icon: Icons.add_rounded,
                      enabled: true,
                      onTap: () =>
                          setState(() => _dateQuantities[key] = qty + 1),
                      size: 28,
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
        if (totalQty > 0) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.08),
                  AppColors.primary.withOpacity(0.03),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primary.withOpacity(0.15),
                width: 0.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$totalQty night${totalQty > 1 ? 's' : ''} selected',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Total: $_currency $totalNightPrice',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── Stepper Button ────────────────────────────────────────

  Widget _stepperBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
    double size = 32,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: enabled ? AppColors.primary.withOpacity(0.1) : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: size * 0.5,
          color: enabled ? AppColors.primary : Colors.grey[400],
        ),
      ),
    );
  }

  // ── Empty State ───────────────────────────────────────────

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.07),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.spa_outlined,
              size: 48,
              color: AppColors.primary.withOpacity(0.4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No Add-ons Available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No extras available for these dates',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // ── Bottom Bar ────────────────────────────────────────────

  Widget _buildBottomBar(
    List<Map<String, dynamic>> sel,
    int totalItems,
    double totalPrice,
  ) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Summary strip
          if (totalItems > 0) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withOpacity(0.15)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$totalItems item${totalItems > 1 ? 's' : ''} added',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '$_currency ${totalPrice.toInt()}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],

          Row(
            children: [
              // Skip button
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Get.back();
                    _onSkip();
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: Colors.grey[300]!),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Skip',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Continue button
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () {
                    if (totalItems == 0) {
                      _showAddOrSkipDialog();
                    } else {
                      Get.back();
                      _onAdd(sel);
                    }
                  },
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primary],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          totalItems == 0
                              ? 'Continue'
                              : 'Continue with $totalItems item${totalItems > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Add this new method to show the dialog
  void _showAddOrSkipDialog() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                child: Column(
                  children: [
                    // Icon badge
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.hotel_class_outlined,
                        size: 30,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Title
                    const Text(
                      'No Add-ons Selected',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: Color(0xFF1A1A2E),
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 10),

                    // Divider with dot
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 32,
                          height: 1,
                          color: Colors.grey.shade200,
                        ),
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 32,
                          height: 1,
                          color: Colors.grey.shade200,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Subtitle
                    const Text(
                      'You haven\'t selected any add-ons for your stay. Would you like to enhance your experience or continue without them?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.65,
                        color: Color(0xFF6B7280),
                        letterSpacing: 0.1,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Primary button — Add Extras
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Get.back();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                          shadowColor: Colors.transparent,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.add_circle_outline,
                              size: 18,
                              color: Colors.white,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Add Extras',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Secondary button — Skip
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          Get.back();
                          Get.back();
                          _onSkip();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          side: BorderSide(
                            color: Colors.grey.shade300,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Continue Without Add-ons',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      barrierColor: Colors.black.withOpacity(0.45),
    );
  }
}