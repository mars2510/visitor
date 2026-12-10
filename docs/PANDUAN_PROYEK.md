# Panduan Struktur Proyek

Dokumen ini menjelaskan folder yang dipakai, alur aplikasi, dan fungsi setiap
file Dart agar proyek lebih mudah dipelajari.

## Struktur folder utama

| Folder | Fungsi |
| --- | --- |
| `lib/` | Kode utama aplikasi Flutter. |
| `lib/screens/` | Halaman yang dilihat dan digunakan pengguna. |
| `lib/models/` | Bentuk data pengunjung dan tujuan kunjungan. |
| `lib/services/` | Komunikasi dengan API dan logika notifikasi. |
| `lib/utils/` | Konstanta serta fungsi bantu yang dipakai bersama. |
| `lib/widgets/` | Komponen antarmuka yang digunakan di beberapa halaman. |
| `test/` | Tes untuk model, layanan, widget, dan alur antarmuka. |
| `assets/` | Gambar dan aset aplikasi. |
| `web/` | Proyek layanan web/API yang digunakan aplikasi. |
| `server/` | Kode PHP dan SQL lama; aplikasi Flutter saat ini menggunakan API FastAPI, bukan endpoint PHP ini. |
| `android/`, `ios/`, `linux/`, `macos/`, `windows/` | Konfigurasi untuk menjalankan atau membangun aplikasi pada platform tersebut. |
| `build/`, `.dart_tool/` | File hasil proses build dan tooling; dibuat otomatis dan tidak diedit langsung. |

## File konfigurasi di folder utama

| File | Fungsi |
| --- | --- |
| `pubspec.yaml` | Nama aplikasi, versi, dependensi, dan daftar aset. |
| `pubspec.lock` | Versi dependensi yang dipilih; diperbarui oleh Flutter Pub. |
| `analysis_options.yaml` | Aturan analisis dan lint Dart. |
| `shorebird.yaml` | Konfigurasi Shorebird untuk distribusi/pembaruan aplikasi. |
| `README.md` | Petunjuk API, database, dan penggunaan proyek. |

## Alur aplikasi

1. `lib/main.dart` menyiapkan locale Indonesia dan membuka aplikasi.
2. `CheckLogin` memeriksa sesi tersimpan. Jika ada token, aplikasi meminta API
   memvalidasinya sebelum membuka halaman utama.
3. Jika belum login, `lib/screens/login_screen.dart` mengirim kredensial ke API
   dan menyimpan token serta data pos secara lokal.
4. `lib/screens/home_screen.dart` menyediakan tab Home, Scan, dan Data.
5. Halaman mengambil data menggunakan `lib/services/api_service.dart`.
   Data API diubah menjadi model di `lib/models/`.
6. Dialog di `lib/widgets/` menampilkan detail dan mengirim aksi perubahan
   status melalui layanan API.

## File kode aplikasi (`lib/`)

### Titik masuk, halaman, dan data

| File | Fungsi |
| --- | --- |
| [`main.dart`](../lib/main.dart) | Menjalankan aplikasi, mengatur tema, memeriksa sesi login, lalu memilih halaman awal. |
| [`screens/login_screen.dart`](../lib/screens/login_screen.dart) | Form login, penyimpanan sesi, dan label versi aplikasi. |
| [`screens/home_screen.dart`](../lib/screens/home_screen.dart) | Navigasi tab dan pemeriksaan berkala untuk pengunjung baru. |
| [`screens/home_content.dart`](../lib/screens/home_content.dart) | Daftar pengunjung yang perlu diproses oleh pos aktif. |
| [`screens/scan_screen.dart`](../lib/screens/scan_screen.dart) | Pemindaian QR/barcode, input manual di web, dan pemeriksaan pos tujuan. |
| [`screens/data_screen.dart`](../lib/screens/data_screen.dart) | Daftar kunjungan, filter status, pencarian, serta refresh data. |
| [`models/visitor_model.dart`](../lib/models/visitor_model.dart) | Model pengunjung, anomali, konversi JSON, dan nilai yang dipakai tampilan. |
| [`models/visit_destination.dart`](../lib/models/visit_destination.dart) | Model tujuan kunjungan, pencocokan pos, dan status proses tujuan. |

### Layanan dan fungsi bantu

