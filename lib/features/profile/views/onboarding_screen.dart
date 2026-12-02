import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/photo_helper.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/profile/widgets/onboarding_stateful_steps.dart';
import 'package:uas/features/profile/widgets/onboarding_stateless_steps.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final String uid;
  final String email;
  final UserModel? existingProfile;

  const OnboardingScreen({
    required this.uid,
    required this.email,
    this.existingProfile,
    super.key,
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 13;

  final _pageController = PageController();
  final _photoHelper = PhotoHelper();

  int _step = 0;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  String _name = '';
  DateTime? _dob;
  String _gender = 'Female';
  bool _showGender = true;
  String _interestedIn = 'Everyone';
  List<String> _lookingFor = [];
  int? _heightCm;
  int _wheelHeightCm = 165;
  List<String> _interests = [];
  String? _drinking;
  String? _smoking;
  String? _haveKids;
  String? _kidsPlan;
  String? _religion;
  String? _politics;
  List<Map<String, String>> _prompts = [];
  List<String> _photos = [];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingProfile;
    if (existing != null) {
      _name = existing.name;
      if (existing.name.isNotEmpty) {
        _dob = existing.dob;
      }
      if (existing.gender.isNotEmpty) {
        _gender = existing.gender;
      }
      _interestedIn = existing.interestedIn;
      _interests = List<String>.from(existing.interests);
      _prompts = List<Map<String, String>>.from(existing.prompts);
      _photos = List<String>.from(existing.photos);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToNextStep() {
    if (_step < _totalSteps - 1) {
      setState(() => _step++);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToPrevStep() {
    if (_step > 0) {
      setState(() => _step--);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _pickPhoto() async {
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

  Future<void> _finishOnboarding() async {
    setState(() => _isSaving = true);
    try {
      final joinedGoals = _lookingFor.join(', ');

      final aboutYou = <String, dynamic>{
        'showGender': _showGender,
      };
      if (joinedGoals.isNotEmpty) {
        aboutYou['Tujuan hubungan'] = joinedGoals;
      }
      if (_heightCm != null) {
        aboutYou['Tinggi badan'] = '$_heightCm cm';
      }

      final moreAboutYou = <String, dynamic>{};
      if (_drinking != null) moreAboutYou['Minum alkohol'] = _drinking;
      if (_smoking != null) moreAboutYou['Merokok'] = _smoking;
      if (_haveKids != null) moreAboutYou['Status anak'] = _haveKids;
      if (_kidsPlan != null) moreAboutYou['Rencana anak'] = _kidsPlan;
      if (_religion != null) moreAboutYou['Agama'] = _religion;
      if (_politics != null) moreAboutYou['Pandangan politik'] = _politics;

      final finalUser = UserModel(
        uid: widget.uid,
        email: widget.email,
        name: _name,
        gender: _gender,
        interestedIn: _interestedIn,
        datingGoals: joinedGoals,
        dob: _dob ?? DateTime(2000, 1, 1),
        photos: _photos,
        isVerified: false,
        onboardingCompleted: true,
        occupation: '',
        bio: '',
        interests: _interests,
        favInterest: _interests.isNotEmpty ? _interests.first : '',
        prompts: _prompts,
        aboutYou: aboutYou,
        moreAboutYou: moreAboutYou,
      );

      await ref.read(authRepositoryProvider).saveUserProfile(finalUser);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = <Widget>[
      FirstNameStepView(
        initialName: _name,
        onSubmitted: (val) {
          setState(() => _name = val);
          _goToNextStep();
        },
      ),
      BirthdayStepView(
        initialDob: _dob,
        onConfirmed: (val) {
          setState(() => _dob = val);
          _goToNextStep();
        },
      ),
      GenderStepView(
        selectedGender: _gender,
        showOnProfile: _showGender,
        onGenderChanged: (val) => setState(() => _gender = val),
        onShowChanged: (val) => setState(() => _showGender = val),
        onNext: _goToNextStep,
      ),
      InterestedInStepView(
        interestedIn: _interestedIn,
        onChanged: (val) => setState(() => _interestedIn = val),
        onNext: _goToNextStep,
      ),
      HopingToFindStepView(
        selectedGoals: _lookingFor,
        onChanged: (val) => setState(() => _lookingFor = val),
        onNext: _goToNextStep,
        onSkip: () {
          setState(() => _lookingFor = []);
          _goToNextStep();
        },
      ),
      HeightPickerStepView(
        selectedHeightCm: _wheelHeightCm,
        onHeightChanged: (val) => setState(() {
          _wheelHeightCm = val;
          _heightCm = val;
        }),
        onNext: () {
          setState(() => _heightCm ??= _wheelHeightCm);
          _goToNextStep();
        },
        onSkip: () {
          setState(() => _heightCm = null);
          _goToNextStep();
        },
      ),
      InterestsStepView(
        selectedInterests: _interests,
        onChanged: (val) => setState(() => _interests = val),
        onNext: _goToNextStep,
      ),
      LifestyleStepView(
        drinking: _drinking,
        smoking: _smoking,
        onDrinkingChanged: (val) => setState(() => _drinking = val),
        onSmokingChanged: (val) => setState(() => _smoking = val),
        onNext: _goToNextStep,
        onSkip: () {
          setState(() {
            _drinking = null;
            _smoking = null;
          });
          _goToNextStep();
        },
      ),
      FamilyPlanStepView(
        haveKids: _haveKids,
        kidsPlan: _kidsPlan,
        onHaveKidsChanged: (val) => setState(() => _haveKids = val),
        onKidsPlanChanged: (val) => setState(() => _kidsPlan = val),
        onNext: _goToNextStep,
        onSkip: () {
          setState(() {
            _haveKids = null;
            _kidsPlan = null;
          });
          _goToNextStep();
        },
      ),
      ValuesStepView(
        religion: _religion,
        politics: _politics,
        onReligionChanged: (val) => setState(() => _religion = val),
        onPoliticsChanged: (val) => setState(() => _politics = val),
        onNext: _goToNextStep,
        onSkip: () {
          setState(() {
            _religion = null;
            _politics = null;
          });
          _goToNextStep();
        },
      ),
      PromptsStepView(
        prompts: _prompts,
        onChanged: (val) => setState(() => _prompts = val),
        onNext: _goToNextStep,
        onSkip: () {
          setState(() => _prompts = []);
          _goToNextStep();
        },
      ),
      PhotoGridStepView(
        photos: _photos,
        isUploading: _isUploadingPhoto,
        onAddPhoto: _pickPhoto,
        onRemovePhoto: (index) {
          setState(() {
            _photos = List<String>.from(_photos)..removeAt(index);
          });
        },
        onNext: _goToNextStep,
      ),
      GuidelinesStepView(
        isSaving: _isSaving,
        onAccept: _finishOnboarding,
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _step > 0
            ? IconButton(
                onPressed: _isSaving ? null : _goToPrevStep,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              )
            : IconButton(
                tooltip: 'Keluar',
                onPressed: _isSaving
                    ? null
                    : () => ref.read(authRepositoryProvider).signOut(),
                icon: const Icon(Icons.close_rounded, size: 22),
              ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / _totalSteps,
            minHeight: 4,
            color: AppColors.primaryPink,
            backgroundColor: AppColors.softPink,
          ),
        ),
      ),
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: steps,
        ),
      ),
    );
  }
}
