# RSL One (rsione)

Aplikasi absensi pegawai rumah sakit **RSL One** — dibangun ulang dengan **Flutter**
dari hasil analisis APK Android `com.ihcnsm.karyaone` (RSLOne V1.3) milik IHC Nusamed.
Backend: `https://api.nusamed.co.id/rest`.

> ⚠️ **Proyek ini klien independen** hasil reverse-engineering, bukan aplikasi resmi IHC.
> Skema API dideduksi dari string AOT APK; uji dengan akun uji resmi sebelum produksi.

## Fitur

- Login + header kredensial, verifikasi **MFA/OTP** (`/userhc/verify-mfa`)
- **Absensi wajah**: kamera depan, deteksi ML Kit, embedding MobileFaceNet (TFLite),
  verifikasi GPS & radius area
- Absen reguler / ekstra / asisten / cito (`/userhc/absensi/*`)
- Jadwal kerja bulanan, pengajuan & persetujuan jadwal, perubahan jadwal (V1.3)
- Penugasan / dinas luar, akses HCGA (V1.3)
- Voucher: daftar, klaim, riwayat
- Profil & informasi pribadi
- Mode **Demo** lokal (tanpa jaringan) untuk mencoba UI

## Platform

- **Android** & **iOS** (Flutter lintas platform), target iOS **15.5+**
  (minimum yang dituntut ML Kit)
- Build iOS **tanpa MacBook**: lihat [README_IOS.md](README_IOS.md) —
  `codemagic.yaml` (Codemagic) menjalankan build di runner macOS cloud.
  Tanpa akun Apple hasilnya `.xcarchive` **tanpa signing** (bukan `.ipa`, belum bisa
  dipasang di iPhone). Untuk `.ipa` + TestFlight perlu Apple Developer Program.

## Jalankan (pengembangan — Windows/Linux/macOS)

```bash
flutter pub get
flutter analyze
flutter test
flutter run          # atau flutter run -d chrome (web) untuk uji cepat
```

## Struktur

```
lib/
  main.dart          # masuk, splash, routing sesi
  app_state.dart     # sesi, token (Keychain), demo mode
  core/              # config (URL API, header), tema
  data/              # api_client, models, repository
  services/          # face_service (ML Kit+MobileFaceNet), location_service (GPS)
  screens/           # login, MFA, beranda, absensi, riwayat, jadwal, voucher, profil
  widgets/           # komponen UI bersama
assets/models/       # model TFLite/ONNX dari APK
ios/, android/       # wrapper platform (iOS Info.plist & Podfile siap)
```

Lisensi & kepemilikan API tetap milik IHC Nusamed / pemilik asli.
