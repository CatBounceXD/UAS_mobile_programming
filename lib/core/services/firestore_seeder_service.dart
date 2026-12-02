import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

class FirestoreSeederService {
  final FirebaseFirestore _firestore;

  FirestoreSeederService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<void> ensureSeeded(String currentUid) async {
    final checkDoc =
        await _firestore.collection('users').doc('seed_user_01').get();
    if (checkDoc.exists) {
      return;
    }
    await seedDemoData(currentUid);
  }

  Future<void> seedDemoData(String currentUid) async {
    final batch = _firestore.batch();

    final dummyProfiles = <UserModel>[
      UserModel(
        uid: 'seed_user_01',
        email: 'nadia@demo.com',
        name: 'Nadia',
        gender: 'Female',
        dob: DateTime(2003, 4, 12),
        photos: const [],
        isVerified: true,
        onboardingCompleted: true,
        occupation: 'UI/UX Designer',
        distanceKm: 2,
        interests: const ['Coffee', 'Art', 'Movies', 'Photography'],
        favInterest: 'Coffee',
        causes: const ['Mental Health'],
        qualities: const ['Humor', 'Empathy', 'Kindness'],
        languages: const ['Indonesian', 'English'],
        bio: 'Pecinta kopi susu gula aren dan pameran seni akhir pekan.',
        prompts: const [
          {
            'section': 'About me',
            'question': 'My ideal Sunday',
            'answer': 'Ngopi pagi lalu hunting foto analog di kota tua.',
          },
        ],
        aboutYou: const {'Education': 'S1 Desain', 'Height': '162 cm'},
        moreAboutYou: const {'Zodiac': 'Aries'},
      ),
      UserModel(
        uid: 'seed_user_02',
        email: 'raka@demo.com',
        name: 'Raka',
        gender: 'Male',
        dob: DateTime(2002, 8, 20),
        photos: const [],
        isVerified: true,
        onboardingCompleted: true,
        occupation: 'Software Engineer',
        distanceKm: 4,
        interests: const ['Gaming', 'Fitness', 'Coffee', 'Music'],
        favInterest: 'Gaming',
        causes: const ['Environment'],
        qualities: const ['Ambition', 'Humor'],
        languages: const ['Indonesian', 'English'],
        bio: 'Ngoding siang hari, lari sore, dan cari teman diskusi seru.',
        prompts: const [
          {
            'section': 'About me',
            'question': 'Two truths and a lie',
            'answer': 'Pernah marathon 21K, bisa masak rendang, benci kopi.',
          },
        ],
        aboutYou: const {'Education': 'S1 Informatika', 'Height': '175 cm'},
        moreAboutYou: const {'Zodiac': 'Leo'},
      ),
      UserModel(
        uid: 'seed_user_03',
        email: 'clara@demo.com',
        name: 'Clara',
        gender: 'Female',
        dob: DateTime(2003, 11, 5),
        photos: const [],
        isVerified: true,
        onboardingCompleted: true,
        occupation: 'Architecture Student',
        distanceKm: 3,
        interests: const ['Travel', 'Foodie', 'Photography', 'Art'],
        favInterest: 'Travel',
        causes: const ['Education'],
        qualities: const ['Openness', 'Kindness'],
        languages: const ['Indonesian', 'English'],
        bio: 'Suka eksplor kafe tersembunyi dan koleksi buku desain.',
        prompts: const [
          {
            'section': 'About me',
            'question': 'My ideal Sunday',
            'answer': 'Brunch santai dan nonton film indie.',
          },
        ],
        aboutYou: const {'Education': 'S1 Arsitektur'},
        moreAboutYou: const {'Zodiac': 'Scorpio'},
      ),
      UserModel(
        uid: 'seed_user_04',
        email: 'dimas@demo.com',
        name: 'Dimas',
        gender: 'Male',
        dob: DateTime(2001, 2, 14),
        photos: const [],
        isVerified: false,
        onboardingCompleted: true,
        occupation: 'Product Analyst',
        distanceKm: 6,
        interests: const ['Music', 'Movies', 'Foodie'],
        favInterest: 'Music',
        causes: const ['Sustainability'],
        qualities: const ['Loyalty', 'Humor'],
        languages: const ['Indonesian'],
        bio: 'Penikmat konser musik indie dan kuliner kaki lima.',
        prompts: const [
          {
            'section': 'About me',
            'question': 'Two truths and a lie',
            'answer': 'Punya 3 kucing, bisa main gitar, takut ketinggian.',
          },
        ],
        aboutYou: const {'Education': 'S1 Manajemen'},
        moreAboutYou: const {'Zodiac': 'Aquarius'},
      ),
      UserModel(
        uid: 'seed_user_05',
        email: 'keisha@demo.com',
        name: 'Keisha',
        gender: 'Female',
        dob: DateTime(2004, 1, 28),
        photos: const [],
        isVerified: true,
        onboardingCompleted: true,
        occupation: 'Content Creator',
        distanceKm: 5,
        interests: const ['Foodie', 'Coffee', 'Travel', 'Music'],
        favInterest: 'Foodie',
        causes: const ['Animal Rights'],
        qualities: const ['Empathy', 'Humor', 'Openness'],
        languages: const ['Indonesian', 'English'],
        bio: 'Selalu siap diajak kulineran dadakan kapan saja.',
        prompts: const [
          {
            'section': 'About me',
            'question': 'My ideal Sunday',
            'answer': 'Coba resep pasta baru di rumah.',
          },
        ],
        aboutYou: const {'Education': 'S1 Komunikasi'},
        moreAboutYou: const {'Zodiac': 'Aquarius'},
      ),
      UserModel(
        uid: 'seed_user_06',
        email: 'leo@demo.com',
        name: 'Leo',
        gender: 'Male',
        dob: DateTime(2002, 6, 9),
        photos: const [],
        isVerified: true,
        onboardingCompleted: true,
        occupation: 'Data Scientist',
        distanceKm: 7,
        interests: const ['Fitness', 'Travel', 'Coffee'],
        favInterest: 'Fitness',
        causes: const ['Education'],
        qualities: const ['Ambition', 'Loyalty'],
        languages: const ['Indonesian', 'English'],
        bio: 'Suka badminton, hiking ringan, dan baca buku sci-fi.',
        prompts: const [
          {
            'section': 'About me',
            'question': 'My ideal Sunday',
            'answer': 'Main badminton pagi dan tidur siang.',
          },
        ],
        aboutYou: const {'Education': 'S1 Statistika'},
        moreAboutYou: const {'Zodiac': 'Gemini'},
      ),
    ];

    for (final profile in dummyProfiles) {
      final userRef = _firestore.collection('users').doc(profile.uid);
      batch.set(userRef, profile.toJson());
    }

    const likerIds = <String>['seed_user_03', 'seed_user_05'];
    for (final likerId in likerIds) {
      final swipeRef =
          _firestore.collection('swipes').doc('${likerId}_$currentUid');
      batch.set(swipeRef, {
        'fromUid': likerId,
        'toUid': currentUid,
        'action': 'like',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }
}