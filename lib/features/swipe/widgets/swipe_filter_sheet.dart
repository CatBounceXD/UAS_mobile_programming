import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/profile/data/onboarding_templates.dart';

class SwipeFilterCriteria {
  final String interestedIn;
  final int minAge;
  final int maxAge;
  final List<String> selectedInterests;
  final String? datingGoal;
  final bool verifiedOnly;

  const SwipeFilterCriteria({
    this.interestedIn = 'Everyone',
    this.minAge = 18,
    this.maxAge = 50,
    this.selectedInterests = const [],
    this.datingGoal,
    this.verifiedOnly = false,
  });

  bool get hasSecondaryFilters =>
      minAge != 18 ||
      maxAge != 50 ||
      selectedInterests.isNotEmpty ||
      (datingGoal != null && datingGoal!.isNotEmpty) ||
      verifiedOnly;

  int get activeFilterCount {
    var count = 0;
    if (minAge != 18 || maxAge != 50) count++;
    if (selectedInterests.isNotEmpty) count++;
    if (datingGoal != null && datingGoal!.isNotEmpty) count++;
    if (verifiedOnly) count++;
    return count;
  }

  SwipeFilterCriteria copyWith({
    String? interestedIn,
    int? minAge,
    int? maxAge,
    List<String>? selectedInterests,
    String? datingGoal,
    bool clearDatingGoal = false,
    bool? verifiedOnly,
  }) {
    return SwipeFilterCriteria(
      interestedIn: interestedIn ?? this.interestedIn,
      minAge: minAge ?? this.minAge,
      maxAge: maxAge ?? this.maxAge,
      selectedInterests: selectedInterests ?? this.selectedInterests,
      datingGoal: clearDatingGoal ? null : (datingGoal ?? this.datingGoal),
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SwipeFilterCriteria &&
        other.interestedIn == interestedIn &&
        other.minAge == minAge &&
        other.maxAge == maxAge &&
        listEquals(other.selectedInterests, selectedInterests) &&
        other.datingGoal == datingGoal &&
        other.verifiedOnly == verifiedOnly;
  }

  @override
  int get hashCode => Object.hash(
    interestedIn,
    minAge,
    maxAge,
    Object.hashAll(selectedInterests),
    datingGoal,
    verifiedOnly,
  );
}

class SwipeFilterBottomSheet extends StatefulWidget {
  final SwipeFilterCriteria initialFilter;
  final List<String> availableUserInterests;

  const SwipeFilterBottomSheet({
    required this.initialFilter,
    required this.availableUserInterests,
    super.key,
  });

  @override
  State<SwipeFilterBottomSheet> createState() => _SwipeFilterBottomSheetState();
}

class _SwipeFilterBottomSheetState extends State<SwipeFilterBottomSheet> {
  late SwipeFilterCriteria _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
  }

  bool get _hasUnsavedChanges => _draft != widget.initialFilter;

