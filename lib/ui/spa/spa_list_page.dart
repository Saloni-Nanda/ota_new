import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/ui/spa/spa_bookings_page.dart';
import 'package:royalcontinent/ui/spa/spa_details_page.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class SpaListPage extends StatefulWidget {
  const SpaListPage({super.key});

  @override
  State<SpaListPage> createState() => _SpaListPageState();
}

class _SpaListPageState extends State<SpaListPage>
    with TickerProviderStateMixin {
  late final String propertyCode;
  late final String propertyName;
  late AnimationController _animController;
  late TabController _tabController;

  // GlobalKey to call reload() on the spa list tab
  final GlobalKey<_SpaListTabState> _spaListKey =
      GlobalKey<_SpaListTabState>();

  // GlobalKey to call refresh() on the embedded bookings tab
  final GlobalKey<SpaBookingsPageState> _bookingsKey =
      GlobalKey<SpaBookingsPageState>();

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    propertyCode =
        (args is Map<String, dynamic> && args['propertyCode'] != null)
            ? args['propertyCode'].toString()
            : '';
    propertyName =
        (args is Map<String, dynamic> && args['propertyName'] != null)
            ? args['propertyName'].toString()
            : 'Spa';
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _animController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  /// Called from the bookings tab after a cancel, so the spa list re-fetches
  /// fresh slot counts from the API.
  void _onCancelSuccess() {
    _spaListKey.currentState?.reload();
    _animController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Fixed App Bar (doesn't scroll)
            Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Top bar with back button and title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      child: Row(
                        children: [
                          // Back button
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                              color: AppColors.textDark,
                              onPressed: () => Get.back(),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Title and location
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Wellness & Spa',
                                  style: TextStyle(
                                    color: AppColors.textDark,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_rounded,
                                      size: 14,
                                      color: AppColors.primary.withOpacity(0.7),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      propertyName,
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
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
                    // Fixed Tab Bar
                    _SpaTabBar(controller: _tabController),
                  ],
                ),
              ),
            ),
            // Tab Bar View (scrollable content)
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Spa List tab — owns its own future and reload logic
                  _SpaListTab(
                    key: _spaListKey,
                    propertyCode: propertyCode,
                    animController: _animController,
                    bookingsKey: _bookingsKey,
                  ),
                  // My Bookings tab — calls _onCancelSuccess when a slot is cancelled
                  SpaBookingsPage(
                    key: _bookingsKey,
                    embedded: true,
                    onCancelSuccess: _onCancelSuccess,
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

// ── Tab Bar ───────────────────────────────────────────────────────────────────

class _SpaTabBar extends StatelessWidget {
  final TabController controller;
  const _SpaTabBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          bottom: BorderSide(color: AppColors.border.withOpacity(0.5)),
          top: BorderSide(color: AppColors.border.withOpacity(0.3)),
        ),
      ),
      child: TabBar(
        controller: controller,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primary,
        indicatorWeight: 2.5,
        indicatorSize: TabBarIndicatorSize.label,
        indicatorPadding: const EdgeInsets.symmetric(horizontal: 4),
        labelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.2,
        ),
        tabs: const [
          Tab(text: 'Spa List'),
          Tab(text: 'My Bookings'),
        ],
      ),
    );
  }
}

// ── Spa List Tab ──────────────────────────────────────────────────────────────
// Converted to StatefulWidget so it owns its own future and can call
// reload() via GlobalKey — no more passing spaFuture down from the parent.

class _SpaListTab extends StatefulWidget {
  final String propertyCode;
  final AnimationController animController;
  final GlobalKey<SpaBookingsPageState>? bookingsKey;

  const _SpaListTab({
    super.key,
    required this.propertyCode,
    required this.animController,
    this.bookingsKey,
  });

  @override
  State<_SpaListTab> createState() => _SpaListTabState();
}

class _SpaListTabState extends State<_SpaListTab> {
  late Future<List<dynamic>> _spaFuture;

  @override
  void initState() {
    super.initState();
    _spaFuture = _loadSpas();
  }

  Future<List<dynamic>> _loadSpas() async {
    if (widget.propertyCode.isEmpty) {
      throw Exception('Property code is missing');
    }
    final api = Get.find<ApiController>();
    final result = await api.fetchSpasForProperty(widget.propertyCode);
    if (result['success'] == true && result['data'] is List) {
      return List<dynamic>.from(result['data'] as List);
    }
    throw Exception(result['error'] ?? 'Failed to load spas');
  }

