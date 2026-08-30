# 🥗 MacroScan (Nutriku)

MacroScan adalah aplikasi pelacak nutrisi cerdas berbasis Flutter. Cukup dengan memfoto makanan, aplikasi ini akan menggunakan AI untuk menganalisis kalori, protein, karbohidrat, dan lemak, lalu menyimpannya ke dalam riwayat harian Anda.

## ✨ Fitur Utama
* **Autentikasi Terintegrasi:** Mendukung pendaftaran dan login menggunakan Email/Password serta Google Sign-In.
* **AI Food Scanner:** Kenali makanan dan hitung estimasi nutrisinya hanya lewat foto kamera atau galeri (didukung oleh Cloudflare Worker & Gemini AI).
* **Real-time Calorie Tracking:** Pantau target kalori harian Anda yang tersimpan dan diperbarui secara *real-time* lewat Firestore.
* **Modern UI/UX:** Antarmuka bergaya *Soft/Glass UI* yang bersih, elegan, dan nyaman dipandang.
* **Riwayat Makanan:** Catat dan kelola apa saja yang sudah Anda konsumsi hari ini dengan mudah.

## 🛠️ Tech Stack
* **Framework:** [Flutter](https://flutter.dev/) (Dart)
* **Backend/BaaS:** Firebase Auth & Cloud Firestore
* **State Management:** Provider
* **AI Integration:** HTTP & Cloudflare Workers (Gemini API)
* **Lainnya:** `image_picker`, `flutter_dotenv`, `google_sign_in`

## 🚀 Prasyarat
Sebelum menjalankan proyek ini, pastikan Anda sudah menginstal:
1. Flutter SDK (versi terbaru)
2. Firebase CLI (`firebase-tools`)
3. Akun Firebase Console yang sudah dikonfigurasi.

## ⚙️ Cara Instalasi & Menjalankan Aplikasi

1. **Clone repositori ini**
   ```bash
   git clone https://github.com/rizkidwisaputra646/nutri-ku.git
   cd nutri-ku