import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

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
  final _pageController = PageController();
  final _bioController = TextEditingController();
  final _occupationController = TextEditingController(text: 'Mahasiswa');
  final _promptAnswerController = TextEditingController();

  int _step = 0;
  bool _isSaving = false;

  String _interestedIn = 'Everyone';
  String _datingGoals = 'Relationship';
  String _selectedPrompt = 'Two truths and a lie';

  final List<String> _selectedInterests = ['Coffee', 'Movies'];
  final List<String> _selectedQualities = ['Humor', 'Empathy'];

  static const List<String> _availableInterests = [
    'Coffee',
    'Movies',
    'Music',
    'Travel',
    'Gaming',
    'Fitness',
    'Foodie',
    'Photography',
  ];

  static const List<String> _availableQualities = [
    'Humor',
    'Empathy',
    'Ambition',
    'Loyalty',
    'Kindness',
    'Openness',
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _bioController.dispose();
    _occupationController.dispose();
    _promptAnswerController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    setState(() => _isSaving = true);

    try {
      final base = widget.existingProfile;

      final updated = UserModel(
        uid: widget.uid,
        email: widget.email,
        name: base?.name ?? 'New User',
        gender: base?.gender ?? 'Female',
        interestedIn: _interestedIn,
        datingGoals: _datingGoals,
        dob: base?.dob ?? DateTime(2003, 1, 1),
        photos: base?.photos ?? const [],
        isVerified: true,
        onboardingCompleted: true,
        occupation: _occupationController.text.trim().isEmpty
            ? 'Student'
            : _occupationController.text.trim(),
        interests: _selectedInterests,
        favInterest: _selectedInterests.isNotEmpty
            ? _selectedInterests.first
            : '',
        qualities: _selectedQualities,
        causes: const ['Mental Health', 'Education'],
        languages: const ['Indonesian', 'English'],
        bio: _bioController.text.trim().isEmpty
            ? 'Halo! Senang berkenalan di sini.'
            : _bioController.text.trim(),
        prompts: [
          {
            'section': 'About me',
            'question': _selectedPrompt,
            'answer': _promptAnswerController.text.trim().isEmpty
                ? 'Suka ngopi sambil ngobrol santai.'
                : _promptAnswerController.text.trim(),
          },
        ],
        aboutYou: {
          'Education': 'Undergraduate',
          'Looking for': _datingGoals,
        },
        moreAboutYou: const {
          'Zodiac': 'Leo',
          'Exercise': 'Sometimes',
        },
      );

      await ref.read(authRepositoryProvider).saveUserProfile(updated);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _nextStep(int totalSteps) {
    if (_step < totalSteps - 1) {
      setState(() => _step++);

      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _prevStep() {
    if (_step > 0) {
      setState(() => _step--);

      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = <Widget>[
      _buildStepOne(),
      _buildStepTwo(),
      _buildStepThree(),
    ];

    final totalSteps = steps.length;

    return Scaffold(
      appBar: AppBar(
        leading: _step > 0
            ? IconButton(
                onPressed: _isSaving ? null : _prevStep,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: Text('Lengkapi Profil (${_step + 1}/$totalSteps)'),
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_step + 1) / totalSteps,
            color: AppColors.primaryPink,
            backgroundColor: AppColors.softPink,
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: steps,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : () => _nextStep(totalSteps),
                child: Text(
                  _isSaving
                      ? 'Menyimpan...'
                      : _step < totalSteps - 1
                      ? 'Lanjut'
                      : 'Selesai & Masuk',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepOne() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Preferensi & Aktivitas',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        DropdownButtonFormField<String>(
          initialValue: _interestedIn,
          decoration: const InputDecoration(
            labelText: 'Tertarik Bertemu Dengan',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: 'Everyone',
              child: Text('Everyone'),
            ),
            DropdownMenuItem(
              value: 'Female',
              child: Text('Female'),
            ),
            DropdownMenuItem(
              value: 'Male',
              child: Text('Male'),
            ),
          ],
          onChanged: (String? value) {
            if (value != null) {
              setState(() => _interestedIn = value);
            }
          },
        ),

        const SizedBox(height: 16),

        DropdownButtonFormField<String>(
          initialValue: _datingGoals,
          decoration: const InputDecoration(
            labelText: 'Tujuan Hubungan',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: 'Relationship',
              child: Text('Relationship'),
            ),
            DropdownMenuItem(
              value: 'Something casual',
              child: Text('Something casual'),
            ),
            DropdownMenuItem(
              value: 'Still figuring it out',
              child: Text('Still figuring it out'),
            ),
          ],
          onChanged: (String? value) {
            if (value != null) {
              setState(() => _datingGoals = value);
            }
          },
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _occupationController,
          decoration: const InputDecoration(
            labelText: 'Pekerjaan / Jurusan',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Pilih Minat (Maks. 5)',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          children: _availableInterests.map((String item) {
            final selected = _selectedInterests.contains(item);

            return FilterChip(
              label: Text(item),
              selected: selected,
              selectedColor: AppColors.softPink,
              onSelected: (bool value) {
                setState(() {
                  if (value && _selectedInterests.length < 5) {
                    _selectedInterests.add(item);
                  } else {
                    _selectedInterests.remove(item);
                  }
                });
              },
            );
          }).toList(),
        ),

        const SizedBox(height: 20),

        const Text(
          'Kualitas yang Dicari (Maks. 3)',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          children: _availableQualities.map((String item) {
            final selected = _selectedQualities.contains(item);

            return FilterChip(
              label: Text(item),
              selected: selected,
              selectedColor: AppColors.softPink,
              onSelected: (bool value) {
                setState(() {
                  if (value && _selectedQualities.length < 3) {
                    _selectedQualities.add(item);
                  } else {
                    _selectedQualities.remove(item);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStepThree() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Bio & Prompt Profil',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),

        TextFormField(
          controller: _bioController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Tentang Kamu (Bio)',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        DropdownButtonFormField<String>(
          initialValue: _selectedPrompt,
          decoration: const InputDecoration(
            labelText: 'Pilih Pertanyaan Prompt',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: 'Two truths and a lie',
              child: Text('Two truths and a lie'),
            ),
            DropdownMenuItem(
              value: 'My ideal Sunday',
              child: Text('My ideal Sunday'),
            ),
          ],
          onChanged: (String? value) {
            if (value != null) {
              setState(() => _selectedPrompt = value);
            }
          },
        ),

        const SizedBox(height: 14),

        TextFormField(
          controller: _promptAnswerController,
          decoration: const InputDecoration(
            labelText: 'Jawaban Prompt',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}
