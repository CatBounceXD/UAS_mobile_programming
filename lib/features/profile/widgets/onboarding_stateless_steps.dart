import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/profile/data/onboarding_templates.dart';
import 'package:uas/features/profile/widgets/onboarding_step_scaffold.dart';

/// STEP 3: Gender
class GenderStepView extends StatelessWidget {
  final String selectedGender;
  final bool showOnProfile;
  final ValueChanged<String> onGenderChanged;
  final ValueChanged<bool> onShowChanged;
  final VoidCallback onNext;

  const GenderStepView({
    required this.selectedGender,
    required this.showOnProfile,
    required this.onGenderChanged,
    required this.onShowChanged,
    required this.onNext,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return OnboardingStepScaffold(
      title: 'Apa gendermu?',
      subtitle: 'Pilih identitas gender yang paling menggambarkan dirimu.',
      canProceed: selectedGender.isNotEmpty,
      onNext: onNext,
      child: ListView(
        children: [
          ...OnboardingTemplates.genderOptions.entries.map(
            (entry) => SelectableOptionTile(
              label: entry.value,
              isSelected: selectedGender == entry.key,
              onTap: () => onGenderChanged(entry.key),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.primaryPink,
            title: const Text(
              'Tampilkan di profilku',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            value: showOnProfile,
            onChanged: onShowChanged,
          ),
        ],
      ),
    );
  }
}

/// STEP 4: Siapa yang ingin kamu temui?
class InterestedInStepView extends StatelessWidget {
  final String interestedIn;
  final ValueChanged<String> onChanged;
  final VoidCallback onNext;

  const InterestedInStepView({
    required this.interestedIn,
    required this.onChanged,
    required this.onNext,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isEveryone = interestedIn == 'Everyone';

    return OnboardingStepScaffold(
      title: 'Siapa yang ingin kamu temui?',
      subtitle: 'Kamu bisa mengubah preferensi ini kapan saja.',
      canProceed: interestedIn.isNotEmpty,
      onNext: onNext,
      child: ListView(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: isEveryone ? AppColors.softPink : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.primaryPink,
              title: const Text(
                'Saya terbuka untuk berkencan dengan semua orang',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
              ),
              value: isEveryone,
              onChanged: (bool val) {
                onChanged(val ? 'Everyone' : 'Female');
              },
            ),
          ),
          const SizedBox(height: 16),
          ...OnboardingTemplates.interestedInOptions.entries.map(
            (entry) => SelectableOptionTile(
              label: entry.value,
              isSelected: isEveryone || interestedIn == entry.key,
              onTap: () => onChanged(entry.key),
            ),
          ),
        ],
      ),
    );
  }
}

/// STEP 5: Apa yang sedang kamu cari? (Maks. 2, bisa Lewati)
class HopingToFindStepView extends StatelessWidget {
  final List<String> selectedGoals;
  final ValueChanged<List<String>> onChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const HopingToFindStepView({
    required this.selectedGoals,
    required this.onChanged,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  void _toggleGoal(String goal) {
    final updated = List<String>.from(selectedGoals);
    if (updated.contains(goal)) {
      updated.remove(goal);
    } else if (updated.length < 2) {
      updated.add(goal);
    }
    onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingStepScaffold(
      title: 'Apa yang sedang kamu cari?',
      subtitle: 'Pilih hingga 2 tujuan hubungan. Kejujuran bikin lebih mudah.',
      canProceed: selectedGoals.isNotEmpty,
      onNext: onNext,
      onSkip: onSkip,
      child: ListView(
        children: OnboardingTemplates.lookingForOptions.map((goal) {
          final isSelected = selectedGoals.contains(goal);
          return SelectableOptionTile(
            label: goal,
            isSelected: isSelected,
            onTap: () => _toggleGoal(goal),
          );
        }).toList(),
      ),
    );
  }
}

/// STEP 6: Tinggi badan (Wheel picker, bisa Lewati)
class HeightPickerStepView extends StatelessWidget {
  final int selectedHeightCm;
  final ValueChanged<int> onHeightChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const HeightPickerStepView({
    required this.selectedHeightCm,
    required this.onHeightChanged,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  static const int _minCm = 140;
  static const int _maxCm = 210;

  @override
  Widget build(BuildContext context) {
    final initialIndex = (selectedHeightCm - _minCm).clamp(
      0,
      _maxCm - _minCm,
    );

    return OnboardingStepScaffold(
      title: 'Berapa tinggi badanmu?',
      subtitle: 'Geser untuk memilih tinggi badan dalam sentimeter.',
      canProceed: true,
      onNext: onNext,
      onSkip: onSkip,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primaryPink, width: 1.5),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: FixedExtentScrollController(initialItem: initialIndex),
            itemExtent: 52,
            perspective: 0.003,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (int index) {
              onHeightChanged(_minCm + index);
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: _maxCm - _minCm + 1,
              builder: (BuildContext context, int index) {
                final cm = _minCm + index;
                final isSelected = cm == selectedHeightCm;
                return Center(
                  child: Text(
                    '$cm cm',
                    style: TextStyle(
                      fontSize: isSelected ? 22 : 18,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primaryPink
                          : AppColors.mutedText,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// STEP 8: Gaya hidup & kebiasaan (Minum & Merokok, bisa Lewati)
class LifestyleStepView extends StatelessWidget {
  final String? drinking;
  final String? smoking;
  final ValueChanged<String?> onDrinkingChanged;
  final ValueChanged<String?> onSmokingChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const LifestyleStepView({
    required this.drinking,
    required this.smoking,
    required this.onDrinkingChanged,
    required this.onSmokingChanged,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return OnboardingStepScaffold(
      title: 'Gaya hidup & kebiasaan',
      subtitle: 'Bagikan kebiasaanmu supaya kecocokan makin akurat.',
      canProceed: drinking != null || smoking != null,
      onNext: onNext,
      onSkip: onSkip,
      child: ListView(
        children: [
          _ChoiceChipGroup(
            heading: '🍷 Minum alkohol',
            options: OnboardingTemplates.drinkingOptions,
            selectedValue: drinking,
            onSelected: onDrinkingChanged,
          ),
          const SizedBox(height: 24),
          _ChoiceChipGroup(
            heading: '🚬 Merokok',
            options: OnboardingTemplates.smokingOptions,
            selectedValue: smoking,
            onSelected: onSmokingChanged,
          ),
        ],
      ),
    );
  }
}

/// STEP 9: Keluarga & rencana anak (bisa Lewati)
class FamilyPlanStepView extends StatelessWidget {
  final String? haveKids;
  final String? kidsPlan;
  final ValueChanged<String?> onHaveKidsChanged;
  final ValueChanged<String?> onKidsPlanChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const FamilyPlanStepView({
    required this.haveKids,
    required this.kidsPlan,
    required this.onHaveKidsChanged,
    required this.onKidsPlanChanged,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return OnboardingStepScaffold(
      title: 'Keluarga & rencana anak',
      subtitle: 'Ceritakan pandanganmu tentang keluarga.',
      canProceed: haveKids != null || kidsPlan != null,
      onNext: onNext,
      onSkip: onSkip,
      child: ListView(
        children: [
          _ChoiceChipGroup(
            heading: '👶 Status anak',
            options: OnboardingTemplates.haveKidsOptions,
            selectedValue: haveKids,
            onSelected: onHaveKidsChanged,
          ),
          const SizedBox(height: 24),
          _ChoiceChipGroup(
            heading: '🍼 Rencana memiliki anak',
            options: OnboardingTemplates.kidsPlanOptions,
            selectedValue: kidsPlan,
            onSelected: onKidsPlanChanged,
          ),
        ],
      ),
    );
  }
}

/// STEP 10: Agama & Politik (bisa Lewati)
class ValuesStepView extends StatelessWidget {
  final String? religion;
  final String? politics;
  final ValueChanged<String?> onReligionChanged;
  final ValueChanged<String?> onPoliticsChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const ValuesStepView({
    required this.religion,
    required this.politics,
    required this.onReligionChanged,
    required this.onPoliticsChanged,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return OnboardingStepScaffold(
      title: 'Hal penting dalam hidupmu',
      subtitle: 'Pilih keyakinan atau pandangan yang ingin kamu tampilkan.',
      canProceed: religion != null || politics != null,
      onNext: onNext,
      onSkip: onSkip,
      child: ListView(
        children: [
          _ChoiceChipGroup(
            heading: '🙏 Agama / Kepercayaan',
            options: OnboardingTemplates.religionOptions,
            selectedValue: religion,
            onSelected: onReligionChanged,
          ),
          const SizedBox(height: 24),
          _ChoiceChipGroup(
            heading: '🏛️ Pandangan politik',
            options: OnboardingTemplates.politicsOptions,
            selectedValue: politics,
            onSelected: onPoliticsChanged,
          ),
        ],
      ),
    );
  }
}

/// STEP 12: Upload Foto Grid 6 Slot (Minimal 1 foto)
class PhotoGridStepView extends StatelessWidget {
  final List<String> photos;
  final bool isUploading;
  final VoidCallback onAddPhoto;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onNext;

  const PhotoGridStepView({
    required this.photos,
    required this.isUploading,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onNext,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return OnboardingStepScaffold(
      title: 'Tambahkan foto terbaikmu',
      subtitle: 'Unggah minimal 1 foto untuk melanjutkan (maksimal 6 foto).',
      canProceed: photos.isNotEmpty && !isUploading,
      onNext: onNext,
      child: Column(
        children: [
          if (isUploading)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(
                color: AppColors.primaryPink,
                backgroundColor: AppColors.softPink,
              ),
            ),
          Expanded(
            child: GridView.builder(
              itemCount: 6,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (BuildContext context, int index) {
                final hasPhoto = index < photos.length;
                if (hasPhoto) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ProfilePhotoWidget(
                        photos: [photos[index]],
                        fallbackName: 'U',
                        borderRadius: BorderRadius.circular(16),
                      ),
                      if (index == 0)
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryPink,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Utama',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: GestureDetector(
                          onTap: () => onRemovePhoto(index),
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
                  );
                }

                return GestureDetector(
                  onTap: isUploading ? null : onAddPhoto,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.softPink.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primaryPink.withValues(alpha: 0.45),
                        width: 1.3,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.add_circle_outline_rounded,
                          color: AppColors.primaryPink,
                          size: 28,
                        ),
                        if (index == 0) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'Utama',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryPink,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// STEP 13: Pedoman Komunitas ("Keren itu bersikap baik")
class GuidelinesStepView extends StatelessWidget {
  final bool isSaving;
  final VoidCallback onAccept;

  const GuidelinesStepView({
    required this.isSaving,
    required this.onAccept,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppColors.softPink,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: AppColors.primaryPink,
              size: 32,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Keren itu bersikap baik',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'BeeNee dibangun untuk ruang kenalan yang aman, jujur, dan saling menghargai.',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.mutedText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          const _GuidelineItem(
            icon: Icons.verified_user_outlined,
            title: 'Jadilah dirimu sendiri',
            description: 'Gunakan foto dan informasi asli milikmu.',
          ),
          const SizedBox(height: 16),
          const _GuidelineItem(
            icon: Icons.handshake_outlined,
            title: 'Saling menghormati',
            description:
                'Perlakukan setiap orang dengan sopan dalam setiap percakapan.',
          ),
          const SizedBox(height: 16),
          const _GuidelineItem(
            icon: Icons.shield_outlined,
            title: 'Jaga keamanan bersama',
            description:
                'Laporkan perilaku tidak pantas agar komunitas tetap nyaman.',
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: isSaving ? null : onAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPink,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Saya setuju',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceChipGroup extends StatelessWidget {
  final String heading;
  final List<String> options;
  final String? selectedValue;
  final ValueChanged<String?> onSelected;

  const _ChoiceChipGroup({
    required this.heading,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.darkText,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = selectedValue == option;
            return ChoiceChip(
              label: Text(option),
              selected: isSelected,
              selectedColor: AppColors.softPink,
              checkmarkColor: AppColors.primaryPink,
              labelStyle: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primaryPink : AppColors.darkText,
              ),
              side: BorderSide(
                color: isSelected
                    ? AppColors.primaryPink
                    : Colors.grey.shade300,
              ),
              onSelected: (bool selected) {
                onSelected(selected ? option : null);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _GuidelineItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _GuidelineItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primaryPink, size: 24),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkText,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.mutedText,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
