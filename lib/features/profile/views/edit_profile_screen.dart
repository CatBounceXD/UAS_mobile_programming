import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/profile/data/onboarding_templates.dart';
import 'package:uas/features/profile/views/profile_screen.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  static const List<String> _defaultPromptQuestions = [
    'Akhir pekan ideal buatku adalah...',
    'Hal sederhana yang bikin aku bahagia...',
    'Kita bakal cocok kalau kamu suka...',
    'Fakta unik tentang aku...',
    'Tempat nongkrong favoritku...',
  ];

  static const Map<String, List<String>> _aboutYouOptions = {
    'Pendidikan': [
      'SMA / Sederajat',
      'Diploma (D3/D4)',
      'Sarjana (S1)',
      'Pascasarjana (S2/S3)',
    ],
    'Olahraga': [
      'Sering',
      'Kadang-kadang',
      'Jarang',
    ],
    'Merokok': [
      'Tidak merokok',
      'Kadang-kadang',
      'Perokok aktif',
    ],
    'Minum alkohol': [
      'Tidak minum',
      'Sesekali saja',
      'Sering',
    ],
  };

  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _nameController;
  late final TextEditingController _occupationController;
  late final TextEditingController _bioController;
  late final ValueNotifier<int> _ageNotifier;

  bool _initialized = false;
  bool _isSaving = false;
  late DateTime _baseDob;
  late List<String> _photos;
  late List<String> _interests;
  String? _favInterest; // Diubah menjadi nullable untuk mendukung nilai null
  late String _datingGoals;
  late List<Map<String, String>> _prompts;
  late Map<String, dynamic> _aboutYou;
  late Map<String, dynamic> _moreAboutYou;

  void _initFromUser(UserModel user) {
    if (_initialized) return;
    _initialized = true;
    _nameController = TextEditingController(text: user.name);
    _occupationController = TextEditingController(text: user.occupation);
    _bioController = TextEditingController(text: user.bio);
    _baseDob = user.dob;
    _ageNotifier = ValueNotifier<int>(user.age.clamp(18, 60));
    _photos = List<String>.from(user.photos);

    // Pastikan jumlah minat awal tidak melebihi batas maksimal 5
    final loadedInterests = List<String>.from(user.interests);
    _interests = loadedInterests.length > 5
        ? loadedInterests.take(5).toList()
        : loadedInterests;

    _favInterest = user.favInterest.isNotEmpty ? user.favInterest : null;
    if (_favInterest != null && !_interests.contains(_favInterest)) {
      _favInterest = null;
    }

    _datingGoals = user.datingGoals;
    _prompts = user.prompts.map(Map<String, String>.from).toList();
    _aboutYou = Map<String, dynamic>.from(user.aboutYou);
    _moreAboutYou = Map<String, dynamic>.from(user.moreAboutYou);
  }

  @override
  void dispose() {
    if (_initialized) {
      _nameController.dispose();
      _occupationController.dispose();
      _bioController.dispose();
      _ageNotifier.dispose();
    }
    super.dispose();
  }

  DateTime _computeDobFromAge(int targetAge) {
    final now = DateTime.now();
    final targetYear = now.year - targetAge;
    return DateTime(targetYear, _baseDob.month, _baseDob.day);
  }

  Future<void> _pickPhotoAtSlot(int slotIndex) async {
    try {
      // Penyeragaman kompresi foto ke 480x640 (kualitas 45)
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 480,
        maxHeight: 640,
        imageQuality: 45,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      final base64Str = base64Encode(bytes);

      setState(() {
        if (slotIndex < _photos.length) {
          _photos[slotIndex] = base64Str;
        } else {
          _photos.add(base64Str);
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih foto: $e')),
        );
      }
    }
  }

  void _removePhotoAt(int index) {
    if (index < 0 || index >= _photos.length) return;
    setState(() {
      _photos.removeAt(index);
    });
  }

  void _setAsPrimaryPhoto(int index) {
    if (index <= 0 || index >= _photos.length) return;
    setState(() {
      final selected = _photos.removeAt(index);
      _photos.insert(0, selected);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Foto utama berhasil diperbarui.')),
    );
  }

  Future<void> _openPromptEditor({int? editIndex}) async {
    final existing = editIndex != null ? _prompts[editIndex] : null;
    var selectedQuestion =
        existing?['question'] ?? _defaultPromptQuestions.first;
    final answerController = TextEditingController(
      text: existing?['answer'] ?? '',
    );

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Prompt Profil',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue:
                        _defaultPromptQuestions.contains(selectedQuestion)
                        ? selectedQuestion
                        : _defaultPromptQuestions.first,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.backgroundLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: _defaultPromptQuestions
                        .map(
                          (q) => DropdownMenuItem(
                            value: q,
                            child: Text(q, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setSheetState(() => selectedQuestion = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: answerController,
                    maxLines: 3,
                    maxLength: 140,
                    decoration: InputDecoration(
                      hintText: 'Tulis jawaban menarikmu...',
                      filled: true,
                      fillColor: AppColors.backgroundLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        final ans = answerController.text.trim();
                        if (ans.isEmpty) return;
                        Navigator.of(ctx).pop({
                          'question': selectedQuestion,
                          'answer': ans,
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Simpan Prompt',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        if (editIndex != null) {
          _prompts[editIndex] = result;
        } else if (_prompts.length < 3) {
          _prompts.add(result);
        }
      });
    }
  }

  Future<void> _selectOptionBottomSheet({
    required String title,
    required List<String> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkText,
                  ),
                ),
              ),
              ...options.map(
                (opt) => ListTile(
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: opt == currentValue
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: opt == currentValue
                          ? AppColors.primaryPink
                          : AppColors.darkText,
                    ),
                  ),
                  trailing: opt == currentValue
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.primaryPink,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(opt),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (chosen != null) {
      onSelected(chosen);
    }
  }

  Future<void> _saveProfile(UserModel originalUser) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama tidak boleh kosong.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updatedDob = _computeDobFromAge(_ageNotifier.value);
      final validFav =
          (_favInterest != null && _interests.contains(_favInterest))
          ? _favInterest!
          : '';

      await FirebaseFirestore.instance
          .collection('users')
          .doc(originalUser.uid)
          .set(
            {
              'name': name,
              'occupation': _occupationController.text.trim(),
              'bio': _bioController.text.trim(),
              'dob': Timestamp.fromDate(updatedDob),
              'photos': _photos,
              'interests': _interests,
              'favInterest': validFav,
              'datingGoals': _datingGoals,
              'prompts': _prompts,
              'aboutYou': _aboutYou,
              'moreAboutYou': _moreAboutYou,
            },
            SetOptions(merge: true),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perubahan profil berhasil disimpan!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan profil: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProfileProvider).value;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryPink),
        ),
      );
    }

    _initFromUser(user);

    final draftUser = UserModel(
      uid: user.uid,
      name: _nameController.text.trim().isEmpty
          ? user.name
          : _nameController.text.trim(),
      gender: user.gender,
      dob: _computeDobFromAge(_ageNotifier.value),
      photos: _photos,
      email: user.email,
      interestedIn: user.interestedIn,
      datingGoals: _datingGoals,
      isVerified: user.isVerified,
      onboardingCompleted: user.onboardingCompleted,
      occupation: _occupationController.text.trim(),
      interests: _interests,
      favInterest: _favInterest ?? '',
      prompts: _prompts,
      bio: _bioController.text.trim(),
      aboutYou: _aboutYou,
      moreAboutYou: _moreAboutYou,
    );
    final completionPercent = calculateProfileCompletion(draftUser);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
        title: const Text(
          'Edit Profil',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.darkText,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _isSaving ? null : () => _saveProfile(user),
              child: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primaryPink,
                      ),
                    )
                  : const Text(
                      'Simpan',
                      style: TextStyle(
                        color: AppColors.primaryPink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          _EditSectionCard(
            title: 'Kekuatan Profil',
            trailing: Text(
              '$completionPercent% lengkap',
              style: const TextStyle(
                color: AppColors.primaryPink,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completionPercent / 100,
                minHeight: 7,
                backgroundColor: AppColors.softPink,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primaryPink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _EditSectionCard(
            title: 'Foto Profil',
            subtitle: 'Ketuk + untuk menambah foto, atau ketuk foto lain untuk menjadikannya foto utama.',
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 6,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (context, index) {
                final hasPhoto = index < _photos.length;
                return _BumblePhotoSlot(
                  index: index,
                  photoData: hasPhoto ? _photos[index] : null,
                  fallbackName: user.name,
                  onTap: () {
                    if (!hasPhoto) {
                      _pickPhotoAtSlot(index);
                    } else if (index > 0) {
                      _setAsPrimaryPhoto(index);
                    } else {
                      _pickPhotoAtSlot(0);
                    }
                  },
                  onDelete: hasPhoto ? () => _removePhotoAt(index) : null,
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          _EditSectionCard(
            title: 'Identitas & Usia',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Nama Panggilan',
                    filled: true,
                    fillColor: AppColors.backgroundLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _occupationController,
                  decoration: InputDecoration(
                    labelText: 'Pekerjaan / Jurusan Kuliah',
                    filled: true,
                    fillColor: AppColors.backgroundLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ValueListenableBuilder<int>(
                  valueListenable: _ageNotifier,
                  builder: (context, ageValue, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Usia',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.darkText,
                              ),
                            ),
                            Text(
                              '$ageValue tahun',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryPink,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: ageValue.toDouble(),
                          min: 18,
                          max: 60,
                          divisions: 42,
                          activeColor: AppColors.primaryPink,
                          inactiveColor: AppColors.softPink,
                          onChanged: (double val) {
                            _ageNotifier.value = val.round();
                          },
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _EditSectionCard(
            title: 'Tentang Aku (Bio)',
            child: TextField(
              controller: _bioController,
              maxLines: 3,
              maxLength: 220,
              decoration: InputDecoration(
                hintText:
                    'Ceritakan sedikit tentang kepribadian atau hobimu...',
                filled: true,
                fillColor: AppColors.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _EditSectionCard(
            title: 'Minat & Minat Favorit',
            subtitle: 'Pilih minatmu, lalu ketuk minat terpilih untuk menjadikannya favorit (★).',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_interests.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _interests.map((item) {
                      final isFav = item == _favInterest;
                      return ActionChip(
                        avatar: Icon(
                          isFav
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 17,
                          color: isFav ? Colors.white : AppColors.primaryPink,
                        ),
                        label: Text(isFav ? '$item (Favorit)' : item),
                        backgroundColor: isFav
                            ? AppColors.primaryPink
                            : AppColors.softPink,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isFav ? Colors.white : AppColors.primaryPink,
                        ),
                        onPressed: () {
                          setState(() {
                            _favInterest = isFav ? null : item;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const Divider(height: 20),
                ],
                Text(
                  'Minat (${_interests.length}/5)',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: OnboardingTemplates.interestOptions.map((
                    interestItem,
                  ) {
                    final interest = interestItem.label;
                    final isSelected = _interests.contains(interest);
                    return FilterChip(
                      label: Text(interest),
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
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            if (_interests.length >= 5) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Maksimal 5 minat yang dapat dipilih.',
                                    ),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              return;
                            }
                            _interests.add(interest);
                          } else {
                            _interests.remove(interest);
                            if (_favInterest == interest) {
                              _favInterest = null;
                            }
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _EditSectionCard(
            title: 'Prompt Profil (${_prompts.length}/3)',
            child: Column(
              children: [
                ..._prompts.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final prompt = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.softPink),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _openPromptEditor(editIndex: idx),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prompt['question'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryPink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  prompt['answer'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.darkText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() => _prompts.removeAt(idx));
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (_prompts.length < 3)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openPromptEditor,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryPink,
                        side: const BorderSide(color: AppColors.primaryPink),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'Tambah Prompt',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _EditSectionCard(
            title: 'Info Dasar & Gaya Hidup',
            child: Column(
              children: [
                _BumbleIconRow(
                  icon: Icons.favorite_outline_rounded,
                  label: 'Tujuan hubungan',
                  value: _datingGoals.isNotEmpty ? _datingGoals : 'Pilih',
                  onTap: () => _selectOptionBottomSheet(
                    title: 'Tujuan Hubungan',
                    options: OnboardingTemplates.lookingForOptions,
                    currentValue: _datingGoals,
                    onSelected: (val) => setState(() => _datingGoals = val),
                  ),
                ),
                ..._aboutYouOptions.entries.map((entry) {
                  final current = _aboutYou[entry.key]?.toString() ?? '';
                  return Column(
                    children: [
                      const Divider(height: 12),
                      _BumbleIconRow(
                        icon: _iconForField(entry.key),
                        label: entry.key,
                        value: current.isNotEmpty ? current : 'Pilih',
                        onTap: () => _selectOptionBottomSheet(
                          title: entry.key,
                          options: entry.value,
                          currentValue: current,
                          onSelected: (val) {
                            setState(() {
                              _aboutYou[entry.key] = val;
                            });
                          },
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForField(String key) {
    switch (key) {
      case 'Pendidikan':
        return Icons.school_outlined;
      case 'Olahraga':
        return Icons.fitness_center_outlined;
      case 'Merokok':
        return Icons.smoking_rooms_outlined;
      case 'Minum alkohol':
        return Icons.local_bar_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }
}

class _BumblePhotoSlot extends StatelessWidget {
  final int index;
  final String? photoData;
  final String fallbackName;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _BumblePhotoSlot({
    required this.index,
    required this.photoData,
    required this.fallbackName,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPrimary = index == 0;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.softPink.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isPrimary
                    ? AppColors.primaryPink
                    : AppColors.primaryPink.withValues(alpha: 0.35),
                width: isPrimary ? 1.8 : 1.2,
              ),
            ),
            child: photoData != null
                ? ProfilePhotoWidget(
                    photos: [photoData!],
                    fallbackName: fallbackName,
                    borderRadius: BorderRadius.circular(12.5),
                  )
                : const Center(
                    child: Icon(
                      Icons.add_rounded,
                      size: 28,
                      color: AppColors.primaryPink,
                    ),
                  ),
          ),
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
              decoration: BoxDecoration(
                color: isPrimary
                    ? AppColors.primaryPink
                    : Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                isPrimary ? 'Utama' : '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (onDelete != null)
            Positioned(
              top: 5,
              right: 5,
              child: GestureDetector(
                onTap: onDelete,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EditSectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  const _EditSectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkText,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.mutedText,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _BumbleIconRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _BumbleIconRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryPink),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: AppColors.darkText,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: value == 'Pilih'
                    ? AppColors.mutedText
                    : AppColors.primaryPink,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.mutedText,
            ),
          ],
        ),
      ),
    );
  }
}
