import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/local_storage_service.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/profile/data/onboarding_templates.dart';
import 'package:uas/features/profile/widgets/photo_verification_sheet.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final LocalStorageService _localStorage = LocalStorageService();
  bool _notifyMatches = true;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    final savedValue = await _localStorage.getNotifyMatches();
    if (!mounted) return;
    setState(() {
      _notifyMatches = savedValue;
    });
  }

  Future<void> _updateInterestedIn(String uid, String newValue) async {
    setState(() => _isUpdating = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {'interestedIn': newValue},
        SetOptions(merge: true),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferensi pencarian diperbarui.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui preferensi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _toggleShowGender(UserModel user, bool show) async {
    final updatedAboutYou = Map<String, dynamic>.from(user.aboutYou)
      ..['showGender'] = show;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
      {'aboutYou': updatedAboutYou},
      SetOptions(merge: true),
    );
  }

  void _openVerification(UserModel user) {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => PhotoVerificationSheet(user: user),
    );
  }

  void _showCommunityGuidelines() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) {
        return const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Panduan Komunitas & Keamanan BeeNee',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkText,
                ),
              ),
              SizedBox(height: 10),
              Text(
                '• Gunakan foto asli dirimu dan hormati sesama pengguna.\n'
                '• Hindari membagikan informasi pribadi sensitif terlalu cepat.\n'
                '• Gunakan fitur Laporkan atau Blokir jika menemukan perilaku yang tidak nyaman.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.darkText,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmSignOut() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Keluar dari akun?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Kamu perlu masuk kembali untuk mengakses profil dan obrolanmu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'Keluar',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    await ref.read(authRepositoryProvider).signOut();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProfileProvider).value;
    final authEmail = FirebaseAuth.instance.currentUser?.email ?? '';

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryPink),
        ),
      );
    }

    final showGender = user.aboutYou['showGender'] != false;
    final interestedOptions = <String, String>{
      'Everyone': 'Semua orang',
      ...OnboardingTemplates.interestedInOptions,
    };

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
        title: const Text(
          'Pengaturan',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.darkText,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _SettingsSectionCard(
            title: 'Preferensi Pencarian',
            children: [
              const Text(
                'Siapa yang ingin kamu temui?',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedText,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: interestedOptions.entries.map((entry) {
                  final isSelected = user.interestedIn == entry.key;
                  return ChoiceChip(
                    label: Text(entry.value),
                    selected: isSelected,
                    selectedColor: AppColors.softPink,
                    checkmarkColor: AppColors.primaryPink,
                    labelStyle: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primaryPink
                          : AppColors.darkText,
                    ),
                    onSelected: _isUpdating
                        ? null
                        : (_) => _updateInterestedIn(user.uid, entry.key),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsSectionCard(
            title: 'Akun & Verifikasi',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.email_outlined,
                  color: AppColors.primaryPink,
                ),
                title: const Text(
                  'Email Terdaftar',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                subtitle: Text(
                  user.email.isNotEmpty ? user.email : authEmail,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              const Divider(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  user.isVerified
                      ? Icons.verified_rounded
                      : Icons.verified_outlined,
                  color: AppColors.primaryPink,
                ),
                title: const Text(
                  'Status Verifikasi Foto',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                subtitle: Text(
                  user.isVerified
                      ? 'Profilmu sudah terverifikasi'
                      : 'Belum terverifikasi — ketuk untuk verifikasi pose',
                  style: const TextStyle(fontSize: 13),
                ),
                trailing: user.isVerified
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.softPink,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Aktif',
                          style: TextStyle(
                            color: AppColors.primaryPink,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      )
                    : TextButton(
                        onPressed: () => _openVerification(user),
                        child: const Text(
                          'Verifikasi',
                          style: TextStyle(
                            color: AppColors.primaryPink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
              ),
              const Divider(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryPink,
                title: const Text(
                  'Tampilkan gender di profil',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                value: showGender,
                onChanged: (bool val) => _toggleShowGender(user, val),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsSectionCard(
            title: 'Notifikasi',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryPink,
                title: const Text(
                  'Notifikasi match baru',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                subtitle: const Text(
                  'Tampilkan pop-up saat kamu mendapatkan match baru',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: _notifyMatches,
                onChanged: (value) async {
                  setState(() => _notifyMatches = value);
                  await _localStorage.setNotifyMatches(value);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsSectionCard(
            title: 'Bantuan & Tentang Aplikasi',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.primaryPink,
                ),
                title: const Text(
                  'Panduan Komunitas & Keamanan',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _showCommunityGuidelines,
              ),
              const Divider(height: 10),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primaryPink,
                ),
                title: Text(
                  'Versi Aplikasi',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                trailing: Text(
                  'BeeNee 1.0.0',
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _confirmSignOut,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text(
                'Keluar dari Akun',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSectionCard({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.softPink, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}
