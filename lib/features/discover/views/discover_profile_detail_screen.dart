import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';

class DiscoverProfileDetailScreen extends StatelessWidget {
  final String userId;

  const DiscoverProfileDetailScreen({
    required this.userId,
    super.key,
  });

  List<String> _toList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList();
    }
    return [];
  }

  Map<String, dynamic> _toCleanMap(dynamic value) {
    if (value is Map) {
      final result = <String, dynamic>{};
      value.forEach((key, val) {
        final k = key.toString();
        if (k != 'showGender' &&
            val != null &&
            val.toString().trim().isNotEmpty) {
          result[k] = val;
        }
      });
      return result;
    }
    return {};
  }

  int _calculateAge(dynamic dob) {
    DateTime? birthDate;

    if (dob is Timestamp) {
      birthDate = dob.toDate();
    } else if (dob is DateTime) {
      birthDate = dob;
    } else if (dob is String) {
      birthDate = DateTime.tryParse(dob);
    }

    if (birthDate == null) return 0;

    final today = DateTime.now();
    int age = today.year - birthDate.year;

    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }

    return age;
  }

  Widget _buildSection(String title, List<String> items) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) {
              return Chip(
                label: Text(
                  item,
                  style: const TextStyle(
                    color: AppColors.primaryPink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                backgroundColor: AppColors.softPink,
                side: BorderSide.none,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(
    String title,
    Map<String, dynamic> items,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 12),
          ...items.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      entry.value.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppColors.darkText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptCard(dynamic prompt) {
    if (prompt is Map) {
      final question = prompt['question']?.toString().trim() ?? '';
      final answer = prompt['answer']?.toString().trim() ?? '';
      if (question.isEmpty && answer.isEmpty) return const SizedBox.shrink();

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.softPink.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primaryPink.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (question.isNotEmpty)
              Text(
                question,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryPink,
                ),
              ),
            if (question.isNotEmpty && answer.isNotEmpty)
              const SizedBox(height: 6),
            if (answer.isNotEmpty)
              Text(
                answer,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkText,
                  height: 1.4,
                ),
              ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(prompt.toString()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Profil'),
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryPink,
              ),
            );
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text('Profil tidak dapat ditemukan.'),
            );
          }

          final data = snapshot.data!.data()!;
          final name = data['name']?.toString() ?? 'Pengguna';
          final age = _calculateAge(data['dob']);
          final photos = _toList(data['photos']);
          final interests = _toList(data['interests']);
          final qualities = _toList(data['qualities']);
          final causes = _toList(data['causes']);
          final languages = _toList(data['languages']);
          final aboutYou = _toCleanMap(data['aboutYou']);
          final moreAboutYou = _toCleanMap(data['moreAboutYou']);
          final prompts = data['prompts'];

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 440,
                  width: double.infinity,
                  child: ProfilePhotoWidget(
                    photos: photos,
                    fallbackName: name,
                    width: double.infinity,
                    height: 440,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      age > 0 ? '$name, $age' : name,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (data['isVerified'] == true)
                    const Icon(
                      Icons.verified,
                      color: AppColors.primaryPink,
                      size: 25,
                    ),
                ],
              ),
              if ((data['occupation'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.work_outline,
                      size: 18,
                      color: AppColors.mutedText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        data['occupation'].toString(),
                        style: const TextStyle(
                          color: AppColors.mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if ((data['bio'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  data['bio'].toString(),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ],
              const SizedBox(height: 28),
              _buildInfoSection('Tentang aku', aboutYou),
              _buildInfoSection('Info lainnya', moreAboutYou),
              _buildSection('Minat', interests),
              _buildSection('Kualitas diri', qualities),
              _buildSection('Kepedulian', causes),
              _buildSection('Bahasa', languages),
              if (prompts is List && prompts.isNotEmpty) ...[
                const Text(
                  'Prompt profil',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkText,
                  ),
                ),
                const SizedBox(height: 12),
                ...prompts.map(_buildPromptCard),
              ],
            ],
          );
        },
      ),
    );
  }
}
