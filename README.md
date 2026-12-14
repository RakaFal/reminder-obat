# Reminder Obat

Aplikasi mobile berbasis Flutter untuk membantu pengguna mengelola jadwal konsumsi obat, mencatat status konsumsi, menerima pengingat, serta memantau riwayat dan kendala selama menjalani pengobatan.

## Deskripsi

**Reminder Obat** dirancang sebagai pendamping pencatatan rutinitas konsumsi obat. Pengguna dapat menambahkan obat beserta dosis, aturan penggunaan, dan jadwal konsumsinya. Pada waktu yang telah ditentukan, aplikasi dapat mengirimkan notifikasi pengingat. Pengguna kemudian dapat mencatat apakah obat sudah dikonsumsi atau belum, termasuk alasan kendala apabila konsumsi terlewat.

Informasi yang tercatat ditampilkan kembali melalui halaman tracker, riwayat konsumsi, ringkasan mingguan, dan pola kendala. Dengan demikian, pengguna dapat melihat catatan konsumsi obat secara lebih terstruktur dan mengevaluasi kebiasaan konsumsi dari waktu ke waktu.

## Fitur Utama

- **Beranda** — menampilkan ringkasan informasi kesehatan dan akses ke fitur aplikasi.
- **Pencarian dan penambahan obat** — mencari obat melalui katalog yang tersedia atau memasukkan data obat secara manual.
- **Pengelolaan obat** — menyimpan informasi obat, dosis, aturan penggunaan, status pengobatan, dan jadwal konsumsi.
- **Tracker konsumsi obat** — melihat jadwal harian serta status konsumsi obat.
- **Pencatatan konsumsi** — mencatat status sudah dikonsumsi atau belum dikonsumsi untuk jadwal yang waktunya telah tiba.
- **Pencatatan kendala** — mencatat alasan ketika obat belum dikonsumsi, seperti lupa, kekhawatiran atau efek samping, merasa obat tidak diperlukan, kurang memahami cara penggunaan, merasa sudah membaik, obat tidak tersedia, atau alasan lainnya.
- **Dukungan tindak lanjut** — menampilkan informasi atau arahan tindak lanjut berdasarkan kendala yang dipilih.
- **Notifikasi pengingat** — menjadwalkan notifikasi berdasarkan jadwal obat yang tersimpan dan pengaturan pengingat.
- **Riwayat konsumsi obat** — melihat catatan konsumsi berdasarkan tanggal atau periode.
- **Ringkasan mingguan** — melihat rekap status konsumsi dalam periode mingguan.
- **Pola kendala** — melihat rekap alasan kendala dalam pilihan periode dua minggu terakhir atau bulanan.

## Teknologi

- **Flutter** — framework antarmuka aplikasi.
- **Dart** — bahasa pemrograman.
- **SQLite melalui `sqflite`** — penyimpanan data obat, jadwal, catatan konsumsi, dan kendala secara lokal.
- **`flutter_local_notifications`** — pengelolaan notifikasi lokal.
- **`timezone` dan `flutter_timezone`** — pengaturan zona waktu untuk penjadwalan notifikasi.
- **`path`** — pengelolaan lokasi basis data.

## Struktur Direktori

```text
lib/
├── main.dart
├── tracker_page.dart
├── search_medicine_page.dart
├── add_medicine_detail_page.dart
├── medicine_detail_page.dart
├── medicine_history_page.dart
├── weekly_summary_page.dart
├── barrier_pattern_page.dart
├── schedule_review_page.dart
├── alarm_page.dart
├── database/
│   └── database_helper.dart
├── models/
│   └── medicine_model.dart
└── services/
    └── notification_service.dart
```

## Persyaratan

Pastikan perangkat pengembangan telah memiliki:

- Flutter SDK yang sesuai dengan batas SDK pada `pubspec.yaml` (Dart SDK `^3.6.0`).
- Android Studio atau Visual Studio Code dengan ekstensi Flutter dan Dart.
- Emulator atau perangkat Android/iOS untuk menjalankan aplikasi.

## Menjalankan Aplikasi

1. Clone repositori:

   ```bash
   git clone <URL_REPOSITORY>
   ```

2. Masuk ke direktori proyek:

   ```bash
   cd reminder_obat
   ```

3. Ambil seluruh dependensi:

   ```bash
   flutter pub get
   ```

4. Periksa masalah analisis kode:

   ```bash
   flutter analyze
   ```

5. Jalankan aplikasi:

   ```bash
   flutter run
   ```

## Penyimpanan Data

Aplikasi menggunakan SQLite melalui `sqflite` untuk menyimpan data secara lokal pada perangkat. Data utama mencakup:

- Informasi obat.
- Jadwal konsumsi obat.
- Catatan status konsumsi.
- Alasan atau catatan kendala konsumsi.

Notifikasi dijadwalkan berdasarkan data obat dan jadwal yang tersimpan. Izin notifikasi perangkat harus diberikan agar pengingat dapat ditampilkan.

## Catatan Penggunaan

- Pastikan nama obat, dosis, aturan penggunaan, dan jadwal yang dimasukkan sesuai dengan petunjuk tenaga kesehatan atau informasi resmi obat.
- Fitur pengingat dan pencatatan merupakan alat bantu pengelolaan rutinitas, bukan pengganti konsultasi, diagnosis, atau instruksi tenaga kesehatan.
- Ketersediaan dan ketepatan waktu notifikasi dapat dipengaruhi oleh izin notifikasi, pengaturan baterai, serta kebijakan sistem operasi perangkat.
- Data disimpan secara lokal sesuai implementasi basis data aplikasi. Penghapusan aplikasi atau data aplikasi dapat menghapus catatan lokal.

## Status Proyek

**Versi:** 1.0.0  
**Status:** Final project

---

Dikembangkan menggunakan Flutter.