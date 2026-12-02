import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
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

  Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  int _calculateAge(dynamic dob) {
    DateTime? birthDate;

    if (dob is Timestamp) {
      birthDate = dob.toDate();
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
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) {
              return Chip(label: Text(item));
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
              fontSize: 20,
              fontWeight: FontWeight.bold,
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
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(entry.value.toString()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBFD),
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: const Color(0xFFFFFBFD),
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
              child: CircularProgressIndicator(),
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
          final name = data['name']?.toString() ?? 'Unknown';
          final age = _calculateAge(data['dob']);
          final photos = _toList(data['photos']);
          final interests = _toList(data['interests']);
          final qualities = _toList(data['qualities']);
          final causes = _toList(data['causes']);
          final languages = _toList(data['languages']);
          final aboutYou = _toMap(data['aboutYou']);
          final moreAboutYou = _toMap(data['moreAboutYou']);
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
                      color: Colors.blue,
                      size: 25,
                    ),
                ],
              ),

              if ((data['occupation'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.work_outline, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(data['occupation'].toString()),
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

              _buildInfoSection('About me', aboutYou),
              _buildInfoSection('More about me', moreAboutYou),
              _buildSection('Interests', interests),
              _buildSection('Qualities', qualities),
              _buildSection('Causes', causes),
              _buildSection('Languages', languages),

              if (prompts is List && prompts.isNotEmpty) ...[
                const Text(
                  'My prompts',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...prompts.map(
                  (prompt) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(prompt.toString()),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
