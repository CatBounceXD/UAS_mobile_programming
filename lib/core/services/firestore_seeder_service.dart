import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

class FirestoreSeederService {
  final FirebaseFirestore _firestore;

  FirestoreSeederService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const List<String> _demoIncomingUids = [
    'seed_user_03',
    'seed_user_05',
  ];

  Future<void> ensureSeeded(String currentUid) async {
    final checkUserDoc = await _firestore
        .collection('users')
        .doc('seed_user_01')
        .get();

    final incomingLikesSnap = await _firestore
        .collection('swipes')
        .where('toUid', isEqualTo: currentUid)
        .get();

    final outgoingSwipesSnap = await _firestore
        .collection('swipes')
        .where('fromUid', isEqualTo: currentUid)
        .get();

    final swipedIds = outgoingSwipesSnap.docs
        .map((d) => d.data()['toUid']?.toString() ?? '')
        .toSet();

    final hasUnansweredIncoming = incomingLikesSnap.docs.any((doc) {
      final fromUid = doc.data()['fromUid']?.toString() ?? '';
      return fromUid.isNotEmpty && !swipedIds.contains(fromUid);
    });

    final existingMatchesSnap = await _firestore
        .collection('matches')
        .where('users', arrayContains: currentUid)
        .limit(1)
        .get();

    final shouldSeedUsers = !checkUserDoc.exists;
    final shouldSeedLikes =
        currentUid.isNotEmpty &&
        (!checkUserDoc.exists ||
            (!hasUnansweredIncoming && existingMatchesSnap.docs.isEmpty));

    if (!shouldSeedUsers && !shouldSeedLikes) {
      return;
    }

    await seedDemoData(
      currentUid,
      seedUsers: shouldSeedUsers,
      seedIncomingLikes: shouldSeedLikes,
    );
  }

