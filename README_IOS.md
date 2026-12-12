# RSL One — Versi iOS

Aplikasi Flutter lintas platform (iOS & Android) yang dibangun ulang dari aplikasi Android
`RSLOne_V1.2.apk` (Flutter, paket internal `karyaone`).

> **Status penting:** proyek ini selesai dan bisa dianalisis/diuji di Windows, **tetapi
> kompilasi `.ipa` dan penandatanganan (signing) iOS wajib dilakukan di macOS dengan Xcode.**
> Windows tidak bisa menghasilkan build iOS.

---

## 1. Yang sudah diimplementasikan

| Fitur | Status | Catatan |
|---|---|---|
| Login + kredensial header `x-name` / `x-password` | ✅ | Endpoint `POST /userhc/token` |
| Verifikasi MFA / OTP | ✅ | `POST /userhc/verify-mfa` bila server meminta `challenge_token` |
| Penyimpanan sesi aman | ✅ | Token di **iOS Keychain** via `flutter_secure_storage` |
| Mode Demo | ✅ | Data contoh lokal, **tanpa** request jaringan |
| Beranda + status absensi hari ini | ✅ | `GET /userhc/absensi/today` |
| Absensi reguler / ekstra / asisten / cito | ✅ | `POST /userhc/absensi/check-in` & `/absensi/ekstra` |
| Kamera depan + deteksi wajah ML Kit | ✅ | Satu wajah, mata terbuka, kepala tegak |
| Embedding wajah MobileFaceNet (TFLite) | ✅ | Model asli dari APK, `assets/models/` |
| GPS + deteksi lokasi palsu (mock) | ✅ | `geolocator`, radius siap dipakai |
| Riwayat absensi | ✅ | `GET /userhc/absensi/riwayat?bulan=&limit=` |
| Jadwal kerja bulanan | ✅ | `GET /userhc/jadwal/lihat?periode=` |
| Penugasan / dinas luar | ✅ | `GET /userhc/penugasan/aktif`, `/penugasan/dinas-luar` |
| Voucher: daftar, klaim, riwayat | ✅ | `/userhc/voucher`, `/claim`, `/riwayat` |
| Profil & informasi pribadi | ✅ | `GET /userhc/informasi-pribadi/diri` |
| Anti-spoofing Facenox (liveness penuh) | ⚠️ **Tidak tersedia** | Model ONNX Android tidak kompatibel dengan jalur TFLite iOS; aplikasi menampilkan keterbatasan ini secara eksplisit |

### Yang perlu diverifikasi dengan akun/API nyata

Skema request/response diambil dari string aplikasi Android terkompilasi (AOT), sehingga
beberapa nama field adalah **dugaan terbaik** dan sudah diberi fallback pembacaan
(`data`, `result`, `rows`, dll). Sebelum rilis produksi, uji dengan akun uji resmi dan
sesuaikan `lib/data/api_client.dart` bila kontrak server berbeda.

---

## 2. Struktur proyek

```
rsione/
├── lib/
│   ├── main.dart                 # Titik masuk, splash, routing sesi
│   ├── app_state.dart            # Status sesi, mode demo, token Keychain
│   ├── core/{config,theme}.dart  # URL API, header, tema
│   ├── data/
│   │   ├── api_client.dart       # Klien HTTP seluruh endpoint
│   │   ├── models.dart           # Model data
│   │   └── repository.dart       # ProductionRepository & DemoRepository
│   ├── services/
│   │   ├── location_service.dart # GPS, izin, deteksi mock location
│   │   └── face_service.dart     # ML Kit + MobileFaceNet
│   ├── screens/                  # Login, Beranda, Absensi, Riwayat, Jadwal, Voucher, Profil
│   └── widgets/widgets.dart      # Komponen UI bersama
└── assets/models/                # mobilefacenet.tflite, silentface.tflite, dll.
```

---

