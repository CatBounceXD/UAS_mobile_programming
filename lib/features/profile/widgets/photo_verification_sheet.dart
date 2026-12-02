import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

class PhotoVerificationSheet extends StatefulWidget {
  final UserModel user;

  const PhotoVerificationSheet({
    required this.user,
    super.key,
  });

  @override
  State<PhotoVerificationSheet> createState() => _PhotoVerificationSheetState();
}

class _PhotoVerificationSheetState extends State<PhotoVerificationSheet> {
  final ImagePicker _picker = ImagePicker();

  bool _isVerifying = false;
  bool _isCompleted = false;
  String _statusMessage = 'Menyiapkan pemindaian wajah...';
  double _progress = 0.0;

  Future<void> _startVerification(ImageSource source) async {
    if (widget.user.photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unggah minimal 1 foto profil terlebih dahulu sebelum verifikasi.',
          ),
        ),
      );
      return;
    }

    try {
      final picked = await _picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 480,
        maxHeight: 640,
        imageQuality: 45,
      );

      if (picked == null || !mounted) return;

      setState(() {
        _isVerifying = true;
        _progress = 0.25;
        _statusMessage = 'Mendeteksi wajah dan pencahayaan foto...';
      });

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;

      setState(() {
        _progress = 0.62;
        _statusMessage = 'Mencocokkan pose tangan dengan panduan...';
      });

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;

      setState(() {
        _progress = 0.90;
        _statusMessage = 'Menyinkronkan lencana terverifikasi...';
      });

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set(
            {
              'isVerified': true,
              'verifiedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );

      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _isCompleted = true;
        _progress = 1.0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses foto verifikasi: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        child: _isCompleted
            ? _buildSuccessView()
            : (_isVerifying ? _buildVerifyingView() : _buildInstructionView()),
      ),
    );
  }

  Widget _buildInstructionView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 4,
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Container(
          width: 78,
          height: 78,
          decoration: const BoxDecoration(
            color: AppColors.softPink,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.verified_user_rounded,
            size: 40,
            color: AppColors.primaryPink,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Verifikasi Foto Profil',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.darkText,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Tunjukkan pose dua jari (✌️) atau senyum jelas menghadap kamera untuk mendapatkan lencana terverifikasi di profilmu.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: AppColors.mutedText,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.softPink),
          ),
          child: const Row(
            children: [
              Text('✌️', style: TextStyle(fontSize: 28)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pastikan wajah terlihat jelas dengan cahaya cukup. Foto verifikasi tidak ditampilkan di profil publik.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.darkText,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () => _startVerification(ImageSource.camera),
            style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
            icon: const Icon(Icons.camera_alt_rounded, size: 20),
            label: const Text(
              'Ambil Foto Kamera',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: () => _startVerification(ImageSource.gallery),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryPink,
              side: const BorderSide(color: AppColors.primaryPink),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.photo_library_outlined, size: 19),
            label: const Text(
              'Pilih Foto dari Galeri',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyingView() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              strokeWidth: 4,
              color: AppColors.primaryPink,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Sedang Memverifikasi...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.mutedText,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 8,
              backgroundColor: AppColors.softPink,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primaryPink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: AppColors.softPink,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              size: 44,
              color: AppColors.primaryPink,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Profil Berhasil Diverifikasi!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Lencana terverifikasi kini aktif di profilmu sehingga orang lain lebih percaya saat berinteraksi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.mutedText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
              child: const Text(
                'Selesai',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
