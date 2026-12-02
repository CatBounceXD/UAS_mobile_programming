import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';

class ProfilePhotoWidget extends StatelessWidget {
  final List<String> photos;
  final String fallbackName;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final BoxFit fit;

  const ProfilePhotoWidget({
    required this.photos,
    required this.fallbackName,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
    this.fit = BoxFit.cover,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final raw = photos.isNotEmpty ? photos.first.trim() : '';

    Widget content;
    if (raw.isEmpty) {
      content = _buildFallback();
    } else if (raw.startsWith('http://') || raw.startsWith('https://')) {
      content = Image.network(
        raw,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
            _buildFallback(),
      );
    } else {
      final bytes = _decodeBase64(raw);
      if (bytes == null) {
        content = _buildFallback();
      } else {
        content = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          gaplessPlayback: true,
          errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
              _buildFallback(),
        );
      }
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: content,
      ),
    );
  }

  Uint8List? _decodeBase64(String input) {
    try {
      final cleaned = input.contains(',')
          ? input.split(',').last.trim()
          : input;
      return base64Decode(cleaned);
    } catch (_) {
      return null;
    }
  }

  Widget _buildFallback() {
    final initial = fallbackName.isNotEmpty
        ? fallbackName[0].toUpperCase()
        : '?';
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.softPink,
            Color(0xFFF8BBD0),
          ],
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryPink,
          ),
        ),
      ),
    );
  }
}

class ProfileAvatarWidget extends StatelessWidget {
  final List<String> photos;
  final String fallbackName;
  final double radius;

  const ProfileAvatarWidget({
    required this.photos,
    required this.fallbackName,
    this.radius = 28,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ProfilePhotoWidget(
      photos: photos,
      fallbackName: fallbackName,
      width: radius * 2,
      height: radius * 2,
      borderRadius: BorderRadius.circular(radius),
    );
  }
}
