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
| `pubspec.yaml` | Nama aplikasi, versi rilis, dependensi, dan daftar aset. |
| `pubspec.lock` | Versi dependensi yang dipilih; diperbarui oleh Flutter Pub. |
| `analysis_options.yaml` | Aturan analisis dan lint Dart. |
| `shorebird.yaml` | Konfigurasi Shorebird untuk distribusi/pembaruan aplikasi. |
| `README.md` | Petunjuk API, database, dan penggunaan proyek. |

## Alur aplikasi

1. `lib/main.dart` menyiapkan locale Indonesia, tema, dan halaman awal.
2. `CheckLogin` memeriksa token tersimpan ke API. Token tidak valid dibersihkan
   dan pengguna diarahkan ke login.
3. `lib/screens/login_screen.dart` mengirim kredensial, meminta data pengguna
   dan daftar pos, lalu menyimpan token, pos, serta role di penyimpanan lokal.
4. `lib/screens/home_screen.dart` menyediakan tab Home, Scan, dan Data. Saat
   aplikasi berada di depan, halaman ini memeriksa pengunjung baru setiap
   10 detik; snapshot pertama tidak dianggap notifikasi baru.
5. Home menampilkan pekerjaan sesuai role: Pos Utama memproses pengunjung
   `masuk`, sedangkan pos tujuan melihat pengunjung dengan tujuan berikutnya
   yang menunggu di posnya. Data menampilkan kunjungan selain status `masuk`.
6. Scan membaca barcode kamera atau input manual, memvalidasinya ke API, lalu
   membuka dialog detail atau penanganan pos yang salah.
7. Halaman mengubah JSON API menjadi model di `lib/models/`. Widget dialog
   menampilkan detail dan mengirim aksi/status melalui `ApiService`.

## File kode aplikasi (`lib/`)

### Titik masuk, halaman, dan data

| File | Fungsi |
| --- | --- |
| [`main.dart`](../lib/main.dart) | Menjalankan aplikasi, mengatur tema, memeriksa sesi login, lalu memilih halaman awal. |
| [`screens/login_screen.dart`](../lib/screens/login_screen.dart) | Validasi form, login API, penyimpanan token/role/pos, dan label versi dari metadata aplikasi dengan nilai fallback. |
| [`screens/home_screen.dart`](../lib/screens/home_screen.dart) | Navigasi tab, memantau status aplikasi, dan memeriksa pengunjung baru tiap 10 detik selama aplikasi aktif. |
| [`screens/home_content.dart`](../lib/screens/home_content.dart) | Memuat daftar kerja sesuai role dan status; Pos Utama memeriksa anomali saat membuka detail pengunjung `masuk`. |
| [`screens/scan_screen.dart`](../lib/screens/scan_screen.dart) | Memindai QR/barcode di ponsel, menerima input manual, memvalidasi barcode, memeriksa anomali di Pos Utama, dan menangani kunjungan ke pos yang salah atau masuk kembali. |
| [`screens/data_screen.dart`](../lib/screens/data_screen.dart) | Menampilkan riwayat selain status `masuk`, menghitung ringkasan status, memfilter, mencari nama/kendaraan, dan membuka detail. |
| [`models/visitor_model.dart`](../lib/models/visitor_model.dart) | Mem-parsing data pengunjung/anomali, mempertahankan format tujuan lama, dan menyediakan nama, kendaraan, tujuan, serta progres untuk UI. |
| [`models/visit_destination.dart`](../lib/models/visit_destination.dart) | Mem-parsing tujuan, mencocokkan tujuan dengan pos, dan mengenali status menunggu, sedang diproses, atau selesai. |

### Layanan dan fungsi bantu

| File | Fungsi |
| --- | --- |
| [`services/api_service.dart`](../lib/services/api_service.dart) | Mengatur URL API, header/token, parsing respons, login, sesi, koneksi, scan, pemeriksaan anomali, daftar pengunjung/pos, dan pengiriman perubahan status. |
| [`services/visitor_notification_tracker.dart`](../lib/services/visitor_notification_tracker.dart) | Memilih pengunjung yang perlu diproses oleh role/pos dan hanya memberi notifikasi untuk ID baru setelah snapshot awal. |
| [`utils/constants.dart`](../lib/utils/constants.dart) | Menyediakan nama pos cadangan/cache, label pos, warna, status kunjungan, aksi API, dan widget baris detail. |

### Widget yang digunakan halaman

