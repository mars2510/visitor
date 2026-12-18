# Visitor Security App

The Flutter app uses the FastAPI service and PostgreSQL database configured by
the `web` project. It no longer calls the legacy PHP/MySQL endpoints in
`server/`.

## API

The app uses the Azure API by default:

`https://smartvisitor-a7ezhgamgqe4g5gd.indonesiacentral-01.azurewebsites.net/api/v1`

To use a local FastAPI server for development, override `API_BASE_URL` with a
reachable URL ending in `/api/v1`. For example:

```shell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

## Versi aplikasi dan Shorebird

Versi rilis aplikasi ditetapkan di `pubspec.yaml`, misalnya `1.2.0+2`
(`1.2.0` adalah versi dan `2` nomor build). Label versi di halaman login
membaca metadata aplikasi melalui `package_info_plus`. Nilai fallback di
`lib/screens/login_screen.dart` hanya digunakan jika metadata belum tersedia.

Untuk rilis aplikasi baru, naikkan versi di `pubspec.yaml` dan samakan nilai
fallback. Untuk Shorebird patch saja, perubahan `pubspec.yaml` atau fallback
tidak mengubah metadata yang sudah tertanam di aplikasi. Saat ini label tetap
mengutamakan metadata tersebut. Jika label ingin berubah pada setiap patch,
ubah `lib/screens/login_screen.dart` agar memakai konstanta Dart sebagai sumber
utama, lalu perbarui konstanta sebelum membuat patch.

## Database and security accounts

Run the web project's Alembic migrations against PostgreSQL before using the
mobile app:

```shell
cd web
alembic upgrade head
```

Each mobile security account must have role `security` and an assigned POS in
the admin user page. The current database uses POS ID `2` for `POS 1 - Gerbang
Utama`; this is the default main gate. If another database uses a different POS
ID, configure `MAIN_POS_ID` in `web/.env` to match it. Other assigned POS
accounts are treated as destination posts. Existing accounts need their POS
assignment filled in after applying the migration.

The app and web now share the PostgreSQL visit records and activity log. The
legacy MySQL data is not imported automatically. Multiple visit destinations
are processed in registration order, one at a time. The registration form
offers destination POS only and does not allow selecting the configured main
gate as a visit destination.

## Alur fitur utama

- **Home:** Pos Utama melihat pengunjung berstatus `masuk`. Pos tujuan melihat
  pengunjung yang sedang dalam kunjungan dan tujuan berikutnya menunggu di pos
  tersebut.
- **Notifikasi:** selama aplikasi aktif, daftar pengunjung diperiksa setiap
  10 detik. Data pada pemeriksaan pertama menjadi snapshot awal, bukan
  notifikasi baru.
- **Scan:** kamera digunakan di Android/iOS; barcode juga dapat dimasukkan
  secara manual. Aplikasi memvalidasi barcode ke API dan menampilkan detail
  atau dialog jika pengunjung berada di pos yang salah.
- **Data:** menampilkan kunjungan selain yang masih berstatus `masuk`, dengan
  filter status dan pencarian nama atau informasi kendaraan.

## Review pengunjung anomali

Pada Pos Utama, pengunjung berstatus `masuk` diperiksa saat barcode dipindai
atau detail dibuka dari halaman pengunjung. Jika API mengembalikan data
anomali, dialog menampilkan badge **ANOMALI** dan alasannya. Jika security
mengizinkan pengunjung masuk, security wajib mengisi catatan teguran/arahan.
Catatan dan kunjungan tersebut menunggu persetujuan admin pada halaman
**Deteksi Anomali**.

Fitur ini memerlukan API Azure yang mendukung endpoint pemeriksaan anomali
dan aksi `checkin_anomaly_main`. Aplikasi membaca data anomali dari respons
berformat `data`, `anomali`, atau `anomaly`; kegagalan pemeriksaan ditampilkan
sebagai pesan di aplikasi.

## Panduan struktur kode

Untuk mengenal folder proyek, alur aplikasi, dan fungsi setiap file Dart, baca
[Panduan Struktur Proyek](docs/PANDUAN_PROYEK.md).
