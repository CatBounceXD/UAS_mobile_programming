import 'dart:convert';

import 'package:image_picker/image_picker.dart';

class PhotoHelper {
  final ImagePicker _picker;

  PhotoHelper({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  Future<String?> pickCompressedBase64({
    ImageSource source = ImageSource.gallery,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 600,
      maxHeight: 800,
      imageQuality: 55,
    );
    if (picked == null) {
      return null;
    }
    final bytes = await picked.readAsBytes();
    return base64Encode(bytes);
  }
}
