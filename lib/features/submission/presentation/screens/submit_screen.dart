import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/state/auth_provider.dart';
import '../../../feed/data/models/item_model.dart';
import '../../../map/data/repositories/location_repository.dart';
import '../../../map/data/map_location.dart';
import '../../../map/presentation/widgets/leaflet_map_view.dart';
import '../state/submission_provider.dart';

class SubmitScreen extends StatelessWidget {
  final bool? isLostItem;
  final ItemModel? existingItem;
  const SubmitScreen({super.key, this.isLostItem, this.existingItem});

  @override
  Widget build(BuildContext context) {
    return SubmissionWizardScreen(
      isLostItem: isLostItem ?? (existingItem?.type != ItemType.found),
      existingItem: existingItem,
    );
  }
}

class SubmissionWizardScreen extends ConsumerStatefulWidget {
  final bool isLostItem; // Determines if this is a "Lost" or "Found" report
  final ItemModel? existingItem;

  const SubmissionWizardScreen({
    super.key,
    required this.isLostItem,
    this.existingItem,
  });

  @override
  ConsumerState<SubmissionWizardScreen> createState() =>
      _SubmissionWizardScreenState();
}

class _SubmissionWizardScreenState
    extends ConsumerState<SubmissionWizardScreen> {
  // Design System Colors
  static const Color primaryIndigo = AppColors.primary;
  static const Color offWhite = AppColors.background;

  late bool _isLostItem;
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 3;
  static const int _maxPhotoBytes = 10 * 1024 * 1024;
  static const _supportedPhotoExtensions = {'jpg', 'jpeg', 'png'};

  // Form Data
  final ImagePicker _imagePicker = ImagePicker();
  String? _imagePath;
  String? _imageFileName;
  Uint8List? _imageBytes;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _additionalDetailsController =
      TextEditingController();
  final TextEditingController _locationController = TextEditingController(
    text: 'Richwell Colleges, Inc. (Campus Landmark)',
  );
  DateTime _dateLost = DateTime.now();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _gmailController = TextEditingController();
  final TextEditingController _studentIdNameController =
      TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  double _pinnedLatitude = CampusLocation.pinLatitude;
  double _pinnedLongitude = CampusLocation.pinLongitude;
  String _selectedCategory = 'Electronics';
  String? _studentIdPath;
  Uint8List? _studentIdBytes;
  String? _studentIdFileName;
  final List<String> _categories = [
    'Electronics',
    'Pets',
    'Keys',
    'Wallet',
    'Bags',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _isLostItem = widget.isLostItem;
    final user = ref.read(authProvider).user;
    if (user != null) {
      _fullNameController.text = user.name;
      _gmailController.text = user.email;
      _studentIdNameController.text = user.studentId ?? '';
    }
    final existing = widget.existingItem;
    if (existing != null) {
      _titleController.text = existing.title;
      _descController.text = existing.description;
      _additionalDetailsController.text = existing.additionalDetails;
      _locationController.text = existing.locationName;
      _pinnedLatitude = existing.latitude;
      _pinnedLongitude = existing.longitude;
      _dateLost = existing.dateLost ?? existing.reportedAt;
      if (_categories.contains(existing.category)) {
        _selectedCategory = existing.category;
      }
    }
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    } else {
      _submitReport();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _openImagePicker() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from library'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    await _pickImage(source);
  }

  Future<void> _pickImage(ImageSource source) async {
    HapticFeedback.selectionClick();
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (image == null || !mounted) return;

      final extension = image.name.split('.').last.toLowerCase();
      if (!_supportedPhotoExtensions.contains(extension)) {
        _showImagePickerError('Choose a JPG or PNG image.');
        return;
      }

      final bytes = await image.readAsBytes();
      if (!mounted) return;
      if (bytes.lengthInBytes > _maxPhotoBytes) {
        _showImagePickerError('The selected photo must be 10 MB or smaller.');
        return;
      }
      setState(() {
        _imagePath = image.path;
        _imageFileName = image.name;
        _imageBytes = bytes;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      _showImagePickerError(error.message ?? error.code);
    } on Exception catch (error) {
      if (!mounted) return;
      _showImagePickerError(error.toString());
    }
  }

  void _showImagePickerError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Could not select photo: $message'),
          backgroundColor: AppColors.lost,
        ),
      );
  }

  void _showDetailsError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.lost),
      );
  }

  Future<void> _pickStudentId() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from library'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1800,
        maxHeight: 1800,
      );
      if (image == null || !mounted) return;
      final bytes = await image.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        _showDetailsError('Student ID must be 5 MB or smaller.');
        return;
      }
      setState(() {
        _studentIdPath = image.path;
        _studentIdBytes = bytes;
        _studentIdFileName = image.name;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      _showDetailsError(error.toString());
    }
  }

  Future<void> _submitReport() async {
    if (ref.read(submissionProvider).isSubmitting) return;
    HapticFeedback.mediumImpact();

    await ref
        .read(submissionProvider.notifier)
        .submitReport(
          title: _titleController.text.isNotEmpty
              ? _titleController.text
              : 'Unlabeled Item',
          description: _descController.text,
          category: _selectedCategory,
          isLost: _isLostItem,
          location: _locationController.text,
          imagePath: _imagePath,
          itemImageBytes: _imageBytes,
          itemImageFileName: _imageFileName,
          fullName: _fullNameController.text.trim(),
          gmailAddress: _gmailController.text.trim(),
          studentIdName: _studentIdNameController.text.trim(),
          studentIdPath: _studentIdPath,
          studentIdBytes: _studentIdBytes,
          studentIdFileName: _studentIdFileName,
          latitude: _pinnedLatitude,
          longitude: _pinnedLongitude,
          dateLost: _dateLost,
          additionalDetails: _additionalDetailsController.text.trim(),
          existingItemId: widget.existingItem?.id,
        );

    if (mounted) {
      final submissionState = ref.read(submissionProvider);
      if (submissionState.error != null || !submissionState.isSuccess) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                submissionState.error ?? 'The report could not be submitted.',
              ),
              backgroundColor: AppColors.lost,
            ),
          );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingItem != null
                ? 'Your revised report has been resubmitted for verification.'
                : 'Your lost item report has been submitted successfully. It is currently awaiting administrator verification.',
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _additionalDetailsController.dispose();
    _locationController.dispose();
    _fullNameController.dispose();
    _gmailController.dispose();
    _studentIdNameController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: offWhite,
      appBar: AppBar(
        backgroundColor: offWhite,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isLostItem ? 'Report Lost Item' : 'Report Found Item',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (MediaQuery.sizeOf(context).width < 380)
            IconButton(
              tooltip: _isLostItem ? 'Switch to Found' : 'Switch to Lost',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: _toggleReportType,
            )
          else
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: Text(_isLostItem ? 'Switch to Found' : 'Switch to Lost'),
              onPressed: _toggleReportType,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: SizedBox(
            height: 3,
            child: LinearProgressIndicator(
              value: (_currentStep + 1) / _totalSteps,
              backgroundColor: AppColors.primaryLight,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // Disable swipe to force button use
                children: [
                  _buildStep1Photo(),
                  _buildStep2Details(),
                  _buildStep3Location(),
                ],
              ),
            ),
            _buildBottomControls(),
          ],
        ),
      ),
    );
  }

  // --- WIZARD STEPS ---

  void _toggleReportType() {
    setState(() => _isLostItem = !_isLostItem);
  }

  Widget _buildStep1Photo() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 380 ? 16.0 : 28.0;
        final panelHeight = (constraints.maxHeight - 278)
            .clamp(220.0, 368.0)
            .toDouble();

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            20,
            horizontalPadding,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPhotoHeading(),
              const SizedBox(height: 18),
              SizedBox(height: panelHeight, child: _buildPhotoDropZone()),
              const SizedBox(height: 16),
              _buildPhotoTip(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPhotoHeading() {
    return Row(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.camera_alt_rounded,
            size: 30,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add a Photo',
                style: TextStyle(
                  color: AppColors.deepNavy,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'A clear photo is the fastest way to identify the item on campus.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoDropZone() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: _openImagePicker,
        borderRadius: BorderRadius.circular(22),
        child: CustomPaint(
          foregroundPainter: _DashedRoundedBorderPainter(
            color: AppColors.primary.withValues(alpha: 0.6),
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.48),
              borderRadius: BorderRadius.circular(22),
            ),
            child: _imageBytes == null
                ? _buildPhotoPlaceholder()
                : _buildPhotoPreview(),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoPreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(_imageBytes!, fit: BoxFit.cover),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.deepNavy.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Photo selected · Tap to change',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoPlaceholder() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 280;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0.0, constraints.maxHeight - 20).toDouble(),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _photoIllustration(compact ? 76 : 112),
                SizedBox(height: compact ? 8 : 14),
                Text(
                  'Tap to take or upload a photo',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.deepNavy,
                    fontSize: compact ? 16 : 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Supported formats: JPG, PNG  •  Max size: 10 MB',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: compact ? 10 : 18),
                Row(
                  children: [
                    _buildMediaOption(
                      Icons.camera_alt_rounded,
                      'Camera',
                      ImageSource.camera,
                      isPrimary: true,
                    ),
                    const SizedBox(width: 12),
                    _buildMediaOption(
                      Icons.photo_library_rounded,
                      'Gallery',
                      ImageSource.gallery,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _photoIllustration(double size) {
    return SizedBox(
      width: size * 1.55,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 1.55,
            height: size * 0.68,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(size),
            ),
          ),
          Positioned(
            right: size * 0.03,
            top: size * 0.12,
            child: Transform.rotate(
              angle: 0.16,
              child: Container(
                width: size * 0.55,
                height: size * 0.65,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryLight, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A171D3C),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.image_rounded,
                  color: AppColors.primary,
                  size: 34,
                ),
              ),
            ),
          ),
          Positioned(
            left: size * 0.06,
            bottom: size * 0.04,
            child: Transform.rotate(
              angle: -0.12,
              child: Container(
                width: size * 0.86,
                height: size * 0.62,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x332D247B),
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: size * 0.46,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaOption(
    IconData icon,
    String label,
    ImageSource source, {
    bool isPrimary = false,
  }) {
    return Expanded(
      child: isPrimary
          ? ElevatedButton.icon(
              onPressed: () => _pickImage(source),
              icon: Icon(icon, size: 20),
              label: Text(label),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            )
          : OutlinedButton.icon(
              onPressed: () => _pickImage(source),
              icon: Icon(icon, size: 20),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
    );
  }

  Widget _buildPhotoTip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_rounded, color: AppColors.primary, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tip: Make sure the photo is clear and shows the item clearly.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Details() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 380 ? 16.0 : 24.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            12,
            horizontalPadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 5,
                    height: 54,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF9A3C),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Item Details',
                          style: TextStyle(
                            color: AppColors.deepNavy,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.7,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Help us find your lost item by providing some details below.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildDetailsTextField(
                controller: _titleController,
                label: 'Item Name',
                hint: 'e.g., Blue iPhone 13',
                icon: Icons.inventory_2_outlined,
              ),
              const SizedBox(height: 14),
              _buildDetailsTextField(
                controller: _fullNameController,
                label: 'Full Name',
                hint: 'Enter your full name',
                icon: Icons.person_rounded,
              ),
              const SizedBox(height: 14),
              _buildDetailsTextField(
                controller: _gmailController,
                label: 'Gmail Address',
                hint: 'example@gmail.com',
                icon: Icons.mail_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 18),
              _buildIdentitySection(),
              const SizedBox(height: 18),
              _buildCategorySection(),
              const SizedBox(height: 18),
              _buildAdditionalDetails(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailsTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 21, color: AppColors.primary),
            const SizedBox(width: 9),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        const Text(
          'Date Lost / Found',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _dateLost,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (picked != null && mounted) {
              setState(() => _dateLost = picked);
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  DateFormat.yMMMd().format(_dateLost),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Additional Details (Optional)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _additionalDetailsController,
          maxLines: 2,
          maxLength: 500,
          decoration: InputDecoration(
            hintText: 'Distinguishing marks, serial number, or handover notes...',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.6,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIdentitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.verified_user_rounded, color: AppColors.primary),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Your Identity',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Provide a valid student ID and name for verification.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _pickStudentId,
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              foregroundPainter: _DashedRoundedBorderPainter(
                color: AppColors.primary.withValues(alpha: 0.55),
              ),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 118),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 88,
                      height: 78,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _studentIdBytes == null
                          ? const Icon(
                              Icons.badge_rounded,
                              size: 52,
                              color: AppColors.primary,
                            )
                          : Image.memory(_studentIdBytes!, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _studentIdBytes == null
                                ? 'Upload Student ID'
                                : 'Student ID selected',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _studentIdBytes == null
                                ? 'Tap to upload an image\n(JPG, PNG • Max 5MB)'
                                : 'Tap to change image',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_studentIdBytes != null)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildDetailsTextField(
          controller: _studentIdNameController,
          label: 'Student ID Name',
          hint: 'Name shown on your student ID',
          icon: Icons.contact_mail_outlined,
        ),
      ],
    );
  }

  Widget _buildCategorySection() {
    final categoryIcons = <String, IconData>{
      'Electronics': Icons.checkroom_rounded,
      'Pets': Icons.pets_rounded,
      'Keys': Icons.vpn_key_rounded,
      'Wallet': Icons.account_balance_wallet_rounded,
      'Bags': Icons.shopping_bag_rounded,
      'Other': Icons.more_horiz_rounded,
    };
    final categoryIconOverrides = <String, IconData>{
      'Electronics': Icons.phone_android_rounded,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.sell_rounded, color: AppColors.primary),
            SizedBox(width: 9),
            Text(
              'Category',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final gap = 8.0;
            final width = (constraints.maxWidth - gap * 2) / 3;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;
                final icon =
                    categoryIconOverrides[category] ??
                    categoryIcons[category] ??
                    Icons.category_rounded;
                return SizedBox(
                  width: width,
                  child: ChoiceChip(
                    labelPadding: EdgeInsets.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    avatar: Icon(
                      isSelected ? Icons.check_rounded : icon,
                      size: 20,
                      color: isSelected ? Colors.white : AppColors.primary,
                    ),
                    label: Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.deepNavy,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedCategory = category);
                      }
                    },
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.primaryLight,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAdditionalDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.description_rounded, color: AppColors.primary),
            SizedBox(width: 9),
            Text(
              'Additional Details (Optional)',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _descController,
          maxLines: 4,
          maxLength: 500,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Tell us more about your item...',
            filled: true,
            fillColor: Colors.white,
            counterText: '${_descController.text.length}/500',
            contentPadding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        const Text(
          'Date Lost / Found',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _dateLost,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (picked != null && mounted) {
              setState(() => _dateLost = picked);
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  DateFormat.yMMMd().format(_dateLost),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Additional Details (Optional)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _additionalDetailsController,
          maxLines: 2,
          maxLength: 500,
          decoration: InputDecoration(
            hintText: 'Distinguishing marks, serial number, or handover notes...',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.6,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _updatePinnedLocation(LocationCoordinates location) {
    setState(() {
      _pinnedLatitude = location.latitude;
      _pinnedLongitude = location.longitude;
      _locationController.text = 'Selected map location';
    });
  }

  Widget _buildStep3Location() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isLostItem ? 'Where did you lose it?' : 'Where did you find it?',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap the map to pin the exact location where the item was lost or found.',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 340,
              child: LeafletMapView(
                items: const [],
                currentLocation: null,
                onCurrentLocationRequested: () {},
                onFullscreenChanged: (_) {},
                onItemSelected: (_) {},
                pinSelectionEnabled: true,
                selectedPin: LocationCoordinates(
                  latitude: _pinnedLatitude,
                  longitude: _pinnedLongitude,
                ),
                onPinSelected: (location) {
                  HapticFeedback.selectionClick();
                  _updatePinnedLocation(location);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_pinnedLatitude.toStringAsFixed(6)}, '
                    '${_pinnedLongitude.toStringAsFixed(6)}',
                    style: const TextStyle(
                      color: AppColors.deepNavy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _pinnedLatitude = CampusLocation.pinLatitude;
                _pinnedLongitude = CampusLocation.pinLongitude;
                _locationController.text =
                    'Richwell Colleges, Inc. (Campus Landmark)';
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Pinned to Richwell Colleges Campus'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.my_location, color: primaryIndigo),
            label: const Text('Use Campus Location'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _locationController,
            decoration: InputDecoration(
              labelText: 'Location Name',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- NAVIGATION CONTROLS ---

  Widget _buildBottomControls() {
    final isSubmitting = ref.watch(submissionProvider).isSubmitting;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          OutlinedButton.icon(
            onPressed: isSubmitting ? null : _prevStep,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(112, 52),
              side: const BorderSide(color: AppColors.primary),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: Text(_currentStep == 0 ? 'Back' : 'Back'),
          ),
          Flexible(
            child: ElevatedButton(
              onPressed: isSubmitting ? null : _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(156, 52),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            _currentStep == _totalSteps - 1
                                ? 'Submit Report'
                                : 'Next',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 20),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 1.5;
    final border = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(strokeWidth / 2),
      const Radius.circular(22),
    );
    final path = Path()..addRRect(border);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + 8, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 6;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}