  /// Called by SpaListPage via GlobalKey after a cancel or booking,
  /// re-fetches the spa list from the API so slot counts are fresh.
  void reload() {
    setState(() => _spaFuture = _loadSpas());
    widget.animController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _spaFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _LoadingView();
        }
        if (snapshot.hasError) {
          return _ErrorView(
              message: snapshot.error.toString(), onRetry: reload);
        }

        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return _EmptyView(
            icon: Icons.spa_outlined,
            message: 'No spa services found\nfor this property.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async => reload(),
          color: AppColors.primary,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final spa = items[index] as Map<String, dynamic>;
              return AnimatedBuilder(
                animation: widget.animController,
                builder: (context, child) {
                  final delay = (index * 0.1).clamp(0.0, 0.5);
                  final start = delay;
                  final end = (delay + 0.5).clamp(0.0, 1.0);
                  final t = (((widget.animController.value - start) /
                              (end - start))
                          .clamp(0.0, 1.0));
                  return Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, 24 * (1 - t)),
                      child: child,
                    ),
                  );
                },
                child: _SpaCard(
                  spa: spa,
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    final result = await Get.to(
                      () => SpaDetailsPage(spa: spa),
                      transition: Transition.cupertino,
                    );
                    if (result == true) {
                      // Booking was made — refresh bookings tab too
                      widget.bookingsKey?.currentState?.refresh();
                    }
                    // Always re-fetch spa list so slot counts are up to date
                    reload();
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ── Spa Card ──────────────────────────────────────────────────────────────────

class _SpaCard extends StatelessWidget {
  final Map<String, dynamic> spa;
  final VoidCallback onTap;
  const _SpaCard({required this.spa, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = spa['name']?.toString() ?? 'Unknown Spa';
    final description = spa['description']?.toString() ?? '';
    final location = spa['location']?.toString() ?? '';
    final serviceTime = spa['serviceTime']?.toString() ?? '';
    final discountValue = spa['discountValue']?.toString() ?? '';
    final currencyCode = spa['currencyCode']?.toString() ?? '';
    final category = spa['Category'] is Map
        ? spa['Category']['name']?.toString() ?? ''
        : '';
    final images = spa['images'] as List?;
    final imageUrl =
        images != null && images.isNotEmpty ? images.first?.toString() : null;

    final spaDates = spa['SpaDates'] as List? ?? [];
    final now = DateTime.now();
    int totalSlots = 0;
    for (final d in spaDates) {
      final slots = (d['Slots'] as List?) ?? [];
      for (final slot in slots) {
        final isBooked = slot['isBooked'] == true;
        if (isBooked) continue;
        try {
          final dt = DateTime.parse(slot['startTime'].toString()).toLocal();
          if (dt.isAfter(now)) totalSlots++;
        } catch (_) {
          totalSlots++;
        }
      }
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(22)),
              child: Stack(
                children: [
                  imageUrl != null && imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _ImagePlaceholder(),
                          errorWidget: (_, __, ___) => _ImagePlaceholder(),
                        )
                      : _ImagePlaceholder(),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 80,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (category.isNotEmpty)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          category,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  if (discountValue.isNotEmpty)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          '$currencyCode $discountValue',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  if (totalSlots > 0)
                    Positioned(
                      bottom: 10,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.green.shade400,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$totalSlots slots available',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded,
                            size: 13, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            location,
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textDark.withOpacity(0.7),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (serviceTime.isNotEmpty)
                        _InfoChip(
                          icon: Icons.timer_rounded,
                          label: '$serviceTime min',
                        ),
                      const Spacer(),
                      _ViewSlotsButton(),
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

class _ImagePlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      color: AppColors.primary.withOpacity(0.07),
      child: Center(
        child: Icon(Icons.spa_outlined,
            size: 44, color: AppColors.primary.withOpacity(0.25)),
      ),
    );
  }
}

class _ViewSlotsButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Text('View Slots',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
          SizedBox(width: 5),
          Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 13),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ── Loading ───────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      itemCount: 4,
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
        final shimmer =
            Color.lerp(Colors.grey.shade100, Colors.grey.shade200, _anim.value)!;
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: shimmer,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(22)),
                  )),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                        height: 18,
                        width: 160,
                        decoration: BoxDecoration(
                            color: shimmer,
                            borderRadius: BorderRadius.circular(8))),
                    const SizedBox(height: 10),
                    Container(
                        height: 12,
                        width: 100,
                        decoration: BoxDecoration(
                            color: shimmer,
                            borderRadius: BorderRadius.circular(6))),
                    const SizedBox(height: 14),
                    Container(
                        height: 12,
                        width: double.infinity,
                        decoration: BoxDecoration(
                            color: shimmer,
                            borderRadius: BorderRadius.circular(6))),
                    const SizedBox(height: 6),
                    Container(
                        height: 12,
                        width: 220,
                        decoration: BoxDecoration(
                            color: shimmer,
                            borderRadius: BorderRadius.circular(6))),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Error / Empty ─────────────────────────────────────────────────────────────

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
              'Something went wrong',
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyView({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(icon,
                size: 48, color: AppColors.primary.withOpacity(0.3)),
          ),
          const SizedBox(height: 20),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: AppColors.textMuted, fontSize: 15, height: 1.6),
          ),
        ],
      ),
    );
  }
}