## 3. Menjalankan di Windows (uji logika & UI)

```bash
# Flutter 3.50.2 sudah dipasang di C:\Users\<user>\dev\flutter
export PATH="$HOME/dev/flutter/bin:$PATH"   # Git Bash
cd rsione
flutter pub get
flutter analyze
flutter test
```

> Build Android untuk uji cepat: `flutter build apk --debug` (butuh Android SDK/JDK).

---

## 4. Build iOS / IPA — **TANPA MacBook & TANPA Xcode**

> Build iOS secara teknis membutuhkan macOS + Xcode, tetapi **bukan berarti Anda harus
> memilikinya**: semuanya berjalan di **runner macOS cloud** (Codemagic / GitHub Actions)
> dan hasilnya diunduh sebagai `.ipa`. Yang wajib Anda miliki hanyalah **akun Apple Developer**
> (untuk menandatangani & memasang di iPhone nyata / TestFlight).

### Pilihan jalur build

| Jalur | Bagaimana | Akun Apple dibutuhkan? | Hasil |
|---|---|---|---|
| **A. Codemagic** (paling mudah, direkomendasikan) | Push repo → buka [codemagic.io] → pilih Flutter → workflow `ios-build` sudah tersedia di `codemagic.yaml` | Ya (untuk TestFlight/di perangkat; build `.ipa` bisa tanpa signing) | `.ipa` + otomatis ke TestFlight |
| **B. GitHub Actions** | Workflow `.github/workflows/ios-build.yml` siap pakai; jalankan manual dari tab Actions | Ya (untuk signing & install di iPhone) | `.ipa` sebagai artifact |
| **C. MacBook milik orang lain** | Clone di mana pun macOS ada (Mac pribadi, MacStadium, dll.) | Ya | `.ipa` |

Kedua file konfigurasi cloud **sudah dibuat dan mengikuti proyek ini** — Anda tinggal
menambahkan akun + menekan tombol.

### Jalur A — Codemagic (termudah)

1. Buat repo GitHub/GitLab/Bitbucket berisi folder `rsione/` ini, lalu push.
2. Daftar/login di <https://codemagic.io/start/> → **Add application** → pilih repo.
3. Buka tab **Integrations → Apple Developer Portal** → *Sign in* dengan akun Apple
   Developer Anda. Codemagic akan otomatis membuat sertifikat & provisioning profile
   untuk bundle id `id.nusamed.rsione`.
4. Buka **Workflows**: file `codemagic.yaml` sudah terdeteksi (atau buat baru mengikuti
   isinya). Ubah `IS_APP_STORE_CONNECT` bila memakai akun distribusi.
5. Tekan **Start new build**. Sekitar 10–20 menit kemudian build selesai:
   - `.ipa` tersedia di tab *Artifacts*
   - Bila Anda mengaktifkan bagian `publishing.app_store_connect` (lihat contoh di file),
     Codemagic mengunggahnya **ke TestFlight** secara otomatis.
6. Di iPhone: instal *TestFlight* dari App Store → buka undangan dari TestFlight muncul
   setelah build di-approve Apple.

### Jalur B — GitHub Actions

1. Push folder `rsione/` ke repo GitHub.
2. Siapkan signing otomatis **fastlane match** *atau* import manual:
   - **Darurat sederhana (uji di 1–2 iPhone Anda):** buat **App ID** + **Development
     certificate + provisioning profile** di Apple Developer, lalu simpan di GitHub
     Secrets: `DEVELOPMENT_TEAM`, `MATCH_PASSWORD`, `PROVISIONING_PROFILE`.
   - Simpan `.p12` & `.mobileprovision` sebagai base64 di secrets `CERTIFICATE_P12_B64`,
     `CERTIFICATE_P12_PASSWORD` jika prefer manual (workflow ini memakai `match` — lihat
     README_IOS bawah untuk alternatif sederhana).
