import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class ImagePickerWidget extends StatelessWidget {
  final ValueChanged<String?> onImageSelected;

  const ImagePickerWidget({super.key, required this.onImageSelected});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // Placeholder for image picker trigger
        onImageSelected('mock_picked_image.jpg');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo selected')),
        );
      },
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border, style: BorderStyle.solid),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, size: 36, color: AppColors.primary),
            SizedBox(height: 8),
            Text('Upload Photo', style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(height: 4),
            Text('Tap to select from camera or gallery', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
