import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/api_controller.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class PreCheckinPage extends StatefulWidget {
  /// Raw reservation map from the API (same shape used by ReservationsPage).
  final Map<String, dynamic> booking;

  const PreCheckinPage({super.key, required this.booking});

  @override
  State<PreCheckinPage> createState() => _PreCheckinPageState();
}

class _PreCheckinPageState extends State<PreCheckinPage>
    with SingleTickerProviderStateMixin {
  final ApiController _api = Get.find();
  final ImagePicker _picker = ImagePicker();

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  // ── Form state ──────────────────────────────────────────────────────────────
  String? _selectedIdType;
  final _idNumberCtrl  = TextEditingController();
  final _addressCtrl   = TextEditingController();
  final _cityCtrl      = TextEditingController();
  final _stateCtrl     = TextEditingController();
  final _countryCtrl   = TextEditingController();
  final _zipCtrl       = TextEditingController();
  File? _idDocument;
  bool _isLoading = false;

  static const _idTypes = [
    {'value': 'passport',        'label': 'Passport'},
    {'value': 'drivers_license', 'label': "Driver's License"},
    {'value': 'national_id',     'label': 'National ID'},
    {'value': 'others',          'label': 'Other'},
  ];

  // ── Convenience getters ─────────────────────────────────────────────────────
  String get _bookingCode =>
      widget.booking['bookingCode']?.toString() ?? '';

  String get _guestName {
    final primaryGuest =
        widget.booking['primaryGuest'] as Map<String, dynamic>?;
    final guestName = _fullNameFromGuest(primaryGuest);
    if (guestName.isNotEmpty) return guestName;

    final reservationGuests = widget.booking['reservationGuests'] as List?;
    final reservationGuestName = _firstGuestNameFromList(reservationGuests);
    if (reservationGuestName.isNotEmpty) return reservationGuestName;

    final guests = widget.booking['guests'] as List?;
    final guestListName = _firstGuestNameFromList(guests);
    if (guestListName.isNotEmpty) return guestListName;

    return widget.booking['primaryGuestName']?.toString().trim() ??
        widget.booking['guestName']?.toString().trim() ??
        widget.booking['bookingUserName']?.toString().trim() ??
        '—';
  }

  String get _guestPhone {
    final primaryGuest =
        widget.booking['primaryGuest'] as Map<String, dynamic>?;
    final phone = primaryGuest?['phoneNumber']?.toString().trim() ??
        primaryGuest?['phone']?.toString().trim();
    if (phone != null && phone.isNotEmpty) return phone;
    return widget.booking['bookingUserPhone']?.toString().trim() ?? '—';
  }

  String get _guestEmail {
    final primaryGuest =
        widget.booking['primaryGuest'] as Map<String, dynamic>?;
    final email = primaryGuest?['email']?.toString().trim();
    if (email != null && email.isNotEmpty) return email;
    return widget.booking['bookingUserEmail']?.toString().trim() ?? '—';
  }

  String _fullNameFromGuest(Map<String, dynamic>? guest) {
    if (guest == null) return '';
    final firstName = guest['firstName']?.toString().trim() ?? '';
    final lastName = guest['lastName']?.toString().trim() ?? '';
    final fullName = '$firstName $lastName'.trim();
    if (fullName.isNotEmpty) return fullName;
    return guest['name']?.toString().trim() ?? guest['fullName']?.toString().trim() ?? '';
  }

  String _firstGuestNameFromList(List? guests) {
    if (guests == null || guests.isEmpty) return '';
    final first = guests.first;
    if (first is Map<String, dynamic>) {
      return _fullNameFromGuest(first);
    }
    return first?.toString().trim() ?? '';
  }

  int get _adults {
    final guests = widget.booking['reservationGuests'] as List?;
    if (guests != null) return guests.length;
    return widget.booking['numberOfAdults'] as int? ?? 1;
  }

  int get _children =>
      widget.booking['numberOfChildren'] as int? ?? 0;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _idNumberCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    _zipCtrl.dispose();
    super.dispose();
  }

  // ── Document picker ─────────────────────────────────────────────────────────
  Future<void> _pickDocument() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null) setState(() => _idDocument = File(image.path));
    } catch (e) {
      _snack('Failed to pick image: $e', isError: true);
    }
  }

  // ── Validation ──────────────────────────────────────────────────────────────
  bool _validate() {
    if (_selectedIdType == null) {
      _snack('Please select an ID type', isError: true);
      return false;
    }
    if (_idNumberCtrl.text.trim().isEmpty) {
      _snack('Please enter your ID number', isError: true);
      return false;
    }
    if (_addressCtrl.text.trim().isEmpty) {
      _snack('Please enter your address', isError: true);
      return false;
    }
    if (_cityCtrl.text.trim().isEmpty) {
      _snack('Please enter your city', isError: true);
      return false;
    }
    if (_stateCtrl.text.trim().isEmpty) {
      _snack('Please enter your state / province', isError: true);
      return false;
    }
    if (_countryCtrl.text.trim().isEmpty) {
      _snack('Please enter your country', isError: true);
      return false;
    }
    if (_zipCtrl.text.trim().isEmpty) {
      _snack('Please enter your zip / postal code', isError: true);
      return false;
    }
    if (_idDocument == null) {
      _snack('Please upload your identity document', isError: true);
      return false;
    }
    return true;
  }

  // ── Submit ──────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_validate()) return;
    setState(() => _isLoading = true);

    try {
      final imageBytes   = await _idDocument!.readAsBytes();
      final encodedImage = base64Encode(imageBytes);

      // The new_project API expects Map<String, Map<String,dynamic>>
      // where the outer key is the guest identifier.
      final guestDocument = <String, Map<String, dynamic>>{
        'primaryGuest': {
          'address':               _addressCtrl.text.trim(),
          'city':                  _cityCtrl.text.trim(),
          'state':                 _stateCtrl.text.trim(),
          'country':               _countryCtrl.text.trim(),
          'zipCode':               _zipCtrl.text.trim(),
          'userIdentityCardType':  _selectedIdType,
          'identityCardNumber':    _idNumberCtrl.text.trim(),
          'identityCardImage':     encodedImage,
        },
      };

      final result = await _api.checkInReservation(_bookingCode, guestDocument);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        _showSuccessDialog();
      } else {
        _snack(
          result['message']?.toString() ?? 'Failed to complete check-in',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Check-in failed: $e', isError: true);
    }
  }

  // ── Success dialog ──────────────────────────────────────────────────────────
  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFECFDF5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Color(0xFF059669),
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Check-in Complete!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your check-in for booking $_bookingCode has been\ncompleted successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    // pop PreCheckinPage and signal success
                    Navigator.pop(context, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Snackbar helper ─────────────────────────────────────────────────────────
  void _snack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: const TextStyle(fontWeight: FontWeight.w500)),
        backgroundColor:
            isError ? const Color(0xFFDC2626) : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(seconds: isError ? 3 : 2),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  child: Column(
                    children: [
                      _buildGuestCard(),
                      const SizedBox(height: 14),
                      _buildIdentityCard(),
                      const SizedBox(height: 20),
                      _buildSubmitButton(),
                      const SizedBox(height: 12),
                      _buildSecurityNote(),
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

  // ─── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Decorative circles
          Positioned(
            top: -20,
            right: -20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            right: 60,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Back button
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Status pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4ADE80),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Pre Check-in',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Booking $_bookingCode',
                style: const TextStyle(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Complete your identity verification to check in',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.75),
                ),
              ),
              const SizedBox(height: 18),
              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: LinearProgressIndicator(
                  value: 0.6,
                  minHeight: 4,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Guest Info Card ────────────────────────────────────────────────────────

  Widget _buildGuestCard() {
    return _SectionCard(
      icon: Icons.person_outline_rounded,
      title: 'Guest information',
      primaryColor: AppColors.primary,
      child: Column(
        children: [
          _infoRow(Icons.person_rounded, 'Name', _guestName),
          const SizedBox(height: 12),
          _infoRow(Icons.phone_outlined, 'Phone', _guestPhone),
          const SizedBox(height: 12),
          _infoRow(Icons.email_outlined, 'Email', _guestEmail),
          const SizedBox(height: 12),
          // Guests pills
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    Icon(Icons.groups_rounded, size: 16, color: Colors.grey[500]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GUESTS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[500],
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _GuestPill(label: '$_adults Adults',   color: AppColors.primary),
                        _GuestPill(label: '$_children Children', color: AppColors.primary),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: Colors.grey[500]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[500],
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Identity Verification Card ─────────────────────────────────────────────

  Widget _buildIdentityCard() {
    return _SectionCard(
      icon: Icons.badge_outlined,
      title: 'Identity verification',
      primaryColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── ID type chips ──────────────────────────────────────────────────
          const _FieldLabel(text: 'ID type'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _idTypes.map((t) {
              final isSelected = _selectedIdType == t['value'];
              return GestureDetector(
                onTap: () => setState(() => _selectedIdType = t['value']),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withOpacity(0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Text(
                    t['label']!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : Colors.grey[600],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          // ── ID number ──────────────────────────────────────────────────────
          const _FieldLabel(text: 'ID number'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: _idNumberCtrl,
            hintText: 'Enter your ID number',
            icon: Icons.tag_rounded,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            primaryColor: AppColors.primary,
          ),

          const _SectionDivider(),

          // ── Address ────────────────────────────────────────────────────────
          const _FieldLabel(text: 'Address'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: _addressCtrl,
            hintText: 'Street address',
            icon: Icons.home_outlined,
            primaryColor: AppColors.primary,
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel(text: 'City'),
                    const SizedBox(height: 8),
                    _StyledTextField(
                      controller: _cityCtrl,
                      hintText: 'City',
                      icon: Icons.location_city_outlined,
                      primaryColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel(text: 'State'),
                    const SizedBox(height: 8),
                    _StyledTextField(
                      controller: _stateCtrl,
                      hintText: 'State',
                      icon: Icons.map_outlined,
                      primaryColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel(text: 'Country'),
                    const SizedBox(height: 8),
                    _StyledTextField(
                      controller: _countryCtrl,
                      hintText: 'Country',
                      icon: Icons.public_rounded,
                      primaryColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel(text: 'Zip code'),
                    const SizedBox(height: 8),
                    _StyledTextField(
                      controller: _zipCtrl,
                      hintText: 'Zip / Postal',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.number,
                      primaryColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const _SectionDivider(),

          // ── Document upload ────────────────────────────────────────────────
          const _FieldLabel(text: 'Document upload'),
          const SizedBox(height: 8),
          _buildUploadArea(),
        ],
      ),
    );
  }

  Widget _buildUploadArea() {
    return GestureDetector(
      onTap: _pickDocument,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 170,
        decoration: BoxDecoration(
          color: _idDocument != null
              ? Colors.transparent
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _idDocument != null
                ? AppColors.primary.withOpacity(0.35)
                : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
        ),
        child: _idDocument != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.file(
                      _idDocument!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => setState(() => _idDocument = null),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.cloud_upload_outlined,
                        size: 24, color: AppColors.primary),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Tap to upload document',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text('Clear photo of your ID',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[500])),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      _FormatChip(label: 'JPG'),
                      SizedBox(width: 6),
                      _FormatChip(label: 'PNG'),
                      SizedBox(width: 6),
                      _FormatChip(label: 'Max 10 MB'),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  // ─── Submit + Security ──────────────────────────────────────────────────────

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          disabledBackgroundColor: Colors.grey.shade300,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Complete Check-in',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSecurityNote() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded,
              size: 16, color: Color(0xFF059669)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Your data is encrypted and used only for identity verification.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.green[800],
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Shared sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  final Color primaryColor;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: primaryColor, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Color primaryColor;

  const _StyledTextField({
    required this.controller,
    required this.hintText,
    required this.icon,
    required this.primaryColor,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
      cursorColor: primaryColor,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle:
            const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        prefixIcon: Icon(icon, size: 18, color: primaryColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF0F172A),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Divider(height: 1, color: Color(0xFFE2E8F0)),
    );
  }
}

class _GuestPill extends StatelessWidget {
  final String label;
  final Color color;
  const _GuestPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FormatChip extends StatelessWidget {
  final String label;
  const _FormatChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }
}
