# 🐝 BeeNee — Modern Dating Mobile Application

**BeeNee** adalah aplikasi kencan (dating app) lintas platform berbasis **Flutter** dan **Firebase** yang dirancang dengan alur pengguna (user journey) lengkap—mulai dari proses registrasi, 13 tahap *nboarding personalisasi profil, eksplorasi pengguna, mekanisme swipe & match, hingga real-time chat .

---

- [Steven Pratama - 535250154](https://github.com/CatBounceXD)
- [Sekar Aruma Putri - 535250167](https://github.com/sekarputri5795-boop)
- [Syafiqa Aida Purwati - 535250177](https://github.com/underemplloyed)
- [Summaya Kaylani - 535250159](https://github.com/keylparker)
- [Laudy Sildy - 535250173](https://github.com/laudysildy)

---

## Fitur Utama

* **Autentikasi & Manajemen Sesi (Auth)**
  * Registrasi dan login pengguna dengan Firebase Authentication.
  * Routing otomatis berbasis status autentikasi dan kelengkapan profil melalui AuthGate.
* **13-Step Guided Onboarding (Onboarding)**
  * Alur pengisian profil bertahap dengan validasi usia minimal 18 tahun.
  * Pemilihan minat/hobi (maksimal 5 kategori), pengisian profile prompts (maksimal 3 pertanyaan), serta unggah foto profil.
* **Jelajah & Swipe Kartu (Discover & Swipe)**
  * Antarmuka card swiping menggunakan flutter_card_swiper.
  * **Filter Pencarian (SwipeFilterSheet):** Penyaringan kandidat berdasarkan preferensi usia, minat, dan kriteria profil.
  * **Instant Match Detection (MatchService):** Pop-up notifikasi KAMU MATCH! ketika terjadi ketertarikan timbal balik.
* **Suka Kamu (Liked You)**
  * Daftar pengguna yang menyukai profil Anda lengkap dengan pesan pembuka (compliment note) untuk langsung dibalas menjadi match.
* **Real-Time Chat & Media (Chat)**
  * Pengiriman pesan teks, stiker, dan foto secara real-time menggunakan Cloud Firestore, dilengkapi fitur unmatch.
* **Manajemen & Pratinjau Profil (Profile)**
  * Edit biodata, kelola foto, pratinjau tampilan kartu publik, serta simulasi verifikasi foto.
* **Optimasi Media Tanpa Firebase Storage**
  * Kompresi gambar otomatis ke format Base64 (480×640, kualitas 45) melalui PhotoHelper dan caching memori menggunakan LRU Cache (ProfilePhotoWidget) untuk menjaga performa dan hemat kuota penyimpanan.

---

## Tech Stack

| Kategori | Teknologi / Package | Versi |
| :--- | :--- | :--- |
| **Framework & Bahasa** | Flutter & Dart SDK | `^3.13.5` |
| **State Management** | `flutter_riverpod` | `^3.5.0` |
| **Backend & Database** | `firebase_core`, `cloud_firestore` | `^5.2.0` / `^7.2.0` |
| **Autentikasi** | `firebase_auth` | `^7.1.0` |
| **Penyimpanan Lokal** | `shared_preferences` | `^2.5.6` |
| **UI & Interaksi** | `flutter_card_swiper`, `cupertino_icons`, `material_ui` | `^7.2.0` / `^2.0.0` |
| **Media & Gambar** | `image_picker` | `^1.2.4` |

---

## Struktur Project

Project ini menerapkan arsitektur **Feature-Based Modular** untuk memisahkan logika bisnis, tampilan (*views*), dan komponen (*widgets*):

```text
lib/
├── core/
│   ├── services/          # FirestoreSeederService, MatchService, PhotoHelper
│   ├── theme/             # Konfigurasi tema & palet warna (app_theme.dart)
│   └── widgets/           # Komponen reusable (ProfilePhotoWidget dengan LRU Cache)
├── features/
│   ├── auth/              # Halaman welcome, login, register, & AuthGate
│   ├── onboarding/        # Alur 13 langkah pembuatan profil awal
│   ├── discover/          # Halaman eksplorasi daftar pengguna
│   ├── swipe/             # Kartu swipe, filter pencarian, & animasi match
│   ├── liked_you/         # Daftar pengguna yang menyukai profil
│   ├── chat/              # Daftar percakapan & ruang obrolan real-time
│   └── profile/           # Edit profil, pratinjau kartu, & template prompt
├── firebase_options.dart  # Konfigurasi koneksi proyek Firebase
└── main.dart              # Entry point aplikasi & ProviderScope
```

> **Catatan Nama Package:** Nama paket internal Dart pada `pubspec.yaml` adalah `uas` (`import 'package:uas/...'`), sedangkan nama tampilan aplikasi pada perangkat Android dikonfigurasi sebagai **BeeNee**.

---

## Panduan Instalasi

### 1. Prasyarat
* **Flutter SDK** (`^3.13.5` atau lebih baru)
* **Android Studio / VS Code** dengan ekstensi Flutter & Dart
* Perangkat fisik Android atau Emulator (Android API 23+)
* Akun & proyek **Firebase** aktif (Authentication Email/Password & Cloud Firestore)

### 2. Clone & Instalasi Dependensi
```bash
git clone <url-repository-anda>
cd UAS_mobile_programming
flutter pub get
```

### 3. Konfigurasi Firebase
1. Pastikan file `android/app/google-services.json` dan `lib/firebase_options.dart` sudah terhubung dengan proyek Firebase Anda (atau jalankan ulang `flutterfire configure`).
2. Aktifkan metode **Email/Password** pada menu **Firebase Authentication**.
3. Buat database **Cloud Firestore** dan pastikan *Security Rules* mengizinkan baca/tulis untuk pengguna terautentikasi.

### 4. Jalankan Aplikasi
```bash
flutter run
```

### 5. Build Release APK
Untuk menghasilkan file instalasi Android (`.apk`) siap distribusi:
```bash
flutter clean
flutter pub get
flutter build apk --release
```
Hasil build akan tersimpan di `build/app/outputs/flutter-apk/app-release.apk`.

---