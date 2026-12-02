import 'dart:collection';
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

  static const int _maxCacheEntries = 50;
  static final LinkedHashMap<String, Uint8List> _decodedCache =
      LinkedHashMap<String, Uint8List>();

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
        cacheWidth: 720,
        errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
            _buildFallback(),
      );
    } else {
      final bytes = _decodeBase64Cached(raw);
      if (bytes == null) {
        content = _buildFallback();
      } else {
        content = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          cacheWidth: 720,
          gaplessPlayback: true,
          errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
              _buildFallback(),
        );
      }
    }

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: borderRadius,
        child: SizedBox(
          width: width,
          height: height,
          child: content,
        ),
      ),
    );
  }

  Uint8List? _decodeBase64Cached(String input) {
    final cached = _decodedCache.remove(input);
    if (cached != null) {
      _decodedCache[input] = cached;
      return cached;
    }

    try {
      final cleaned = input.contains(',')
          ? input.split(',').last.trim()
          : input;
      final decoded = base64Decode(cleaned);
      if (_decodedCache.length >= _maxCacheEntries) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[input] = decoded;
      return decoded;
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