| File | Fungsi |
| --- | --- |
| [`widgets/visitor_card_home.dart`](../lib/widgets/visitor_card_home.dart) | Ringkasan pengunjung pada halaman Home dan Data. |
| [`widgets/visitor_detail_dialog.dart`](../lib/widgets/visitor_detail_dialog.dart) | Detail, badge anomali, dan aksi yang sesuai untuk Pos Utama atau pos tujuan. |
| [`widgets/scan_detail_dialog.dart`](../lib/widgets/scan_detail_dialog.dart) | Detail hasil scan, badge anomali, dan aksi yang tersedia di pos aktif. |
| [`widgets/visitor_action_dialogs.dart`](../lib/widgets/visitor_action_dialogs.dart) | Form catatan wajib untuk penerimaan anomali, alasan penyelesaian lebih awal, dan konfirmasi checkout. |
| [`widgets/visitor_name_info.dart`](../lib/widgets/visitor_name_info.dart) | Menampilkan nama utama dan nama tambahan dalam detail. |
| [`widgets/pos_account_menu.dart`](../lib/widgets/pos_account_menu.dart) | Label pos dan menu untuk keluar dari akun. |
| [`widgets/wrong_destination_dialog.dart`](../lib/widgets/wrong_destination_dialog.dart) | Menjelaskan tujuan yang benar saat barcode diperiksa di pos yang salah. |
| [`widgets/reenter_destination_dialog.dart`](../lib/widgets/reenter_destination_dialog.dart) | Mengaktifkan kembali tujuan yang sebelumnya sudah selesai. |

## Status kunjungan

Nilai status berikut didefinisikan di `lib/utils/constants.dart` dan harus
sesuai dengan nilai yang dikirim API:

| Status | Arti dalam alur aplikasi |
| --- | --- |
| `masuk` | Baru terdaftar; ditangani di Home Pos Utama. |
| `dalam kunjungan` | Diterima Pos Utama; tujuan berikutnya dapat diproses. |
| `dalam tujuan` | Sedang diproses pada pos tujuan. |
| `data ditolak` / `tujuan ditolak` | Pengunjung ditolak di Pos Utama atau pos tujuan. |
| `selesai` | Kunjungan telah ditutup atau checkout. |

## File tes (`test/`)

| File | Yang diperiksa |
| --- | --- |
| [`api_service_test.dart`](../test/api_service_test.dart) | URL dasar API, validasi alamat server, dan parsing respons anomali. |
| [`visit_destination_test.dart`](../test/visit_destination_test.dart) | Parsing tujuan, progres, urutan tujuan, dan notifikasi pengunjung baru. |
| [`visitor_names_test.dart`](../test/visitor_names_test.dart) | Nama utama/tambahan dan tampilannya di kartu serta detail. |
| [`widget_test.dart`](../test/widget_test.dart) | Halaman login saat belum ada sesi dan tampilan label versi fallback. |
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

## Mengelola versi aplikasi

Versi rilis ditetapkan pada `version` di `pubspec.yaml`, dengan format
`versi+nomorBuild`, misalnya `1.2.0+2`. Halaman login mengambil versi dan nomor
build dari metadata platform melalui `package_info_plus`. Konstanta
`_fallbackAppVersion` di `lib/screens/login_screen.dart` hanya dipakai jika
metadata belum tersedia; samakan nilainya saat mengubah versi rilis.

Perbedaan penting saat memakai Shorebird:

- **Rilis aplikasi baru:** naikkan `version` di `pubspec.yaml` dan samakan
  `_fallbackAppVersion`. Metadata versi akan diperbarui pada rilis baru.
- **Shorebird patch saja:** patch Dart tidak mengganti metadata platform dari
  rilis yang sudah terpasang. Kode saat ini tetap mengutamakan metadata itu,
  sehingga mengubah `pubspec.yaml` atau nilai fallback saja tidak mengubah
  label pada perangkat yang plugin-nya berhasil membaca metadata. Agar label
  ikut berubah pada setiap patch, ubah sumber teks di `login_screen.dart` ke
  konstanta Dart, lalu perbarui nilainya sebelum membuat patch. Contoh:

  ```dart
  const appDisplayVersion = '1.2.0';
  ```

  Tampilkan konstanta tersebut sebagai `Versi aplikasi $appDisplayVersion`.

## Pemeriksaan pengunjung anomali

Pemeriksaan anomali dilakukan di Pos Utama untuk pengunjung berstatus `masuk`,
saat barcode dipindai atau detail pengunjung dibuka. Dialog menampilkan badge
**ANOMALI** jika data anomali tersedia. Saat pemeriksaan gagal, aplikasi
menampilkan pesan; badge hanya ditampilkan untuk role `utama`.

`ApiService.getVisitorAnomaly` membaca endpoint pemeriksaan anomali. Parser
menerima respons yang membungkus data dengan `data`, `anomali`, atau `anomaly`,
serta field anomali langsung pada respons. Model anomali juga menerima nama
field Bahasa Indonesia dan beberapa nama field Bahasa Inggris. Endpoint dan
aksi `checkin_anomaly_main` harus didukung oleh API.
