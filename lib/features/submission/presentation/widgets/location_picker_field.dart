import 'package:flutter/material.dart';

import '../../../../shared/widgets/custom_text_field.dart';

class LocationPickerField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onLocationSelected;

  const LocationPickerField({
    super.key,
    required this.controller,
    required this.onLocationSelected,
  });

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      controller: controller,
      label: 'Location',
      hint: 'e.g. 5th Avenue Library',
      suffixIcon: IconButton(
        icon: const Icon(Icons.my_location),
        onPressed: () {
          onLocationSelected('Current GPS Location');
        },
      ),
      validator: (v) => v == null || v.isEmpty ? 'Location is required' : null,
    );
  }
}