  Future<void> seedDemoData(
    String currentUid, {
    bool seedUsers = true,
    bool seedIncomingLikes = true,
  }) async {
    final batch = _firestore.batch();

    if (seedUsers) {
      final dummyProfiles = <UserModel>[
        UserModel(
          uid: 'seed_user_01',
          email: 'nadia@demo.com',
          name: 'Nadia',
          gender: 'Female',
          interestedIn: 'Everyone',
          datingGoals: 'Hubungan jangka panjang',
          dob: DateTime(2003, 4, 12),
          photos: const [],
          isVerified: true,
          onboardingCompleted: true,
          occupation: 'Desainer UI/UX',
          distanceKm: 2,
          interests: const ['Kopi', 'Seni & Museum', 'Film', 'Fotografi'],
          favInterest: 'Kopi',
          causes: const ['Kesehatan Mental'],
          qualities: const ['Humoris', 'Empati', 'Baik hati'],
          languages: const ['Indonesia', 'Inggris'],
          bio: 'Pecinta kopi susu gula aren dan pameran seni akhir pekan.',
          prompts: const [
            {
              'section': 'Tentang aku',
              'question': 'Hari Minggu idealku adalah...',
              'answer': 'Ngopi pagi lalu hunting foto analog di kota tua.',
            },
          ],
          aboutYou: const {
            'Pendidikan': 'S1 Desain',
            'Tinggi badan': '162 cm',
            'Tujuan hubungan': 'Hubungan jangka panjang',
          },
          moreAboutYou: const {
            'Minum alkohol': 'Sesekali dalam acara sosial',
            'Merokok': 'Tidak merokok',
            'Rencana anak': 'Ingin punya anak',
          },
        ),
        UserModel(
          uid: 'seed_user_02',
          email: 'raka@demo.com',
          name: 'Raka',
          gender: 'Male',
          interestedIn: 'Everyone',
          datingGoals: 'Serius, tapi santai dulu',
          dob: DateTime(2002, 8, 20),
          photos: const [],
          isVerified: true,
          onboardingCompleted: true,
          occupation: 'Software Engineer',
          distanceKm: 4,
          interests: const ['Gaming', 'Fitness', 'Kopi', 'Musik'],
          favInterest: 'Gaming',
          causes: const ['Lingkungan'],
          qualities: const ['Ambisius', 'Humoris'],
          languages: const ['Indonesia', 'Inggris'],
          bio: 'Ngoding siang hari, lari sore, dan cari teman diskusi seru.',
          prompts: const [
            {
              'section': 'Tentang aku',
              'question': 'Dua kebenaran dan satu kebohongan',
              'answer': 'Pernah marathon 21K, bisa masak rendang, benci kopi.',
            },
          ],
          aboutYou: const {
            'Pendidikan': 'S1 Informatika',
            'Tinggi badan': '175 cm',
            'Tujuan hubungan': 'Serius, tapi santai dulu',
          },
          moreAboutYou: const {
            'Minum alkohol': 'Tidak minum alkohol',
            'Merokok': 'Tidak merokok',
            'Rencana anak': 'Terbuka untuk kemungkinan',
          },
        ),
        UserModel(
          uid: 'seed_user_03',
          email: 'clara@demo.com',
          name: 'Clara',
          gender: 'Female',
          interestedIn: 'Everyone',
          datingGoals: 'Hubungan jangka panjang',
          dob: DateTime(2003, 11, 5),
          photos: const [],
          isVerified: true,
          onboardingCompleted: true,
          occupation: 'Mahasiswa Arsitektur',
          distanceKm: 3,
          interests: const [
            'Traveling',
            'Kuliner',
            'Fotografi',
            'Seni & Museum',
          ],
          favInterest: 'Traveling',
          causes: const ['Pendidikan'],
          qualities: const ['Terbuka', 'Baik hati'],
          languages: const ['Indonesia', 'Inggris'],
          bio: 'Suka eksplor kafe tersembunyi dan koleksi buku desain.',
          prompts: const [
            {
              'section': 'Kencan ideal',
              'question': 'Ide kencan pertama impianku...',
              'answer': 'Brunch santai lalu jalan sore keliling galeri seni.',
            },
          ],
          aboutYou: const {
            'Pendidikan': 'S1 Arsitektur',
            'Tinggi badan': '165 cm',
            'Tujuan hubungan': 'Hubungan jangka panjang',
          },
          moreAboutYou: const {
            'Minum alkohol': 'Jarang',
            'Merokok': 'Tidak merokok',
          },
        ),
        UserModel(
          uid: 'seed_user_04',
          email: 'dimas@demo.com',
          name: 'Dimas',
          gender: 'Male',
          interestedIn: 'Everyone',
          datingGoals: 'Teman baru',
          dob: DateTime(2001, 2, 14),
          photos: const [],
          isVerified: false,
          onboardingCompleted: true,
          occupation: 'Product Analyst',
          distanceKm: 6,
          interests: const ['Musik', 'Film', 'Kuliner'],
          favInterest: 'Musik',
          causes: const ['Keberlanjutan'],
          qualities: const ['Setia', 'Humoris'],
          languages: const ['Indonesia'],
          bio: 'Penikmat konser musik indie dan kuliner kaki lima.',
          prompts: const [
            {
              'section': 'Seru-seruan',
              'question': 'Makanan yang nggak pernah bikin bosan...',
              'answer': 'Nasi goreng tek-tek tengah malam habis nonton konser.',
            },
          ],
          aboutYou: const {
            'Pendidikan': 'S1 Manajemen',
            'Tinggi badan': '172 cm',
            'Tujuan hubungan': 'Teman baru',
          },
          moreAboutYou: const {
            'Minum alkohol': 'Sesekali dalam acara sosial',
            'Merokok': 'Merokok saat nongkrong',
          },
        ),
        UserModel(
          uid: 'seed_user_05',
          email: 'keisha@demo.com',
          name: 'Keisha',
          gender: 'Female',
          interestedIn: 'Everyone',
          datingGoals: 'Serius, tapi santai dulu',
          dob: DateTime(2004, 1, 28),
          photos: const [],
          isVerified: true,
          onboardingCompleted: true,
          occupation: 'Content Creator',
          distanceKm: 5,
          interests: const ['Kuliner', 'Kopi', 'Traveling', 'Musik'],
          favInterest: 'Kuliner',
          causes: const ['Hak Hewan'],
          qualities: const ['Empati', 'Humoris', 'Terbuka'],
          languages: const ['Indonesia', 'Inggris'],
          bio: 'Selalu siap diajak kulineran dadakan kapan saja.',
          prompts: const [
            {
              'section': 'Tentang aku',
              'question': 'Hari Minggu idealku adalah...',
              'answer': 'Coba resep pasta baru di rumah sambil dengar musik.',
            },
          ],
          aboutYou: const {
            'Pendidikan': 'S1 Komunikasi',
            'Tinggi badan': '160 cm',
            'Tujuan hubungan': 'Serius, tapi santai dulu',
          },
          moreAboutYou: const {
            'Minum alkohol': 'Tidak minum alkohol',
            'Merokok': 'Tidak merokok',
          },
        ),
        UserModel(
          uid: 'seed_user_06',
          email: 'leo@demo.com',
          name: 'Leo',
          gender: 'Male',
          interestedIn: 'Everyone',
          datingGoals: 'Pasangan hidup',
          dob: DateTime(2002, 6, 9),
          photos: const [],
          isVerified: true,
          onboardingCompleted: true,
          occupation: 'Data Scientist',
          distanceKm: 7,
          interests: const ['Fitness', 'Traveling', 'Kopi', 'Hiking'],
          favInterest: 'Fitness',
          causes: const ['Pendidikan'],
          qualities: const ['Ambisius', 'Setia'],
          languages: const ['Indonesia', 'Inggris'],
          bio: 'Suka badminton, hiking ringan, dan baca buku fiksi ilmiah.',
          prompts: const [
            {
              'section': 'Yang aku cari',
              'question': 'Green flag terbesar buatku adalah...',
              'answer': 'Komunikasi yang jujur dan mau saling mendengarkan.',
            },
          ],
          aboutYou: const {
            'Pendidikan': 'S1 Statistika',
            'Tinggi badan': '178 cm',
            'Tujuan hubungan': 'Pasangan hidup',
          },
          moreAboutYou: const {
            'Minum alkohol': 'Jarang',
            'Merokok': 'Tidak merokok',
            'Rencana anak': 'Ingin punya anak',
          },
        ),
      ];

      for (final profile in dummyProfiles) {
        final userRef = _firestore.collection('users').doc(profile.uid);
        batch.set(userRef, profile.toJson());
      }
    }

    if (seedIncomingLikes && currentUid.isNotEmpty) {
      for (final demoUid in _demoIncomingUids) {
        batch.delete(
          _firestore.collection('swipes').doc('${currentUid}_$demoUid'),
        );
      }

      batch.set(
        _firestore.collection('swipes').doc('seed_user_03_$currentUid'),
        {
          'fromUid': 'seed_user_03',
          'toUid': currentUid,
          'action': 'like',
          'note': 'Suka banget sama vibe profilmu, salam kenal!',
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
      batch.set(
        _firestore.collection('swipes').doc('seed_user_05_$currentUid'),
        {
          'fromUid': 'seed_user_05',
          'toUid': currentUid,
          'action': 'like',
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    }

    await batch.commit();
  }
}
