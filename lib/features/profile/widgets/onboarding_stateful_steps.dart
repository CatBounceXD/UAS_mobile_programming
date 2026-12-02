import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/profile/data/onboarding_templates.dart';
import 'package:uas/features/profile/widgets/onboarding_step_scaffold.dart';

/// STEP 1: Nama Depan
class FirstNameStepView extends StatefulWidget {
  final String initialName;
  final ValueChanged<String> onSubmitted;

  const FirstNameStepView({
    required this.initialName,
    required this.onSubmitted,
    super.key,
  });

  @override
  State<FirstNameStepView> createState() => _FirstNameStepViewState();
}

class _FirstNameStepViewState extends State<FirstNameStepView> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = _controller.text.trim();
    return OnboardingStepScaffold(
      title: 'Siapa nama depanmu?',
      subtitle: 'Nama ini akan tampil di profilmu dan tidak bisa diubah nanti.',
      canProceed: trimmed.length >= 2,
      onNext: () => widget.onSubmitted(trimmed),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.words,
            autofocus: true,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Masukkan nama depan',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primaryPink,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// STEP 2: Tanggal Lahir (Kotak Hari / Bulan / Tahun + Pop-up Konfirmasi Usia)
class BirthdayStepView extends StatefulWidget {
  final DateTime? initialDob;
  final ValueChanged<DateTime> onConfirmed;

  const BirthdayStepView({
    required this.initialDob,
    required this.onConfirmed,
    super.key,
  });

  @override
  State<BirthdayStepView> createState() => _BirthdayStepViewState();
}

class _BirthdayStepViewState extends State<BirthdayStepView> {
  late final TextEditingController _dayCtrl;
  late final TextEditingController _monthCtrl;
  late final TextEditingController _yearCtrl;

  final _dayFocus = FocusNode();
  final _monthFocus = FocusNode();
  final _yearFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final dob = widget.initialDob;
    _dayCtrl = TextEditingController(
      text: dob != null ? dob.day.toString().padLeft(2, '0') : '',
    );
    _monthCtrl = TextEditingController(
      text: dob != null ? dob.month.toString().padLeft(2, '0') : '',
    );
    _yearCtrl = TextEditingController(
      text: dob != null ? dob.year.toString() : '',
    );
    _dayCtrl.addListener(() => setState(() {}));
    _monthCtrl.addListener(() => setState(() {}));
    _yearCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _dayCtrl.dispose();
    _monthCtrl.dispose();
    _yearCtrl.dispose();
    _dayFocus.dispose();
    _monthFocus.dispose();
    _yearFocus.dispose();
    super.dispose();
  }

  DateTime? _parseValidDob() {
    final d = int.tryParse(_dayCtrl.text);
    final m = int.tryParse(_monthCtrl.text);
    final y = int.tryParse(_yearCtrl.text);
    if (d == null || m == null || y == null) return null;
    if (_yearCtrl.text.length < 4 || y < 1940 || y > DateTime.now().year) {
      return null;
    }
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;

    final candidate = DateTime(y, m, d);
    if (candidate.year != y || candidate.month != m || candidate.day != d) {
      return null;
    }
    return candidate;
  }

  int _calculateAge(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }

  Future<void> _handleNext() async {
    final dob = _parseValidDob();
    if (dob == null) return;

    final age = _calculateAge(dob);
    if (age < 18) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Usia minimal untuk menggunakan BeeNee adalah 18 tahun.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Kamu berusia $age tahun',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Pastikan usiamu sudah benar karena tanggal lahir tidak bisa diubah setelah akun dibuat.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Ubah',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPink,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: const Text('Konfirmasi'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      widget.onConfirmed(dob);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parseValidDob();

    return OnboardingStepScaffold(
      title: 'Kapan tanggal lahirmu?',
      subtitle:
          'Kami hanya menampilkan usiamu di profil, bukan tanggal lahirmu.',
      canProceed: parsed != null,
      onNext: _handleNext,
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: _DatePartField(
              controller: _dayCtrl,
              focusNode: _dayFocus,
              label: 'Hari',
              hint: 'HH',
              maxLength: 2,
              onChanged: (val) {
                if (val.length == 2) _monthFocus.requestFocus();
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: _DatePartField(
              controller: _monthCtrl,
              focusNode: _monthFocus,
              label: 'Bulan',
              hint: 'BB',
              maxLength: 2,
              onChanged: (val) {
                if (val.length == 2) _yearFocus.requestFocus();
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: _DatePartField(
              controller: _yearCtrl,
              focusNode: _yearFocus,
              label: 'Tahun',
              hint: 'TTTT',
              maxLength: 4,
              onChanged: (_) {},
            ),
          ),
        ],
      ),
    );
  }
}

class _DatePartField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final String hint;
  final int maxLength;
  final ValueChanged<String> onChanged;

  const _DatePartField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hint,
    required this.maxLength,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedText,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(maxLength),
          ],
          onChanged: onChanged,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.primaryPink,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// STEP 7: Minat (Pencarian + Chip ber-emoji, maks. 5)
class InterestsStepView extends StatefulWidget {
  final List<String> selectedInterests;
  final ValueChanged<List<String>> onChanged;
  final VoidCallback onNext;

  const InterestsStepView({
    required this.selectedInterests,
    required this.onChanged,
    required this.onNext,
    super.key,
  });

  @override
  State<InterestsStepView> createState() => _InterestsStepViewState();
}

class _InterestsStepViewState extends State<InterestsStepView> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleInterest(String label) {
    final updated = List<String>.from(widget.selectedInterests);
    if (updated.contains(label)) {
      updated.remove(label);
    } else if (updated.length < 5) {
      updated.add(label);
    }
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = OnboardingTemplates.interestOptions.where((item) {
      if (_query.isEmpty) return true;
      return item.label.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return OnboardingStepScaffold(
      title: 'Pilih 5 hal yang paling kamu sukai',
      subtitle:
          '${widget.selectedInterests.length}/5 dipilih — bantu kami menemukan kecocokan.',
      canProceed: widget.selectedInterests.isNotEmpty,
      onNext: widget.onNext,
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (val) => setState(() => _query = val.trim()),
            decoration: InputDecoration(
              hintText: 'Cari minat...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 10,
                children: filtered.map((item) {
                  final isSelected = widget.selectedInterests.contains(
                    item.label,
                  );
                  return FilterChip(
                    label: Text('${item.emoji} ${item.label}'),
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
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.primaryPink
                          : Colors.grey.shade300,
                    ),
                    onSelected: (_) => _toggleInterest(item.label),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// STEP 11: 3 Profile Prompts (Modal Kategori + Jawaban Maks. 160 Karakter)
class PromptsStepView extends StatefulWidget {
  final List<Map<String, String>> prompts;
  final ValueChanged<List<Map<String, String>>> onChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const PromptsStepView({
    required this.prompts,
    required this.onChanged,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  @override
  State<PromptsStepView> createState() => _PromptsStepViewState();
}

class _PromptsStepViewState extends State<PromptsStepView> {
  static const List<String> _slotLabels = [
    'Prompt pertama',
    'Prompt kedua',
    'Prompt ketiga',
  ];

  Future<void> _openPromptSlot(int slotIndex) async {
    final existing = slotIndex < widget.prompts.length
        ? widget.prompts[slotIndex]
        : null;

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PromptEditorBottomSheet(initialPrompt: existing),
    );

    if (result == null) return;

    final updated = List<Map<String, String>>.from(widget.prompts);
    if (slotIndex < updated.length) {
      updated[slotIndex] = result;
    } else {
      updated.add(result);
    }
    widget.onChanged(updated);
  }

  void _removePrompt(int slotIndex) {
    if (slotIndex >= widget.prompts.length) return;
    final updated = List<Map<String, String>>.from(widget.prompts)
      ..removeAt(slotIndex);
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingStepScaffold(
      title: 'Tulis 3 prompt profil',
      subtitle: 'Ceritakan kepribadianmu lewat jawaban singkat.',
      canProceed: widget.prompts.isNotEmpty,
      onNext: widget.onNext,
      onSkip: widget.onSkip,
      child: ListView.separated(
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (BuildContext context, int index) {
          final hasPrompt = index < widget.prompts.length;
          final prompt = hasPrompt ? widget.prompts[index] : null;

          return InkWell(
            onTap: () => _openPromptSlot(index),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: hasPrompt ? AppColors.softPink : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: hasPrompt
                      ? AppColors.primaryPink
                      : Colors.grey.shade300,
                  width: hasPrompt ? 1.5 : 1.1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: hasPrompt
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                prompt!['question'] ?? '',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryPink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                prompt['answer'] ?? '',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkText,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            _slotLabels[index],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedText,
                            ),
                          ),
                  ),
                  if (hasPrompt)
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => _removePrompt(index),
                    )
                  else
                    const Icon(
                      Icons.add_circle_outline,
                      color: AppColors.primaryPink,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PromptEditorBottomSheet extends StatefulWidget {
  final Map<String, String>? initialPrompt;

  const _PromptEditorBottomSheet({this.initialPrompt});

  @override
  State<_PromptEditorBottomSheet> createState() =>
      _PromptEditorBottomSheetState();
}

class _PromptEditorBottomSheetState extends State<_PromptEditorBottomSheet> {
  late String _selectedCategory;
  String? _selectedQuestion;
  late final TextEditingController _answerCtrl;

  @override
  void initState() {
    super.initState();
    final categories = OnboardingTemplates.promptCategories.keys.toList();
    _selectedCategory = widget.initialPrompt?['section'] ?? categories.first;
    _selectedQuestion = widget.initialPrompt?['question'];
    _answerCtrl = TextEditingController(
      text: widget.initialPrompt?['answer'] ?? '',
    );
    _answerCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = OnboardingTemplates.promptCategories.keys.toList();
    final questions =
        OnboardingTemplates.promptCategories[_selectedCategory] ?? const [];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedQuestion == null ? 'Pilih Prompt' : 'Tulis Jawaban',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          if (_selectedQuestion == null) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int index) {
                  final cat = categories[index];
                  final isSelected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.softPink,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            ...questions.map(
              (q) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  q,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primaryPink,
                ),
                onTap: () => setState(() => _selectedQuestion = q),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              _selectedQuestion!,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryPink,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _answerCtrl,
              maxLength: 160,
              maxLines: 3,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Tulis jawabanmu di sini...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() => _selectedQuestion = null),
                  child: const Text('Ganti pertanyaan'),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _answerCtrl.text.trim().isEmpty
                      ? null
                      : () {
                          Navigator.of(context).pop({
                            'section': _selectedCategory,
                            'question': _selectedQuestion!,
                            'answer': _answerCtrl.text.trim(),
                          });
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPink,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
