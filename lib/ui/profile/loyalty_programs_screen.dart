import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class LoyaltyProgramsScreen extends StatelessWidget {
  const LoyaltyProgramsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Loyalty Programs',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ),
      backgroundColor: AppColors.background,
      body: Obx(() {
        final customerData = authCtrl.customerData.value;

        if (customerData == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final programs =
            (customerData['CreationGuest'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            [];

        if (programs.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: programs.length,
          itemBuilder: (ctx, i) => _LoyaltyCard(guest: programs[i]),
        );
      }),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.07),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.card_giftcard_outlined,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No loyalty programs',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Complete bookings to start earning rewards',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _LoyaltyCard extends StatelessWidget {
  final Map<String, dynamic> guest;

  const _LoyaltyCard({required this.guest});

  @override
  Widget build(BuildContext context) {
    final cfg =
        guest['CreationLoyaltyConfig'] as Map<String, dynamic>? ?? {};
    final basic =
        cfg['BasicLoyaltyProgram'] as Map<String, dynamic>? ?? {};

    final propList =
        (cfg['PropertyLoyaltyConfig'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        [];
    final prop = propList.isNotEmpty ? propList.first : null;
    final hotelName = prop?['propertyName']?.toString().trim() ??
        prop?['propertyCode']?.toString() ??
        'Loyalty Program';

    final propLogo = prop?['loyalityConfigLogo'] as String?;
    final basicLogoList = basic['logo'] as List?;
    final basicLogo = (basicLogoList != null && basicLogoList.isNotEmpty)
        ? basicLogoList.first as String
        : null;
    final logoUrl =
        (propLogo != null && propLogo.isNotEmpty) ? propLogo : basicLogo;

    final int guestLevel = (guest['guestLevel'] as int?) ?? 0;
    final int bookings = (guest['noOfBookings'] as int?) ?? 0;
    final int safeBookings = bookings < 0 ? 0 : bookings;

    final num programDiscount = (cfg['discountValue'] as num?) ?? 0;
    final String discountType =
        cfg['loyaltyDiscountType']?.toString() ?? 'percentage';
    final String discountSuffix =
        discountType == 'percentage' ? '%' : '';

    final levels =
        (cfg['LoyalityLevels'] as List?)?.cast<Map<String, dynamic>>() ??
        [];

    Map<String, dynamic>? currentLevelData;
    for (final lv in levels) {
      if ((lv['level'] as num?)?.toInt() == guestLevel) {
        currentLevelData = lv;
        break;
      }
    }

    Map<String, dynamic>? nextLevelData;
    for (final lv in levels) {
      final lvl = (lv['level'] as num?)?.toInt() ?? 0;
      if (lvl > guestLevel) {
        nextLevelData = lv;
        break;
      }
    }

    final num currentDiscount =
        (currentLevelData?['discountPercentage'] as num?) ?? programDiscount;

    final int requiredBookings =
        (nextLevelData?['noOfReservations'] as num?)?.toInt() ?? 0;
    final double progress = requiredBookings > 0
        ? (safeBookings / requiredBookings).clamp(0.0, 1.0)
        : (levels.isEmpty ? 1.0 : 0.0);
    final int remaining =
        (requiredBookings > safeBookings)
            ? (requiredBookings - safeBookings)
            : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(
            hotelName: hotelName,
            guestLevel: guestLevel,
            logoUrl: logoUrl,
            programDiscount: programDiscount,
            discountSuffix: discountSuffix,
            bookings: bookings,
            hasLevels: levels.isNotEmpty,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
            child: _buildDiscountRow(
              currentDiscount: currentDiscount,
              discountSuffix: discountSuffix,
              programDiscount: programDiscount,
              discountType: discountType,
              nextLevelData: nextLevelData,
              remaining: remaining,
              levels: levels,
            ),
          ),
          if (levels.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Divider(height: 24, color: AppColors.border),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _buildProgress(
                safeBookings: safeBookings,
                requiredBookings: requiredBookings,
                progress: progress,
                remaining: remaining,
                nextLevelData: nextLevelData,
              ),
            ),
          ] else
            const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeader({
    required String hotelName,
    required int guestLevel,
    required String? logoUrl,
    required num programDiscount,
    required String discountSuffix,
    required int bookings,
    required bool hasLevels,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: logoUrl != null
                ? Image.network(
                    logoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.hotel_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  )
                : const Icon(
                    Icons.hotel_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hotelName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Up to $programDiscount$discountSuffix off',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$bookings bookings',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (hasLevels && guestLevel > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 0.5,
                ),
              ),
              child: Text(
                'Level $guestLevel',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDiscountRow({
    required num currentDiscount,
    required String discountSuffix,
    required num programDiscount,
    required String discountType,
    required Map<String, dynamic>? nextLevelData,
    required int remaining,
    required List<Map<String, dynamic>> levels,
  }) {
    final bool maxed = nextLevelData == null && levels.isNotEmpty;
    final bool noLevels = levels.isEmpty;

    final num? nextDiscount =
        nextLevelData?['discountPercentage'] as num?;

    final String currentSub = noLevels
        ? 'Flat discount on all bookings'
        : 'Active on all bookings';
    final String nextLabel = maxed
        ? 'Max level reached'
        : noLevels
            ? ''
            : 'Unlock at Level ${nextLevelData!['level']}';
    final String nextValueStr = noLevels
        ? ''
        : (nextDiscount != null ? '$nextDiscount$discountSuffix' : '—');
    final String nextSub = maxed
        ? "You're at the top!"
        : noLevels
            ? ''
            : '$remaining more booking${remaining == 1 ? '' : 's'}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _DiscountCell(
            label: 'Current discount',
            value: '$currentDiscount$discountSuffix',
            subLabel: currentSub,
            valueColor: AppColors.primary,
          ),
        ),
        if (!noLevels) ...[
          Container(width: 1, height: 70, color: AppColors.border),
          Expanded(
            child: _DiscountCell(
              label: nextLabel,
              value: nextValueStr,
              subLabel: nextSub,
              valueColor: maxed ? Colors.green.shade500 : AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProgress({
    required int safeBookings,
    required int requiredBookings,
    required double progress,
    required int remaining,
    required Map<String, dynamic>? nextLevelData,
  }) {
    final bool maxed = nextLevelData == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              maxed
                  ? 'All levels unlocked'
                  : 'Progress to Level ${nextLevelData!['level']}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            Text(
              maxed
                  ? '$safeBookings bookings'
                  : '$safeBookings / $requiredBookings',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: maxed ? 1.0 : progress,
            minHeight: 7,
            backgroundColor: AppColors.primary.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation<Color>(
              maxed ? Colors.green.shade400 : AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          maxed
              ? 'Congratulations — maximum level achieved!'
              : '$remaining more booking${remaining == 1 ? '' : 's'} to unlock the next reward',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _DiscountCell extends StatelessWidget {
  final String label;
  final String value;
  final String subLabel;
  final Color valueColor;

  const _DiscountCell({
    required this.label,
    required this.value,
    required this.subLabel,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subLabel,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}