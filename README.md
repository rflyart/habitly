# Habitly

Habitly adalah pencatat kebiasaan offline berbasis Flutter. Data kebiasaan,
jadwal, dan aktivitas harian disimpan di SQLite pada perangkat.

## Menjalankan project

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

## Penyimpanan dan migrasi

Skema SQLite memakai `version: 1`. Upgrade berikutnya harus menaikkan versi
database dan menambahkan migrasi bertahap di callback `onUpgrade`. Migrasi
bersifat aditif atau mengubah struktur dengan menyalin data lama ke bentuk
baru di dalam transaksi; data pengguna tidak dihapus sebagai jalan pintas.
Foreign key diaktifkan saat database dibuka, dan perubahan habit beserta
jadwal disimpan dalam satu transaksi.

Tanggal aktivitas disimpan sebagai tanggal lokal `YYYY-MM-DD`. Waktu audit
disimpan sebagai ISO-8601.
