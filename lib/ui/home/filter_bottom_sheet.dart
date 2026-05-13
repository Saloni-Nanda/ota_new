// filter_bottom_sheet.dart

import 'package:flutter/material.dart';
import 'package:royalcontinent/models/batch_hotels_model.dart';
import 'package:royalcontinent/utils/app_theme.dart';

/// FilterBottomSheet — star rating + property type + amenity filters
class FilterBottomSheet extends StatefulWidget {
  final HotelFilters            initialFilters;
  final ValueChanged<HotelFilters> onApply;
  final VoidCallback?           onClear;

  const FilterBottomSheet({
    super.key,
    required this.initialFilters,
    required this.onApply,
    this.onClear,
  });

  static Future<void> show({
    required BuildContext            context,
    required HotelFilters            initialFilters,
    required ValueChanged<HotelFilters> onApply,
    VoidCallback?                    onClear,
  }) {
    return showModalBottomSheet(
      context:          context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilterBottomSheet(
        initialFilters: initialFilters,
        onApply:        onApply,
        onClear:        onClear,
      ),
    );
  }

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late List<int> _selectedRatings;
  late List<String> _selectedPropertyTypes;
  late List<String> _selectedAmenities;
  late String       _searchQuery;

  // Rating options: 1 to 5 stars
  static const List<int> _ratingOptions = [1, 2, 3, 4, 5];
  
  // Property type options
  static const List<String> _propertyTypeOptions = [
    'Business Hotel',
    'Boutique Hotel',
    'Resort',
    'Residency',
    'Guest House',
  ];
  
  // Amenity options
  static const List<String> _amenityOptions = [
    'Free Parking',
    '24-hour Front Desk',
    'Air Conditioning',
    'Free Wi-Fi',
  ];

  @override
  void initState() {
    super.initState();
    // Convert double star ratings to int for UI
    _selectedRatings = widget.initialFilters.starRatings.map((s) => s.toInt()).toList();
    _selectedPropertyTypes = List.from(widget.initialFilters.propertyTypes);
    _selectedAmenities = List.from(widget.initialFilters.amenities);
    _searchQuery = widget.initialFilters.searchQuery;
  }

  int get _activeCount =>
      _selectedRatings.length +
      _selectedPropertyTypes.length +
      _selectedAmenities.length;

  void _toggleRating(int rating) => setState(() {
        _selectedRatings.contains(rating)
            ? _selectedRatings.remove(rating)
            : _selectedRatings.add(rating);
        _selectedRatings.sort();
      });

  void _togglePropertyType(String value) => setState(() {
        _selectedPropertyTypes.contains(value)
            ? _selectedPropertyTypes.remove(value)
            : _selectedPropertyTypes.add(value);
      });

  void _toggleAmenity(String a) => setState(() {
        _selectedAmenities.contains(a)
            ? _selectedAmenities.remove(a)
            : _selectedAmenities.add(a);
      });

  void _clearAllFilters() {
    setState(() {
      _selectedRatings.clear();
      _selectedPropertyTypes.clear();
      _selectedAmenities.clear();
    });
  }