| File | Fungsi |
| --- | --- |
| [`services/api_service.dart`](../lib/services/api_service.dart) | Endpoint API untuk login, pengunjung, daftar pos, dan perubahan status. |
| [`services/visitor_notification_tracker.dart`](../lib/services/visitor_notification_tracker.dart) | Membedakan pengunjung baru dari data yang sudah pernah diperiksa. |
| [`utils/constants.dart`](../lib/utils/constants.dart) | Warna, status, aksi API, daftar pos cadangan, dan widget baris detail. |

### Widget yang digunakan halaman

| File | Fungsi |
| --- | --- |
| [`widgets/visitor_card_home.dart`](../lib/widgets/visitor_card_home.dart) | Ringkasan pengunjung pada halaman Home dan Data. |
| [`widgets/visitor_detail_dialog.dart`](../lib/widgets/visitor_detail_dialog.dart) | Detail pengunjung serta aksi untuk pos utama dan pos tujuan. |
| [`widgets/scan_detail_dialog.dart`](../lib/widgets/scan_detail_dialog.dart) | Detail dan aksi yang tersedia setelah barcode dipindai. |
| [`widgets/visitor_action_dialogs.dart`](../lib/widgets/visitor_action_dialogs.dart) | Dialog konfirmasi keluar dan formulir catatan/alasan. |
| [`widgets/visitor_name_info.dart`](../lib/widgets/visitor_name_info.dart) | Menampilkan nama utama dan nama tambahan dalam detail. |
| [`widgets/pos_account_menu.dart`](../lib/widgets/pos_account_menu.dart) | Label pos dan menu untuk keluar dari akun. |
| [`widgets/wrong_destination_dialog.dart`](../lib/widgets/wrong_destination_dialog.dart) | Menjelaskan tujuan yang benar saat barcode diperiksa di pos yang salah. |
| [`widgets/reenter_destination_dialog.dart`](../lib/widgets/reenter_destination_dialog.dart) | Mengaktifkan kembali tujuan yang sebelumnya sudah selesai. |

## File tes (`test/`)

| File | Yang diperiksa |
| --- | --- |
| [`api_service_test.dart`](../test/api_service_test.dart) | URL dasar API dan validasi alamat server. |
| [`visit_destination_test.dart`](../test/visit_destination_test.dart) | Parsing tujuan, progres, urutan tujuan, dan notifikasi pengunjung baru. |
| [`visitor_names_test.dart`](../test/visitor_names_test.dart) | Nama utama/tambahan dan tampilannya di kartu serta detail. |
| [`widget_test.dart`](../test/widget_test.dart) | Halaman login awal saat belum ada sesi. |
| [`visitor_action_dialogs_test.dart`](../test/visitor_action_dialogs_test.dart) | Konfirmasi keluar dan validasi alasan penyelesaian. |
| [`scan_detail_dialog_test.dart`](../test/scan_detail_dialog_test.dart) | Detail hasil scan serta penanganan pengunjung anomali. |
| [`wrong_destination_dialog_test.dart`](../test/wrong_destination_dialog_test.dart) | Isi dialog ketika pengunjung berada di pos yang tidak sesuai. |
| [`reenter_destination_dialog_test.dart`](../test/reenter_destination_dialog_test.dart) | Tampilan dialog untuk masuk kembali ke pos. |

## Urutan belajar yang disarankan

1. Mulai dari `main.dart` dan `utils/constants.dart` untuk memahami awal aplikasi,
   warna, serta status yang dipakai.
2. Pelajari `models/visit_destination.dart` dan `models/visitor_model.dart`
   untuk memahami bentuk data.
3. Baca `services/api_service.dart`, lalu `screens/login_screen.dart` untuk
   melihat komunikasi API dan penyimpanan sesi.
4. Ikuti alur halaman melalui `screens/home_screen.dart`, `home_content.dart`,
   `data_screen.dart`, dan `scan_screen.dart`.
5. Buka widget dialog yang dipanggil dari halaman untuk memahami aksi pengguna.
6. Jalankan tes setelah perubahan:

   ```shell
   flutter analyze
   flutter test
   ```

Alamat API bawaan dan cara menggantinya saat pengembangan dijelaskan di
[`README.md`](../README.md).