3. Buka tab **Actions** → **Build iOS (tanpa Mac)** → **Run workflow**.
4. Setelah selesai, unduh artifact `RSLOne-ipa` (file `.ipa`).
5. Instal ke iPhone: pakai **Apple Configurator / Xcode (milik rekan)** atau, cara
   paling mudah, unggah `.ipa` ke **TestFlight** lewat situs App Store Connect →
   *TestFlight* (dengan akun App Store Connect + API key — dijelaskan di bagian bawah).

### Jalur C — MacBarang (opsional, jika suatu saat ada akses macOS)

```bash
cd rsione
flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release
# Hasil: build/ios/ipa/*.ipa
```

> Multi-arsitektur & signature: workflow sudah mengeset `EXPORT_METHOD=development`
> secara default. Untuk App Store ganti ke `app-store-connect` (atau `appstore`).

---

## 4b. Akun Apple Developer — prasyarat yang TIDAK bisa dihindari

Tanpa akun ini, Anda **tidak dapat memasang aplikasi native di iPhone** (iOS hanya
mengizinkan aplikasi yang ditandatangani Apple). Ada dua pilihan:

| Jenis akun | Biaya | Dibutuhkan | Keterangan |
|---|---|---|---|
| **Apple ID biasa** | Gratis | 7-hari lisensi pribadi di 1 device & 1 aplikasi | Hanya untuk uji cepat; harus di-*re-sign* tiap 7 hari; tidak bisa TestFlight |
| **Apple Developer Program** | $99/tahun (≈Rp1,5–1,8 jt) | Semua jalur nyata (TestFlight, App Store) | Bisa sampai 100 perangkat & unlimited device via TestFlight |

**Cara daftar Apple Developer Program:**
1. Daftar Apple ID di <https://appleid.apple.com>.
2. Buka <https://developer.apple.com/programs/enroll/> → *Start your Enrollment*.
3. Pilih akun *Individual* (perusahaan butuh D-U-N-S). Verifikasi identitas, bayar $99.
4. Di <https://developer.apple.com/account/>, buat:
   - **Identifiers** → App ID `id.nusamed.rsione` (atau bundle id pilihan Anda).
   - **Devices** → tambahkan UDID iPhone yang akan diuji (untuk development profile).
   - **Certificates** → buat Development & Distribution certificate (key pair di Keychain
     — biasa dilakukan di Mac; untuk cloud, fastlane match bisa generate tanpa Mac).
   - **Profiles** → buat Development provisioning profile untuk perangkat Anda.

> **Penting:** bundle id dan nama aplikasi di App Store Connect harus konsisten dengan
> `id.nusamed.rsione` (atau ganti di `ios/Runner.xcodeproj/project.pbxproj`).

---

## 5. Konfigurasi iOS yang sudah disiapkan

`ios/Runner/Info.plist` sudah memuat:
- `NSCameraUsageDescription` — kamera untuk foto wajah absensi
- `NSLocationWhenInUseUsageDescription` — validasi area absensi
- `NSPhotoLibraryUsageDescription` / `NSPhotoLibraryAddUsageDescription`
- `CFBundleDisplayName = RSL One`, dev region `id`

Bundle ID default: `id.nusamed.rsione`, deployment target iOS 15.0.

---

## 6. Batasan yang harus dipahami

1. **Tidak ada konversi APK → IPA.** Aplikasi ini adalah pembangunan ulang dari hasil
   analisis APK, bukan hasil konversi.
2. **Liveness penuh tidak tersedia** di jalur iOS saat ini; verifikasi wajah memakai
   deteksi ML Kit (jumlah wajah, mata, orientasi kepala) + embedding MobileFaceNet.
3. **Validasi radius server** sepenuhnya bergantung pada respons backend; koordinat
   dikirim apa adanya dan server yang memutuskan.
4. **Skema API belum teruji end-to-end** tanpa akun uji resmi.
