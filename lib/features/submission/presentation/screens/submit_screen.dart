import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../map/data/map_location.dart';
import '../state/submission_provider.dart';

class SubmitScreen extends StatelessWidget {
  final bool? isLostItem;
  const SubmitScreen({super.key, this.isLostItem});

  @override
  Widget build(BuildContext context) {
    return SubmissionWizardScreen(isLostItem: isLostItem ?? true);
  }
}

class SubmissionWizardScreen extends ConsumerStatefulWidget {
  final bool isLostItem; // Determines if this is a "Lost" or "Found" report

  const SubmissionWizardScreen({super.key, required this.isLostItem});

  @override
  ConsumerState<SubmissionWizardScreen> createState() =>
      _SubmissionWizardScreenState();
}

class _SubmissionWizardScreenState
    extends ConsumerState<SubmissionWizardScreen> {
  // Design System Colors
  static const Color primaryIndigo = AppColors.primary;
  static const Color offWhite = AppColors.background;
  static const Color lostRed = AppColors.lost;
  static const Color foundGreen = AppColors.found;

  late bool _isLostItem;
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 3;
  static const int _maxPhotoBytes = 10 * 1024 * 1024;
  static const _supportedPhotoExtensions = {'jpg', 'jpeg', 'png'};

  // Form Data
  final ImagePicker _imagePicker = ImagePicker();
  String? _imagePath;
  Uint8List? _imageBytes;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _locationController = TextEditingController(
    text: 'Richwell Colleges, Inc. (Campus Landmark)',
  );
  Offset _pinnedMapPosition = const Offset(0.5, 0.5);
  double _pinnedLatitude = CampusLocation.pinLatitude;
  double _pinnedLongitude = CampusLocation.pinLongitude;
  String _selectedCategory = 'Electronics';
  final List<String> _categories = [
    'Electronics',
    'Pets',
    'Keys',
    'Wallet',
    'Bags',
    'Other',
  ];

  Color get _themeColor => _isLostItem ? lostRed : foundGreen;

  @override
  void initState() {
    super.initState();
    _isLostItem = widget.isLostItem;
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
        const SnackBar(
          content: Text(
            'Demo flow finished. Reports are not saved and nearby alerts are not sent in this build.',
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
    _locationController.dispose();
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Item Details',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: 'What is it?',
              hintText: 'e.g., Blue iPhone 13, Casio Calculator',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text('Category', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: _categories.map((category) {
              final isSelected = _selectedCategory == category;
              return ChoiceChip(
                label: Text(category),
                selected: isSelected,
                selectedColor: primaryIndigo.withValues(alpha: 0.1),
                labelStyle: TextStyle(
                  color: isSelected ? primaryIndigo : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  if (selected) setState(() => _selectedCategory = category);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _descController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Additional Details (Optional)',
              hintText: _isLostItem
                  ? 'Where did you last see it? Any unique marks?'
                  : 'Leave out one identifying detail so the owner can verify it later.',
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

  void _updatePinnedLocation(Offset localPosition, Size size) {
    final x = (localPosition.dx / size.width).clamp(0.0, 1.0).toDouble();
    final y = (localPosition.dy / size.height).clamp(0.0, 1.0).toDouble();
    final latitude =
        CampusLocation.campusImageNorth -
        y * (CampusLocation.campusImageNorth - CampusLocation.campusImageSouth);
    final longitude =
        CampusLocation.campusImageWest +
        x * (CampusLocation.campusImageEast - CampusLocation.campusImageWest);

    String label;
    if (x < 0.35 && y < 0.38) {
      label = 'Richwell Colleges - Main Entrance';
    } else if (x > 0.65 && y < 0.4) {
      label = 'Richwell Colleges - Academic Wing';
    } else if (x < 0.45 && y > 0.55) {
      label = 'Richwell Colleges - Courtyard';
    } else if (x > 0.6 && y > 0.52) {
      label = 'Richwell Colleges - Gymnasium / Green Roof';
    } else {
      label = 'Richwell Colleges - Central Courtyard';
    }

    setState(() {
      _pinnedMapPosition = Offset(x, y);
      _pinnedLatitude = latitude;
      _pinnedLongitude = longitude;
      _locationController.text =
          '$label (${latitude.toStringAsFixed(6)}, '
          '${longitude.toStringAsFixed(6)})';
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
            'Tap the campus image to place a pin. Coordinates are approximate.',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: CampusLocation.campusImageAspectRatio,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    onTapDown: (details) {
                      HapticFeedback.selectionClick();
                      _updatePinnedLocation(
                        details.localPosition,
                        constraints.biggest,
                      );
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/campus-map.jpg',
                          fit: BoxFit.fill,
                        ),
                        Container(color: Colors.black.withValues(alpha: 0.08)),
                        Positioned(
                          left:
                              _pinnedMapPosition.dx * constraints.maxWidth - 14,
                          top:
                              _pinnedMapPosition.dy * constraints.maxHeight -
                              34,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Pinned',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: _themeColor,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.location_on,
                                size: 30,
                                color: _themeColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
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
                    '${_pinnedLatitude.toStringAsFixed(6)}° N, '
                    '${_pinnedLongitude.toStringAsFixed(6)}° E',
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
                _pinnedMapPosition = const Offset(0.5, 0.5);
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
          OutlinedButton(
            onPressed: isSubmitting ? null : _prevStep,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(112, 48),
              side: const BorderSide(color: AppColors.primary),
              shape: const StadiumBorder(),
            ),
            child: Text(_currentStep == 0 ? 'Cancel' : 'Back'),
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
