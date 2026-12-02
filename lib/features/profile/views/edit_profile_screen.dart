import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/photo_helper.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/profile/data/onboarding_templates.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  final UserModel user;

  const EditProfileScreen({
    required this.user,
    super.key,
  });

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _photoHelper = PhotoHelper();

  late final TextEditingController _nameController;
  late final TextEditingController _occupationController;
  late final TextEditingController _educationController;
  late final TextEditingController _bioController;
  final TextEditingController _customInterestController =
      TextEditingController();

  late String _gender;
  late bool _showGender;
  late String _interestedIn;
  late List<String> _lookingFor;
  int? _heightCm;
  late List<String> _interests;
  late String _favInterest;

  String? _drinking;
  String? _smoking;
  String? _haveKids;
  String? _kidsPlan;
  String? _religion;
  String? _politics;

  late List<Map<String, String>> _prompts;
  late List<String> _photos;

  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  static const List<String> _defaultInterestOptions = [
    'Kopi',
    'Musik',
    'Film',
    'Gaming',
    'Kuliner',
    'Traveling',
    'Fitness',
    'Fotografi',
    'Seni & Museum',
    'Hiking',
    'Membaca',
    'Memasak',
    'Badminton',
    'Kucing & Hewan',
  ];

  static const List<Map<String, String>> _promptQuestionBank = [
    {
      'section': 'Tentang aku',
      'question': 'Hari Minggu idealku adalah...',
    },
    {
      'section': 'Tentang aku',
      'question': 'Dua kebenaran dan satu kebohongan',
    },
    {
      'section': 'Tentang aku',
      'question': 'Hal sederhana yang langsung bikin hariku senang...',
    },
    {
      'section': 'Kencan ideal',
      'question': 'Ide kencan pertama impianku...',
    },
    {
      'section': 'Yang aku cari',
      'question': 'Green flag terbesar buatku adalah...',
    },
    {
      'section': 'Seru-seruan',
      'question': 'Makanan yang nggak pernah bikin bosan...',
    },
  ];

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _nameController = TextEditingController(text: u.name);
    _occupationController = TextEditingController(text: u.occupation);
    _educationController = TextEditingController(
      text: u.aboutYou['Pendidikan']?.toString() ?? '',
    );
    _bioController = TextEditingController(text: u.bio);

    _gender = u.gender.isNotEmpty ? u.gender : 'Female';
    _showGender = u.aboutYou['showGender'] != false;
    _interestedIn = u.interestedIn.isNotEmpty ? u.interestedIn : 'Everyone';

    _lookingFor = u.datingGoals
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final rawHeight = u.aboutYou['Tinggi badan']?.toString() ?? '';
    final digits = rawHeight.replaceAll(RegExp(r'[^0-9]'), '');
    _heightCm = digits.isNotEmpty ? int.tryParse(digits) : null;

    _interests = List<String>.from(u.interests);
    _favInterest = u.favInterest.isNotEmpty
        ? u.favInterest
        : (_interests.isNotEmpty ? _interests.first : '');

    _drinking = u.moreAboutYou['Minum alkohol']?.toString();
    _smoking = u.moreAboutYou['Merokok']?.toString();
    _haveKids = u.moreAboutYou['Status anak']?.toString();
    _kidsPlan = u.moreAboutYou['Rencana anak']?.toString();
    _religion = u.moreAboutYou['Agama']?.toString();
    _politics = u.moreAboutYou['Pandangan politik']?.toString();

    _prompts = u.prompts.map(Map<String, String>.from).toList();
    _photos = List<String>.from(u.photos);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _occupationController.dispose();
    _educationController.dispose();
    _bioController.dispose();
    _customInterestController.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= 6 || _isUploadingPhoto) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primaryPink,
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primaryPink,
                ),
                title: const Text('Ambil Foto Kamera'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
            ],
          ),
        );
      },
    );

    if (source == null) return;

    setState(() => _isUploadingPhoto = true);
    try {
      final base64Photo = await _photoHelper.pickCompressedBase64(
        source: source,
      );
      if (base64Photo != null && mounted) {
        setState(() => _photos = [..._photos, base64Photo]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengunggah foto: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  void _setAsMainPhoto(int index) {
    if (index <= 0 || index >= _photos.length) return;
    setState(() {
      final selected = _photos[index];
      _photos.removeAt(index);
      _photos.insert(0, selected);
    });
  }

  void _removePhoto(int index) {
    if (_photos.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimal harus ada 1 foto utama di profil.'),
        ),
      );
      return;
    }
    setState(() => _photos.removeAt(index));
  }

  void _toggleLookingFor(String option) {
    setState(() {
      if (_lookingFor.contains(option)) {
        _lookingFor.remove(option);
      } else if (_lookingFor.length < 2) {
        _lookingFor.add(option);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Maksimal pilih 2 tujuan hubungan.'),
          ),
        );
      }
    });
  }

  void _toggleInterest(String interest) {
    setState(() {
      if (_interests.contains(interest)) {
        _interests.remove(interest);
        if (_favInterest == interest) {
          _favInterest = _interests.isNotEmpty ? _interests.first : '';
        }
      } else if (_interests.length < 8) {
        _interests.add(interest);
        if (_favInterest.isEmpty) {
          _favInterest = interest;
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Maksimal pilih 8 minat.'),
          ),
        );
      }
    });
  }

  void _addCustomInterest() {
    final value = _customInterestController.text.trim();
    if (value.isEmpty) return;
    _customInterestController.clear();
    if (!_interests.contains(value)) {
      _toggleInterest(value);
    }
  }

  Future<void> _openPromptEditor({int? editIndex}) async {
    final existing = editIndex != null ? _prompts[editIndex] : null;
    var selectedQuestion =
        existing?['question'] ?? _promptQuestionBank.first['question']!;
    var selectedSection =
        existing?['section'] ?? _promptQuestionBank.first['section']!;
    final answerController = TextEditingController(
      text: existing?['answer'] ?? '',
    );

    final savedPrompt = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      editIndex == null
                          ? 'Tambah Prompt Profil'
                          : 'Ubah Prompt',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Pilih pertanyaan',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue:
                          _promptQuestionBank.any(
                            (item) => item['question'] == selectedQuestion,
                          )
                          ? selectedQuestion
                          : _promptQuestionBank.first['question'],
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: _promptQuestionBank.map((item) {
                        return DropdownMenuItem<String>(
                          value: item['question']!,
                          child: Text(
                            item['question']!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        final found = _promptQuestionBank.firstWhere(
                          (item) => item['question'] == val,
                          orElse: () => _promptQuestionBank.first,
                        );
                        setModalState(() {
                          selectedQuestion = found['question']!;
                          selectedSection = found['section']!;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Jawabanmu',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: answerController,
                      maxLines: 3,
                      maxLength: 180,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Tulis jawaban yang mencerminkan dirimu...',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final answer = answerController.text.trim();
                          if (answer.isEmpty) return;
                          Navigator.of(sheetContext).pop({
                            'section': selectedSection,
                            'question': selectedQuestion,
                            'answer': answer,
                          });
                        },
                        child: const Text(
                          'Simpan Prompt',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    answerController.dispose();

    if (savedPrompt != null && mounted) {
      setState(() {
        if (editIndex != null) {
          _prompts[editIndex] = savedPrompt;
        } else if (_prompts.length < 3) {
          _prompts.add(savedPrompt);
        }
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unggah minimal 1 foto profil.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final joinedGoals = _lookingFor.join(', ');

      final updatedAboutYou = <String, dynamic>{
        'showGender': _showGender,
      };
      if (joinedGoals.isNotEmpty) {
        updatedAboutYou['Tujuan hubungan'] = joinedGoals;
      }
      if (_heightCm != null) {
        updatedAboutYou['Tinggi badan'] = '$_heightCm cm';
      }
      final educationText = _educationController.text.trim();
      if (educationText.isNotEmpty) {
        updatedAboutYou['Pendidikan'] = educationText;
      }

      final updatedMoreAboutYou = <String, dynamic>{};
      if (_drinking != null && _drinking!.isNotEmpty) {
        updatedMoreAboutYou['Minum alkohol'] = _drinking;
      }
      if (_smoking != null && _smoking!.isNotEmpty) {
        updatedMoreAboutYou['Merokok'] = _smoking;
      }
      if (_haveKids != null && _haveKids!.isNotEmpty) {
        updatedMoreAboutYou['Status anak'] = _haveKids;
      }
      if (_kidsPlan != null && _kidsPlan!.isNotEmpty) {
        updatedMoreAboutYou['Rencana anak'] = _kidsPlan;
      }
      if (_religion != null && _religion!.isNotEmpty) {
        updatedMoreAboutYou['Agama'] = _religion;
      }
      if (_politics != null && _politics!.isNotEmpty) {
        updatedMoreAboutYou['Pandangan politik'] = _politics;
      }

      final updatedUser = UserModel(
        uid: widget.user.uid,
        email: widget.user.email,
        name: _nameController.text.trim(),
        gender: _gender,
        interestedIn: _interestedIn,
        datingGoals: joinedGoals,
        dob: widget.user.dob,
        photos: _photos,
        isVerified: widget.user.isVerified,
        onboardingCompleted: true,
        occupation: _occupationController.text.trim(),
        distanceKm: widget.user.distanceKm,
        bio: _bioController.text.trim(),
        interests: _interests,
        favInterest: _interests.contains(_favInterest)
            ? _favInterest
            : (_interests.isNotEmpty ? _interests.first : ''),
        causes: widget.user.causes,
        qualities: widget.user.qualities,
        languages: widget.user.languages,
        prompts: _prompts,
        aboutYou: updatedAboutYou,
        moreAboutYou: updatedMoreAboutYou,
      );

      await ref.read(authRepositoryProvider).saveUserProfile(updatedUser);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perubahan profil berhasil disimpan.')),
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
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allSelectableInterests = <String>{
      ..._defaultInterestOptions,
      ..._interests,
    }.toList();

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Edit Profil',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryPink,
                    ),
                  )
                : const Text(
                    'Simpan',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryPink,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
          children: [
            _buildSectionTitle('Foto Profil (Maksimal 6)'),
            const SizedBox(height: 4),
            const Text(
              'Ketuk foto lain untuk menjadikannya foto utama.',
              style: TextStyle(fontSize: 12.5, color: AppColors.mutedText),
            ),
            const SizedBox(height: 12),
            if (_isUploadingPhoto)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: LinearProgressIndicator(
                  color: AppColors.primaryPink,
                  backgroundColor: AppColors.softPink,
                ),
              ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 6,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (BuildContext context, int index) {
                final hasPhoto = index < _photos.length;
                if (hasPhoto) {
                  return GestureDetector(
                    onTap: index == 0 ? null : () => _setAsMainPhoto(index),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ProfilePhotoWidget(
                          photos: [_photos[index]],
                          fallbackName: 'U',
                          borderRadius: BorderRadius.circular(16),
                        ),
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: index == 0
                                  ? AppColors.primaryPink
                                  : Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              index == 0 ? 'Utama' : 'Jadikan Utama',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: GestureDetector(
                            onTap: () => _removePhoto(index),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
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

                return GestureDetector(
                  onTap: _isUploadingPhoto ? null : _addPhoto,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.softPink.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primaryPink.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppColors.primaryPink,
                      size: 28,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('Identitas & Bio'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration('Nama panggilan'),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Nama tidak boleh kosong'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bioController,
              maxLines: 3,
              maxLength: 250,
              textCapitalization: TextCapitalization.sentences,
              decoration: _inputDecoration(
                'Bio singkat tentang dirimu...',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _occupationController,
              textCapitalization: TextCapitalization.sentences,
              decoration: _inputDecoration('Pekerjaan / Jurusan kuliah'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _educationController,
              textCapitalization: TextCapitalization.sentences,
              decoration: _inputDecoration(
                'Pendidikan (contoh: S1 Informatika)',
              ),
            ),
            const SizedBox(height: 16),
            _buildSubLabel('Gender'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: OnboardingTemplates.genderOptions.entries.map((entry) {
                final selected = _gender == entry.key;
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: selected,
                  selectedColor: AppColors.softPink,
                  checkmarkColor: AppColors.primaryPink,
                  onSelected: (_) => setState(() => _gender = entry.key),
                );
              }).toList(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.primaryPink,
              title: const Text(
                'Tampilkan gender di profil',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              value: _showGender,
              onChanged: (val) => setState(() => _showGender = val),
            ),
            const SizedBox(height: 8),
            _buildSubLabel('Siapa yang ingin kamu temui?'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  {
                    'Everyone': 'Semua orang',
                    ...OnboardingTemplates.interestedInOptions,
                  }.entries.map((entry) {
                    final selected = _interestedIn == entry.key;
                    return ChoiceChip(
                      label: Text(entry.value),
                      selected: selected,
                      selectedColor: AppColors.softPink,
                      checkmarkColor: AppColors.primaryPink,
                      onSelected: (_) =>
                          setState(() => _interestedIn = entry.key),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('Tujuan Hubungan (Maks. 2)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: OnboardingTemplates.lookingForOptions.map((goal) {
                final selected = _lookingFor.contains(goal);
                return FilterChip(
                  label: Text(goal),
                  selected: selected,
                  selectedColor: AppColors.softPink,
                  checkmarkColor: AppColors.primaryPink,
                  onSelected: (_) => _toggleLookingFor(goal),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('Tinggi Badan'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _heightCm != null ? '$_heightCm cm' : 'Belum diatur',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryPink,
                        ),
                      ),
                      if (_heightCm != null)
                        TextButton(
                          onPressed: () => setState(() => _heightCm = null),
                          child: const Text('Hapus'),
                        ),
                    ],
                  ),
                  Slider(
                    value: (_heightCm ?? 165).toDouble(),
                    min: 140,
                    max: 210,
                    divisions: 70,
                    activeColor: AppColors.primaryPink,
                    onChanged: (val) => setState(() => _heightCm = val.round()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('Minat & Hobi (Maks. 8)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: allSelectableInterests.map((interest) {
                final selected = _interests.contains(interest);
                final isFav = selected && _favInterest == interest;
                return FilterChip(
                  label: Text(isFav ? '★ $interest' : interest),
                  selected: selected,
                  selectedColor: AppColors.softPink,
                  checkmarkColor: AppColors.primaryPink,
                  onSelected: (_) => _toggleInterest(interest),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customInterestController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _inputDecoration('Tambah minat lainnya...'),
                    onSubmitted: (_) => _addCustomInterest(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addCustomInterest,
                  child: const Text('Tambah'),
                ),
              ],
            ),
            if (_interests.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildSubLabel('Minat favorit utama'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _interests.contains(_favInterest)
                    ? _favInterest
                    : _interests.first,
                decoration: _inputDecoration('Pilih minat favorit'),
                items: _interests
                    .map(
                      (item) => DropdownMenuItem<String>(
                        value: item,
                        child: Text(item),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _favInterest = val);
                  }
                },
              ),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionTitle('Prompt Profil (${_prompts.length}/3)'),
                if (_prompts.length < 3)
                  TextButton.icon(
                    onPressed: _openPromptEditor,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryPink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_prompts.isEmpty)
              const Text(
                'Belum ada prompt profil. Tambahkan hingga 3 prompt supaya obrolan lebih seru!',
                style: TextStyle(fontSize: 13.5, color: AppColors.mutedText),
              )
            else
              ...List.generate(_prompts.length, (index) {
                final p = _prompts[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.softPink),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _openPromptEditor(editIndex: index),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p['question'] ?? '',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryPink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                p['answer'] ?? '',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            setState(() => _prompts.removeAt(index)),
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 24),
            _buildSectionTitle('Gaya Hidup & Nilai Hidup'),
            const SizedBox(height: 12),
            _buildChipSelector(
              label: '🍷 Minum alkohol',
              options: OnboardingTemplates.drinkingOptions,
              selected: _drinking,
              onChanged: (val) => setState(() => _drinking = val),
            ),
            const SizedBox(height: 14),
            _buildChipSelector(
              label: '🚬 Merokok',
              options: OnboardingTemplates.smokingOptions,
              selected: _smoking,
              onChanged: (val) => setState(() => _smoking = val),
            ),
            const SizedBox(height: 14),
            _buildChipSelector(
              label: '👶 Status anak',
              options: OnboardingTemplates.haveKidsOptions,
              selected: _haveKids,
              onChanged: (val) => setState(() => _haveKids = val),
            ),
            const SizedBox(height: 14),
            _buildChipSelector(
              label: '🍼 Rencana memiliki anak',
              options: OnboardingTemplates.kidsPlanOptions,
              selected: _kidsPlan,
              onChanged: (val) => setState(() => _kidsPlan = val),
            ),
            const SizedBox(height: 14),
            _buildChipSelector(
              label: '🙏 Agama / Kepercayaan',
              options: OnboardingTemplates.religionOptions,
              selected: _religion,
              onChanged: (val) => setState(() => _religion = val),
            ),
            const SizedBox(height: 14),
            _buildChipSelector(
              label: '🏛️ Pandangan politik',
              options: OnboardingTemplates.politicsOptions,
              selected: _politics,
              onChanged: (val) => setState(() => _politics = val),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  shape: const StadiumBorder(),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Simpan Perubahan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.darkText,
      ),
    );
  }

  Widget _buildSubLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.darkText,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryPink, width: 1.5),
      ),
    );
  }

  Widget _buildChipSelector({
    required String label,
    required List<String> options,
    required String? selected,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubLabel(label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((opt) {
            final isSelected = selected == opt;
            return ChoiceChip(
              label: Text(opt),
              selected: isSelected,
              selectedColor: AppColors.softPink,
              checkmarkColor: AppColors.primaryPink,
              onSelected: (val) => onChanged(val ? opt : null),
            );
          }).toList(),
        ),
      ],
    );
  }
}