  Future<void> _handleClose() async {
    if (!_hasUnsavedChanges) {
      Navigator.of(context).pop();
      return;
    }

    final discard = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Buang perubahan filter?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Perubahan preferensi pencarian yang belum diterapkan akan hilang.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Lanjut Atur'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Buang'),
            ),
          ],
        );
      },
    );

    if (discard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _resetAll() {
    setState(() {
      _draft = SwipeFilterCriteria(
        interestedIn: _draft.interestedIn,
      );
    });
  }

  void _toggleInterest(String interest) {
    final updated = List<String>.from(_draft.selectedInterests);
    if (updated.contains(interest)) {
      updated.remove(interest);
    } else {
      updated.add(interest);
    }
    setState(() {
      _draft = _draft.copyWith(selectedInterests: updated);
    });
  }

  @override
  Widget build(BuildContext context) {
    final interestChoices = <String>{
      ...widget.availableUserInterests,
      'Kopi',
      'Musik',
      'Film',
      'Gaming',
      'Kuliner',
      'Traveling',
      'Fitness',
    }.toList();

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          _handleClose();
        }
      },
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.94,
        expand: false,
        builder: (BuildContext context, ScrollController scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.backgroundLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _handleClose,
                        icon: const Icon(Icons.close_rounded),
                      ),
                      const Expanded(
                        child: Text(
                          'Preferensi Pencarian',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkText,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _draft.hasSecondaryFilters
                            ? _resetAll
                            : null,
                        child: const Text(
                          'Reset',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    children: [
                      _FilterCard(
                        title: 'Siapa yang ingin kamu temui?',
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              {
                                'Everyone': 'Semua orang',
                                ...OnboardingTemplates.interestedInOptions,
                              }.entries.map((entry) {
                                final selected =
                                    _draft.interestedIn == entry.key;
                                return ChoiceChip(
                                  label: Text(entry.value),
                                  selected: selected,
                                  selectedColor: AppColors.softPink,
                                  checkmarkColor: AppColors.primaryPink,
                                  labelStyle: TextStyle(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? AppColors.primaryPink
                                        : AppColors.darkText,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      _draft = _draft.copyWith(
                                        interestedIn: entry.key,
                                      );
                                    });
                                  },
                                );
                              }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _FilterCard(
                        title: 'Rentang usia',
                        trailing: Text(
                          '${_draft.minAge} – ${_draft.maxAge} thn',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryPink,
                          ),
                        ),
                        child: RangeSlider(
                          values: RangeValues(
                            _draft.minAge.toDouble(),
                            _draft.maxAge.toDouble(),
                          ),
                          min: 18,
                          max: 60,
                          divisions: 42,
                          activeColor: AppColors.primaryPink,
                          inactiveColor: AppColors.softPink,
                          labels: RangeLabels(
                            '${_draft.minAge}',
                            '${_draft.maxAge}',
                          ),
                          onChanged: (RangeValues values) {
                            setState(() {
                              _draft = _draft.copyWith(
                                minAge: values.start.round(),
                                maxAge: values.end.round(),
                              );
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      _FilterCard(
                        title: 'Kesamaan minat (Opsional)',
                        subtitle: 'Tampilkan profil yang memiliki salah satu minat pilihanmu.',
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: interestChoices.map((interest) {
                            final selected = _draft.selectedInterests.contains(
                              interest,
                            );
                            return FilterChip(
                              label: Text(interest),
                              selected: selected,
                              selectedColor: AppColors.softPink,
                              checkmarkColor: AppColors.primaryPink,
                              labelStyle: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? AppColors.primaryPink
                                    : AppColors.darkText,
                              ),
                              onSelected: (_) => _toggleInterest(interest),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _FilterCard(
                        title: 'Tujuan hubungan (Opsional)',
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: OnboardingTemplates.lookingForOptions.map((
                            goal,
                          ) {
                            final selected = _draft.datingGoal == goal;
                            return ChoiceChip(
                              label: Text(goal),
                              selected: selected,
                              selectedColor: AppColors.softPink,
                              checkmarkColor: AppColors.primaryPink,
                              labelStyle: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? AppColors.primaryPink
                                    : AppColors.darkText,
                              ),
                              onSelected: (bool val) {
                                setState(() {
                                  _draft = val
                                      ? _draft.copyWith(datingGoal: goal)
                                      : _draft.copyWith(clearDatingGoal: true);
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _FilterCard(
                        title: 'Keamanan profil',
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: AppColors.primaryPink,
                          title: const Text(
                            'Hanya tampilkan profil terverifikasi',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          value: _draft.verifiedOnly,
                          onChanged: (bool val) {
                            setState(() {
                              _draft = _draft.copyWith(verifiedOnly: val);
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(_draft),
                        style: ElevatedButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Terapkan Filter',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FilterCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  const _FilterCard({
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
        border: Border.all(color: AppColors.softPink),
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
                    fontSize: 15.5,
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
