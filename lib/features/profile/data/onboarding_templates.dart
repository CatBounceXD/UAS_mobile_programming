class InterestOption {
  final String label;
  final String emoji;

  const InterestOption({
    required this.label,
    required this.emoji,
  });
}

class OnboardingTemplates {
  const OnboardingTemplates._();

  /// Value disimpan ke database tetap 'Female'/'Male'/'Nonbinary' agar kompatibel
  /// dengan seeder, sementara label ditampilkan dalam Bahasa Indonesia.
  static const Map<String, String> genderOptions = {
    'Female': 'Perempuan',
    'Male': 'Laki-laki',
    'Nonbinary': 'Non-biner',
  };

  static const Map<String, String> interestedInOptions = {
    'Male': 'Laki-laki',
    'Female': 'Perempuan',
    'Nonbinary': 'Non-biner',
  };

  static const List<String> lookingForOptions = [
    'Hubungan jangka panjang',
    'Pasangan hidup',
    'Serius, tapi santai dulu',
    'Santai & menyenangkan',
    'Teman baru',
    'Masih mencari tahu',
  ];

  static const List<InterestOption> interestOptions = [
    InterestOption(label: 'Kopi', emoji: '☕'),
    InterestOption(label: 'Film', emoji: '🎬'),
    InterestOption(label: 'Musik', emoji: '🎵'),
    InterestOption(label: 'Traveling', emoji: '✈️'),
    InterestOption(label: 'Gaming', emoji: '🎮'),
    InterestOption(label: 'Fitness', emoji: '💪'),
    InterestOption(label: 'Kuliner', emoji: '🍜'),
    InterestOption(label: 'Fotografi', emoji: '📷'),
    InterestOption(label: 'Seni & Museum', emoji: '🎨'),
    InterestOption(label: 'Membaca', emoji: '📚'),
    InterestOption(label: 'Memasak', emoji: '🍳'),
    InterestOption(label: 'Kucing', emoji: '🐱'),
    InterestOption(label: 'Anjing', emoji: '🐶'),
    InterestOption(label: 'Konser', emoji: '🎤'),
    InterestOption(label: 'Hiking', emoji: '🥾'),
    InterestOption(label: 'Anime', emoji: '⛩️'),
    InterestOption(label: 'Board Games', emoji: '🎲'),
    InterestOption(label: 'Kafe Hopping', emoji: '🥐'),
  ];

  static const List<String> drinkingOptions = [
    'Sering',
    'Sesekali dalam acara sosial',
    'Jarang',
    'Tidak minum alkohol',
    'Tidak ingin minum',
  ];

  static const List<String> smokingOptions = [
    'Merokok saat nongkrong',
    'Merokok secara rutin',
    'Tidak merokok',
    'Sedang berusaha berhenti',
  ];

  static const List<String> haveKidsOptions = [
    'Punya anak',
    'Tidak punya anak',
  ];

  static const List<String> kidsPlanOptions = [
    'Ingin punya anak',
    'Tidak ingin punya anak',
    'Terbuka untuk kemungkinan',
    'Belum yakin',
  ];

  static const List<String> religionOptions = [
    'Islam',
    'Kristen',
    'Katolik',
    'Hindu',
    'Buddha',
    'Konghucu',
    'Agnostik',
    'Atheis',
    'Spiritual',
    'Lainnya',
  ];

  static const List<String> politicsOptions = [
    'Apolitis',
    'Moderat',
    'Progresif',
    'Konservatif',
    'Lainnya',
  ];

  /// ==========================================================================
  /// TEMPLATE KATEGORI & PERTANYAAN PROFILE PROMPTS
  /// Cara menambah sendiri:
  /// 1. Tambahkan key baru untuk nama tab kategori (contoh: 'Hobi & Gaya Hidup': [...])
  /// 2. Tambahkan string pertanyaan di dalam list kategori tersebut.
  /// ==========================================================================
  static const Map<String, List<String>> promptCategories = {
    'Tentang aku': [
      'Dua kebenaran dan satu kebohongan',
      'Hari Minggu idealku adalah...',
      'Hal sederhana yang langsung bikin aku bahagia...',
    ],
    'Seru-seruan': [
      'Opini tidak populer yang aku yakini...',
      'Lagu karaoke andalanku...',
      'Makanan yang nggak pernah bikin bosan...',
    ],
    'Yang aku cari': [
      'Kita bakal cocok banget kalau kamu...',
      'Kualitas paling penting dalam hubungan menurutku...',
      'Green flag terbesar buatku adalah...',
    ],
    'Kencan ideal': [
      'Ide kencan pertama impianku...',
      'Malam terbaik adalah ketika...',
      'Tempat ngopi atau makan favorit yang wajib dicoba...',
    ],
  };
}