  void _applyFilters() {
    widget.onApply(HotelFilters(
      city: widget.initialFilters.city,
      searchQuery: _searchQuery,
      starRatings: _selectedRatings.map((r) => r.toDouble()).toList(),
      propertyTypes: _selectedPropertyTypes,
      propertyCategories: const [],
      amenities: _selectedAmenities,
    ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize:     0.5,
        maxChildSize:     0.92,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width:  40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Row(
                children: [
                  Container(
                    width:  44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FILTERS',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 2.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Refine your search',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (_activeCount > 0)
                    GestureDetector(
                      onTap: _clearAllFilters,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: AppColors.secondary.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.clear_rounded,
                              size: 14,
                              color: AppColors.secondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$_activeCount',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Divider(height: 1, color: AppColors.border),

            // Scrollable content
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 16),
                children: [
                  // Star Rating Section
                  _buildRatingSection(),
                  const SizedBox(height: 32),
                  
                  // Property Type Section
                  _buildPropertyTypeSection(),
                  const SizedBox(height: 32),
                  
                  // Amenities Section
                  // _buildAmenitiesSection(),
                  // const SizedBox(height: 100),
                ],
              ),
            ),

            // Bottom action buttons
            Container(
              padding: EdgeInsets.fromLTRB(
                  20, 14, 20,
                  14 + MediaQuery.of(context).padding.bottom),
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border(
                  top: BorderSide(color: AppColors.border),
                ),
              ),
              child: Row(
                children: [
                  // Clear All button
                  Expanded(
                    child: _ClearButton(
                      onTap: _clearAllFilters,
                      hasFilters: _activeCount > 0,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Apply button
                  Expanded(
                    flex: 2,
                    child: _ApplyButton(
                      onTap: _applyFilters,
                      activeFilters: _activeCount,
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

  Widget _buildRatingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'STAR RATING',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Rating chips with star icons
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _ratingOptions.map((rating) {
            final isSelected = _selectedRatings.contains(rating);
            return GestureDetector(
              onTap: () => _toggleRating(rating),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...List.generate(
                      rating,
                      (index) => Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: isSelected ? Colors.white : Colors.amber[700],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$rating Star${rating > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPropertyTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'PROPERTY TYPE',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _propertyTypeOptions.map((type) {
            final isSelected = _selectedPropertyTypes.contains(type);
            return _ModernChip(
              label: type,
              isSelected: isSelected,
              onTap: () => _togglePropertyType(type),
              icon: _getPropertyTypeIcon(type),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAmenitiesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'AMENITIES',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _amenityOptions.map((amenity) {
            final isSelected = _selectedAmenities.contains(amenity);
            return _ModernChip(
              label: amenity,
              isSelected: isSelected,
              onTap: () => _toggleAmenity(amenity),
              icon: _getAmenityIcon(amenity),
            );
          }).toList(),
        ),
      ],
    );
  }

  IconData _getPropertyTypeIcon(String type) {
    switch (type) {
      case 'Business Hotel':
        return Icons.business_center_rounded;
      case 'Boutique Hotel':
        return Icons.style_rounded;
      case 'Resort':
        return Icons.beach_access_rounded;
      case 'Residency':
        return Icons.home_rounded;
      case 'Guest House':
        return Icons.holiday_village_rounded;
      default:
        return Icons.hotel_rounded;
    }
  }

  IconData _getAmenityIcon(String amenity) {
    switch (amenity) {
      case 'Free Parking':
        return Icons.local_parking_rounded;
      case '24-hour Front Desk':
        return Icons.desk_rounded;
      case 'Air Conditioning':
        return Icons.ac_unit_rounded;
      case 'Free Wi-Fi':
        return Icons.wifi_rounded;
      default:
        return Icons.check_circle_outline_rounded;
    }
  }
}

// Modern chip widget with icon support
class _ModernChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData icon;

  const _ModernChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textDark,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.check_circle_rounded,
                size: 14,
                color: Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Clear All button
class _ClearButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool hasFilters;
  const _ClearButton({required this.onTap, required this.hasFilters});

  @override
  State<_ClearButton> createState() => _ClearButtonState();
}

class _ClearButtonState extends State<_ClearButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        height: 52,
        decoration: BoxDecoration(
          color: _pressed
              ? AppColors.border
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: widget.hasFilters ? AppColors.primary : AppColors.border,
            width: widget.hasFilters ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.clear_all_rounded,
              size: 18,
              color: widget.hasFilters ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              'Clear All',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: widget.hasFilters ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Apply button
class _ApplyButton extends StatefulWidget {
  final VoidCallback onTap;
  final int activeFilters;
  const _ApplyButton({required this.onTap, required this.activeFilters});

  @override
  State<_ApplyButton> createState() => _ApplyButtonState();
}

class _ApplyButtonState extends State<_ApplyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        height: 52,
        decoration: BoxDecoration(
          color: _pressed
              ? AppColors.primary.withOpacity(0.85)
              : AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _pressed
              ? []
              : [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Center(
          child: Text(
            widget.activeFilters > 0
                ? 'APPLY ${widget.activeFilters} FILTER${widget.activeFilters > 1 ? 'S' : ''}'
                : 'SHOW ALL HOTELS',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }
}