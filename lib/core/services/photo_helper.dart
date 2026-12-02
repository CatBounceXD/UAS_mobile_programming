import 'dart:convert';

import 'package:image_picker/image_picker.dart';

class PhotoHelper {
  final ImagePicker _picker;

  PhotoHelper({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  Future<String?> pickCompressedBase64({
    ImageSource source = ImageSource.gallery,
    double maxWidth = 480,
    double maxHeight = 640,
    int imageQuality = 45,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
    );
    if (picked == null) {
      return null;
    }
    final bytes = await picked.readAsBytes();
    return base64Encode(bytes);
  }
}