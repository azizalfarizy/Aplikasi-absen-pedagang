# Absensi & Iuran Pedagang — Android

Aturan: hadir memakai lampu Rp15.000/hari; hadir tanpa lampu Rp10.000/hari; libur Rp0.

Fitur: daftar pedagang/lapak, tanggal absensi, status hadir/libur, pemakaian lampu, catat pembayaran, tagihan dan sisa, penyimpanan offline, export CSV yang dapat dibuka di Excel/WPS.

## Build APK melalui GitHub Actions
1. Upload semua isi folder ini ke repository GitHub, branch `main`.
2. Buka **Actions** → **Build APK Android** → **Run workflow**.
3. Setelah selesai, download artifact `absensi-iuran-pedagang-apk`, ekstrak, lalu install `app-release.apk` di Android.

## Build lokal
Pasang Flutter stable dan Android SDK, kemudian:
```
flutter pub get
flutter create --platforms=android --project-name absensi_iuran_pedagang --org com.pedagang /tmp/android_template
cp -R /tmp/android_template/android ./android
flutter build apk --release
```
Data tersimpan di perangkat lokal; belum sinkron antar-HP. Export menggunakan CSV yang bisa dibuka di Excel.
