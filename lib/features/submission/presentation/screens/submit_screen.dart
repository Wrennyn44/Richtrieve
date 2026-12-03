import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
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

  // Form Data
  bool _imageSelected = false;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _locationController =
      TextEditingController(text: 'Richwell Colleges, Inc. (Campus Landmark)');
  Offset _pinnedMapPosition = const Offset(0.5, 0.55);
  String _selectedCategory = 'Electronics';
  final List<String> _categories = [
    'Electronics',
    'Pets',
    'Keys',
    'Wallet',
    'Bags',
    'Other'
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

  Future<void> _submitReport() async {
    HapticFeedback.mediumImpact();

    await ref.read(submissionProvider.notifier).submitReport(
          title: _titleController.text.isNotEmpty
              ? _titleController.text
              : 'Unlabeled Item',
          description: _descController.text,
          category: _selectedCategory,
          isLost: _isLostItem,
          location: _locationController.text,
          imagePath: _imageSelected
              ? 'assets/images/richwell_colleges_satellite.jpg'
              : null,
        );

    if (mounted) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isLostItem
              ? 'Lost report submitted successfully! Nearby alerts sent.'
              : 'Found report submitted! Thank you for helping the campus.'),
          backgroundColor: AppColors.found,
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
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Text(
              _isLostItem ? 'Report Lost Item' : 'Report Found Item',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const Spacer(),
            // Mode switcher toggle
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: _themeColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: Icon(
                _isLostItem ? Icons.swap_horiz : Icons.swap_horiz,
                size: 18,
              ),
              label: Text(_isLostItem ? 'Switch to Found' : 'Switch to Lost',
                  style: const TextStyle(fontSize: 12)),
              onPressed: () {
                setState(() => _isLostItem = !_isLostItem);
              },
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: LinearProgressIndicator(
            value: (_currentStep + 1) / _totalSteps,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(_themeColor),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics:
                    const NeverScrollableScrollPhysics(), // Disable swipe to force button use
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

  Widget _buildStep1Photo() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add a Photo',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'A clear photo is the fastest way to identify the item on campus.',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _imageSelected = !_imageSelected);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _imageSelected
                      ? Colors.grey.shade100
                      : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _imageSelected
                        ? _themeColor
                        : Colors.grey.shade300,
                    width: 2,
                  ),
                  boxShadow: _imageSelected
                      ? [
                          BoxShadow(
                            color: _themeColor.withValues(alpha: 0.15),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          )
                        ]
                      : [],
                ),
                child: _imageSelected
                    ? _buildPhotoPreview()
                    : _buildPhotoPlaceholder(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoPreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Show the campus satellite image as a "selected photo" mock
          Image.asset(
            'assets/images/richwell_colleges_satellite.jpg',
            fit: BoxFit.cover,
          ),
          // Dark overlay at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.65),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _themeColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle,
                            color: Colors.white, size: 14),
                        SizedBox(width: 6),
                        Text(
                          'Photo Selected',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Tap to change',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500),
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.add_a_photo_outlined,
            size: 36,
            color: Colors.grey.shade400,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Tap to take or upload a photo',
          style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: Colors.black87),
        ),
        const SizedBox(height: 8),
        Text(
          'Rapid submission in under 30 seconds',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildMediaOption(
                Icons.photo_camera_outlined, 'Camera'),
            const SizedBox(width: 24),
            _buildMediaOption(Icons.photo_library_outlined, 'Gallery'),
          ],
        ),
      ],
    );
  }

  Widget _buildMediaOption(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: _themeColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: _themeColor.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, color: _themeColor, size: 24),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: _themeColor,
                fontWeight: FontWeight.w600)),
      ],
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
    final x = (localPosition.dx / size.width).clamp(0.0, 1.0);
    final y = (localPosition.dy / size.height).clamp(0.0, 1.0);
    setState(() {
      _pinnedMapPosition = Offset(x, y);
    });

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

    _locationController.text = label;
  }

  Widget _buildStep3Location() {
    return Padding(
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
            'Tap the campus map to place a pin at the exact area.',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    onTapDown: (details) {
                      HapticFeedback.selectionClick();
                      _updatePinnedLocation(
                          details.localPosition, constraints.biggest);
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/richwell_colleges_satellite.jpg',
                          fit: BoxFit.cover,
                        ),
                        Container(
                          color: Colors.black.withValues(alpha: 0.2),
                        ),
                        Positioned(
                          left:
                              _pinnedMapPosition.dx * constraints.maxWidth - 14,
                          top: _pinnedMapPosition.dy * constraints.maxHeight -
                              34,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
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
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _pinnedMapPosition = const Offset(0.5, 0.55));
              _locationController.text =
                  'Richwell Colleges - Central Courtyard';
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Pinned to Richwell Colleges Campus')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.my_location, color: primaryIndigo),
            label: const Text('Use Current Location'),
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
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: _prevStep,
            child: Text(
              _currentStep == 0 ? 'Cancel' : 'Back',
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: isSubmitting ? null : _nextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: _themeColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                    _currentStep == _totalSteps - 1 ? 'Submit Report' : 'Next',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }
}
