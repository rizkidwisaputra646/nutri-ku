# Kalorin - Smart Nutrition Tracker & Adaptive Meal Planner

Kalorin adalah aplikasi mobile berbasis Flutter untuk pelacakan nutrisi harian dan perencanaan pola makan adaptif. Menggunakan integrasi computer vision berbasis AI, Kalorin mampu mengenali berbagai jenis makanan dari satu foto piring, mengestimasi porsi gramasi dan nilai makronutrisi, serta menyesuaikan rekomendasi makanan harian sesuai profil fisik pengguna.

---

## Tampilan Antarmuka (Screenshots)

### 1. AI Food Scanner & Analisis Piring
Memindai makanan melalui kamera/galeri, visualisasi laser scanning, dan pembagian porsi makronutrisi (karbohidrat, protein, lemak, dan kalori) yang dapat disesuaikan gramasinya.

<p align="center">
  <img src="screenshots/image10.png" width="220" alt="Pemilihan Kamera & Galeri" />
  &nbsp;&nbsp;
  <img src="screenshots/image11.png" width="220" alt="Animasi Scanning Laser" />
  &nbsp;&nbsp;
  <img src="screenshots/image12.png" width="220" alt="Hasil Estimasi Nutrisi Piring" />
</p>

### 2. Dashboard Harian & Perencanaan Menu (Meal Plan)
Ringkasan kalori harian secara *real-time*, rekomendasi meal plan 30 hari berbasis bahan lokal Indonesia, serta pencatatan riwayat konsumsi berbasis kalender mingguan.

<p align="center">
  <img src="screenshots/image8.png" width="220" alt="Dashboard Beranda" />
  &nbsp;&nbsp;
  <img src="screenshots/image9.png" width="220" alt="Meal Plan 30 Hari" />
  &nbsp;&nbsp;
  <img src="screenshots/image14.png" width="220" alt="Riwayat Konsumsi Makanan" />
</p>

### 3. Autentikasi & Personalisasi Profil
Mendukung login email dan Google Sign-In, kalkulasi target BMR/TDEE berdasarkan rumus klinis Mifflin-St Jeor, serta sinkronisasi token notifikasi Firebase Cloud Messaging (FCM).

<p align="center">
  <img src="screenshots/image1.png" width="220" alt="Layar Masuk" />
  &nbsp;&nbsp;
  <img src="screenshots/image5.png" width="220" alt="Input Postur Fisik" />
  &nbsp;&nbsp;
  <img src="screenshots/image7.png" width="220" alt="Penetapan Target Diet" />
  &nbsp;&nbsp;
  <img src="screenshots/image15.png" width="220" alt="Profil & Target Gizi Harian" />
</p>

---

## Fitur Utama

* **AI Plate Scanner:** Mengenali multi-komponen makanan dalam satu piring secara otomatis dengan estimasi gramasi dan rincian kalori, protein, lemak, dan karbohidrat.
* **Manual Portion Adjustment:** Pengguna dapat menyesuaikan takaran gramasi bahan makanan secara fleksibel jika porsi aktual berbeda dengan estimasi AI.
* **Smart Meal Reminder:** Pengingat jadwal makan berkala (sarapan, makan siang, makan malam) yang terintegrasi dengan Firebase Cloud Messaging (FCM) dan local system notification.
* **Adaptive Meal Planner 30 Hari:** Rekomendasi jadwal makan terstruktur dengan fokus variasi menu bahan pangan lokal yang mudah dijangkau.
* **Kalkulator Gizi Klinis (Mifflin-St Jeor):** Menghitung kebutuhan BMR dan TDEE secara otomatis berdasarkan usia, jenis kelamin, tinggi, berat badan, serta tingkat aktivitas fisik.
* **Riwayat & Timeline Konsumsi:** Pelacakan log konsumsi per tanggal lengkap dengan filter kalender mingguan.
* **Autentikasi Ganda:** Masuk dengan aman menggunakan Email/Password atau Google Sign-In yang mengikuti standar resmi Google Identity.

---

## Tech Stack & Arsitektur

* **Framework:** [Flutter](https://flutter.dev/) (Dart SDK ^3.8.1)
* **State Management:** Provider Architecture
* **Autentikasi & Database:** Firebase Authentication & Cloud Firestore
* **Vision Gateway:** Google Gemini Vision AI via Cloudflare Worker
* **Push Notification:** Firebase Cloud Messaging (FCM) & `flutter_local_notifications`
* **Desain UI:** Modern Soft UI dengan palet warna terstandarisasi, responsif, dan ramah pengguna

---

## Panduan Menjalankan Project (Local Setup)

### 1. Prasyarat
Pastikan lingkungan pengembangan Anda telah terinstal:
* Flutter SDK (3.8+ atau versi stabil terbaru)
* Android SDK / Android Studio
* Akun Firebase dengan project yang sudah aktif

### 2. Kloning Repositori
```bash
git clone https://github.com/rizkidwisaputra646/nutri-ku.git
cd nutriku
```

### 3. Konfigurasi Environment Variable
Salin file `.env.example` menjadi `.env`:
```bash
cp .env.example .env
```
Buka file `.env` dan masukkan URL endpoint worker / API gateway Anda:
```env
WORKER_URL=https://your-backend-or-worker-url.com
```

### 4. Konfigurasi Firebase
Pastikan file konfigurasi Firebase untuk Android telah ditempatkan di:
```text
android/app/google-services.json
```

### 5. Unduh Dependensi & Jalankan Aplikasi
```bash
flutter pub get
flutter run
```

---

## Pengujian Kode
Untuk memverifikasi kebersihan kode dan memastikan tidak ada error statis:
```bash
flutter analyze
```

---

## Lisensi
Proyek ini dikembangkan untuk keperluan akademik dan pengembangan aplikasi nutrisi cerdas berbasis mobile.
