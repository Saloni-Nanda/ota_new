import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class AmenitiesWidget extends StatelessWidget {
  final List<Map<String, dynamic>> amenities;
  final Color? primaryColor;

  const AmenitiesWidget({super.key, required this.amenities, this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.card,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'Hotel Amenities',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 16),
          ..._buildAmenityRows(amenities),
        ],
      ),
    );
  }

  Widget _buildAmenityIcon(String iconUrl, String label) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        //color: const Color(0xFFE8F0FE),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: iconUrl.toLowerCase().contains('.svg')
          ? SvgPicture.network(
              iconUrl,
              width: 24,
              height: 24,
              fit: BoxFit.contain,
              placeholderBuilder: (context) => Icon(
                Icons.image_not_supported,
                size: 24,
                color: AppColors.primary,
              ),
            )
          : Image.network(
              iconUrl,
              width: 18,
              height: 18,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.image_not_supported,
                  size: 24,
                  color: AppColors.primary,
                );
              },
            ),
    );
  }

  List<Widget> _buildAmenityRows(List<Map<String, dynamic>> amenities) {
    return amenities.map((amenity) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: Row(
          children: [
            _buildAmenityIcon(amenity['icon'], amenity['label']),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                amenity['label'],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}
