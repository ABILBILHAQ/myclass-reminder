# MyClass Reminder

**Aplikasi Mobile Pengingat Jadwal Mata Kuliah (Android · Flutter · SQLite · Local Notifications)**

[![Build & Release APK](https://github.com/ABILBILHAQ/myclass-reminder/actions/workflows/release-apk.yml/badge.svg)](https://github.com/ABILBILHAQ/myclass-reminder/actions/workflows/release-apk.yml)
[![Download APK Terbaru](https://img.shields.io/badge/Download_APK-MyClass_Reminder-4F6BFF?style=for-the-badge&logo=android&logoColor=white)](https://github.com/ABILBILHAQ/myclass-reminder/releases/latest/download/MyClass-Reminder.apk)

MyClass Reminder adalah aplikasi mobile pribadi berbasis **Flutter (Dart)** untuk membantu mahasiswa mengelola jadwal perkuliahan mingguan dan menerima notifikasi pengingat sebelum kelas dimulai. Seluruh data jadwal disimpan secara lokal di perangkat menggunakan **SQLite (`sqflite`)** — **tanpa login**, **tanpa akun dosen/admin**, dan **tanpa server backend**.

Tampilan antarmuka dirancang mengikuti gaya modern kartu & header gradien ala referensi **Dribbble (`aplikasi-absensi`)**: header lengkung bergradasi biru–indigo, kartu utama **Kelas Berikutnya** dengan hitung mundur waktu nyata, ringkasan statistik harian/mingguan, daftar jadwal bergaris waktu, dan navigasi bawah dengan tombol tambah cepat di tengah.

---

## Fitur Utama

1. **Beranda (Dashboard)**
   - Menampilkan sapaan waktu, hari & tanggal saat ini dalam Bahasa Indonesia.
   - Kartu utama **Kelas Berikutnya / Sedang Berlangsung** lengkap dengan hitung mundur dan indikator progres kelas.
   - Ringkasan jumlah kelas hari ini, total kelas per minggu, dan jumlah pengingat aktif.
   - Daftar mata kuliah hari ini beserta status (`Akan datang`, `Berlangsung`, `Selesai`).

2. **Tambah, Edit, dan Hapus Jadwal**
   - Input **Nama Mata Kuliah**, pilihan **Hari (`Senin`–`Minggu`)**, **Jam Mulai**, **Jam Selesai** (format 24 jam `HH:mm`), pilihan waktu pengingat (`5`, `10`, `15`, atau `30` menit sebelum kelas), dan sakelar aktif/nonaktif notifikasi.
   - Kartu pratinjau langsung (*live preview*) saat mengisi form.
   - Validasi wajib isi nama mata kuliah, validasi `jam selesai > jam mulai`, serta peringatan otomatis apabila jadwal berbenturan pada hari yang sama.

3. **Jadwal Mingguan**
   - Menampilkan jadwal `Senin` sampai `Minggu` yang dikelompokkan berdasarkan hari dan diurutkan berdasarkan jam mulai.
   - Filter cepat per hari dengan penanda **Hari ini** dan pintasan tambah jadwal pada hari tertentu.

4. **Pengingat & Notifikasi Lokal**
   - Menjadwalkan notifikasi berulang setiap minggu menggunakan `flutter_local_notifications` dan `timezone` (`DateTimeComponents.dayOfWeekAndTime`).
   - Memakai `ID notifikasi = ID jadwal`, sehingga saat jadwal diedit notifikasi diperbarui tanpa duplikasi, dan saat jadwal dihapus notifikasi terkait otomatis dibatalkan.
   - Mendukung pemulihan jadwal notifikasi setelah perangkat dinyalakan ulang (`RECEIVE_BOOT_COMPLETED`).
   - Halaman **Pengingat** menampilkan daftar waktu notifikasi berikutnya beserta sakelar cepat per mata kuliah.

5. **Pengaturan Notifikasi & Izin**
   - Sakelar global aktif/nonaktif seluruh pengingat.
   - Pengaturan waktu pengingat default (`5`, `10`, `15`, `30` menit) dengan opsi terapkan ke semua jadwal.
   - Pemeriksaan status izin **Notifikasi** (Android 13+) dan **Alarm & Pengingat Tepat Waktu** (Android 12+), tombol **Kirim Notifikasi Uji**, serta penghitung notifikasi terjadwal di sistem.

---

## Teknologi yang Digunakan

| Teknologi | Kegunaan |
| :--- | :--- |
| **Flutter & Dart** | Framework UI & bahasa pemrograman aplikasi mobile |
| **SQLite (`sqflite`)** | Penyimpanan data jadwal secara lokal di perangkat |
| **`flutter_local_notifications`** | Penjadwalan dan pengelolaan notifikasi lokal Android/iOS |
| **`timezone` & `flutter_timezone`** | Perhitungan zona waktu perangkat untuk alarm terjadwal |
| **`shared_preferences`** | Penyimpanan preferensi pengaturan notifikasi |
| **`intl`** | Pemformatan tanggal & hari Bahasa Indonesia (`id_ID`) |
| **`sqflite_common_ffi`** | Pengujian unit & widget SQLite secara langsung tanpa emulator |

---

## Skema Database SQLite

Nama database: `myclass_reminder.db`  
Tabel utama: `schedules`

| Kolom | Tipe Data | Keterangan |
| :--- | :--- | :--- |
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | ID unik jadwal sekaligus ID notifikasi |
| `course_name` | `TEXT NOT NULL` | Nama mata kuliah |
| `day_of_week` | `INTEGER NOT NULL` | Hari dalam seminggu (`1` = Senin … `7` = Minggu) |
| `start_time` | `TEXT NOT NULL` | Jam mulai format `HH:mm` |
| `end_time` | `TEXT NOT NULL` | Jam selesai format `HH:mm` |
| `reminder_minutes` | `INTEGER NOT NULL DEFAULT 15` | Waktu pengingat (`5`, `10`, `15`, atau `30` menit) |
| `notification_enabled` | `INTEGER NOT NULL DEFAULT 1` | Status pengingat (`1` aktif, `0` nonaktif) |

---

## Struktur Folder

```text
myclass_reminder/
├── android/                        # Konfigurasi Gradle, AndroidManifest, & drawable ikon notifikasi
├── assets/
│   └── images/
├── lib/
│   ├── main.dart                   # Titik masuk aplikasi & lokalisasi Indonesia
│   ├── database/
│   │   └── database_helper.dart    # Pembuatan tabel & operasi CRUD SQLite
│   ├── models/
│   │   └── schedule.dart           # Model Schedule, validasi, & pencarian kelas berikutnya
│   ├── services/
│   │   ├── notification_service.dart # Izin & penjadwalan notifikasi lokal mingguan
│   │   └── settings_service.dart   # Preferensi global notifikasi & default pengingat
│   ├── state/
│   │   └── schedule_store.dart     # State terpusat (ChangeNotifier + InheritedNotifier)
│   ├── theme/
│   │   └── app_theme.dart          # Palet warna, gradien, & tema Material 3
│   ├── utils/
│   │   └── time_utils.dart         # Perhitungan hari, jam, durasi, & waktu pengingat terdekat
│   ├── screens/
│   │   ├── home_shell.dart         # Navigasi bawah + tombol tambah + dialog izin awal
│   │   ├── dashboard_screen.dart   # Halaman Beranda
│   │   ├── add_schedule_screen.dart# Form Tambah & Edit Jadwal
│   │   ├── weekly_schedule_screen.dart # Halaman Jadwal Mingguan
│   │   ├── reminders_screen.dart   # Halaman Daftar Pengingat
│   │   └── settings_screen.dart    # Halaman Pengaturan
│   └── widgets/
│       ├── empty_state.dart        # Komponen tampilan kosong
│       ├── next_class_card.dart    # Kartu utama Kelas Berikutnya / Berlangsung
│       ├── permission_banner.dart  # Banner status izin notifikasi & alarm
│       ├── schedule_card.dart      # Kartu item jadwal mata kuliah
│       └── schedule_detail_sheet.dart # Bottom sheet detail, edit, & hapus jadwal
├── test/                           # Unit test waktu, model, SQLite CRUD, & widget test
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

---

## Deployment Otomatis (GitHub Actions & GitHub Releases)

Proyek ini sudah dilengkapi workflow CI/CD di `.github/workflows/release-apk.yml` yang secara otomatis:
1. Menjalankan `flutter pub get`, `flutter analyze`, dan `flutter test` di cloud Ubuntu.
2. Membangun berkas rilis **`MyClass-Reminder.apk`** tanpa memerlukan Android Studio di laptop lokal.
3. Menerbitkan halaman rilis di **GitHub Releases** lengkap dengan link unduhan langsung yang bisa dibagikan ke pengguna:
   ```text
   https://github.com/ABILBILHAQ/myclass-reminder/releases/latest/download/MyClass-Reminder.apk
   ```

Untuk merilis pembaruan versi berikutnya, cukup ubah nomor `version:` di `pubspec.yaml` (mis. `1.1.0+2`) lalu `git push` ke branch `main` (atau buat tag `git tag v1.1.0 && git push origin v1.1.0`).

---

## Cara Menjalankan & Membangun APK Secara Lokal

Pastikan **Flutter SDK** dan **Android SDK** sudah terpasang (`flutter doctor`).

1. **Masuk ke direktori proyek & unduh package**
   ```bash
   cd myclass_reminder
   flutter pub get
   ```

2. **Jalankan analisis kode & pengujian otomatis**
   ```bash
   flutter analyze
   flutter test
   ```

3. **Jalankan di perangkat Android / Emulator**
   ```bash
   flutter run
   ```

4. **Bangun file APK rilis**
   ```bash
   flutter build apk --release
   ```
   File APK hasil build tersedia di:  
   `build/app/outputs/flutter-apk/app-release.apk`

---

## Catatan Pengujian Notifikasi di Android

- Pada **Android 13+**, izinkan akses **Notifikasi** saat diminta aplikasi.
- Pada **Android 12+**, aktifkan izin **Alarm & pengingat** di menu *Pengaturan → Izin Perangkat* di dalam aplikasi agar pengingat muncul tepat pada menit yang dijadwalkan.
- Nonaktifkan penghematan/optimasi baterai agresif untuk **MyClass Reminder** pada perangkat OEM tertentu (Xiaomi/MIUI, OPPO/ColorOS, Vivo, Samsung) agar alarm latar belakang tidak ditunda sistem.
