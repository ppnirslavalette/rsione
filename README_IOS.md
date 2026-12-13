# RSL One — Versi iOS

Aplikasi Flutter lintas platform (iOS & Android) yang dibangun ulang dari aplikasi Android
`RSLOne_V1.3.apk` (Flutter, paket `com.ihcnsm.karyaone`).

> **Status:** logika & UI aplikasi selesai dan lulus `flutter analyze` + `flutter test`
> (7/7). Kompilasi iOS **tidak perlu MacBook**: build berjalan di macOS cloud
> (Codemagic). **Build iOS pertama berhasil pada 13 Des 2026** — 5 menit 12 detik,
> commit `fe204c6`, artifact `rsione_1_artifacts.zip` (73 MB) berisi `Runner.xcarchive`.
> Yang belum ada: `.ipa` yang bisa dipasang di iPhone — itu butuh Apple Developer
> Program (lihat bagian 4b).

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
| Jadwal kerja bulanan + pengajuan/perubahan jadwal | ✅ | `/userhc/jadwal/*` (termasuk `ubah/*` dari V1.3) |
| Penugasan / dinas luar + akses HCGA | ✅ | `/userhc/penugasan/*` (termasuk `akseshcga` dari V1.3) |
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
├── ios/
│   ├── Podfile                   # CocoaPods; iOS 15.5, aturan ML Kit
│   └── Runner.xcodeproj          # Target 15.5, armv7 dikecualikan
├── codemagic.yaml                # Build cloud (2 workflow, lihat bagian 4)
└── assets/models/                # mobilefacenet.tflite, silentface.tflite, dll.
```

Repo: <https://github.com/ppnirslavalette/rsione>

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

> `flutter analyze` melaporkan beberapa *info* deprecation `package:flutter/material.dart`.
> Itu berasal dari Flutter SDK versi baru dan tidak memblokir build.

---

## 4. Build iOS — TANPA MacBook, TANPA Xcode lokal

Build iOS secara teknis butuh macOS + Xcode, tetapi berjalan di **runner macOS cloud**.
Dua hal yang perlu dipahami lebih dulu:

1. **`.xcarchive` ≠ `.ipa`.** Tanpa *code signing*, Flutter hanya menghasilkan `.xcarchive`
   (perilaku resmi Flutter: `--no-codesign` → "skipping IPA"). Arsip ini **belum bisa
   dipasang di iPhone**; gunanya membuktikan proyek berhasil dikompilasi untuk iOS.
2. **`.ipa` yang bisa dipasang butuh tanda tangan Apple**, dan itu butuh akun
   **Apple Developer Program** (US$99/tahun). Lihat bagian 4b.

| Workflow | Hasil | Butuh akun Apple? | Kegunaan |
|---|---|---|---|
| Codemagic `ios-build` | `.xcarchive` (tanpa signing) | Tidak | Membuktikan build iOS berhasil |
| Codemagic `ios-testflight` | `.ipa` + unggah ke TestFlight | Ya (Developer Program) | Memasang di iPhone Anda |
| GitHub Actions `ios-build.yml` | `.xcarchive` (tanpa signing) | Tidak | Alternatif Codemagic |

### Jalur utama — Codemagic

Langkah berikut adalah nama tombol yang benar-benar muncul di wizard (dicatat saat
aplikasi pertama kali ditambahkan, 13 Des 2026):

1. Login di <https://codemagic.io/apps>.
2. **Add application** → *Select team*: **Personal account** → **Next: Connect repository**.
3. *Connect repository* → pilih **HTTPS/SSH** → **Next: Add repository**.
4. *Clone repository from URL* → *Repository access*: **Public repository**
   (repo ini publik, jadi tidak perlu username/token) → *Repository URL*:
   `https://github.com/ppnirslavalette/rsione.git`.
5. *Select project type*: **Flutter** → **Finish: Add application**.
   Codemagic membaca `codemagic.yaml` di akar repo (tab *codemagic.yaml* pada halaman aplikasi).
6. **Start your first build** / **Start new build** → popup *Specify build configuration*:
   *Build branch* = `main`, *Select file workflow* = **iOS Archive (tanpa signing)**
   → **Start new build**.
7. Setelah selesai, unduh `.xcarchive` dari bagian *Artifacts* di halaman build.

> Dengan jalur HTTPS/SSH, build dijalankan **manual**. Build otomatis setiap push
> membutuhkan penyedia **GitHub** (aplikasi "Codemagic CI/CD"), dan GitHub akan meminta
> verifikasi identitas lewat email saat memasangnya — pilih *Only select repositories*
> agar aksesnya terbatas ke repo ini saja.
4. **Dengan akun Apple Developer Program (US$99/tahun, lihat bagian 4b):**
   1. Buat **App Store Connect API key** di
      <https://appstoreconnect.apple.com/access/integrations/api> (akses *App Manager*).
      Catat Issuer ID & Key ID, lalu unduh file `.p8` — **hanya bisa diunduh sekali**.
   2. Buat **app record** untuk aplikasi ini di App Store Connect.
   3. Di Codemagic: **Team settings → Integrations → Developer Portal → Manage keys**,
      tambahkan key tadi dan beri nama **`RSLOne App Store Connect`**. Nama ini harus
      persis sama dengan `integrations.app_store_connect` di `codemagic.yaml`
      (ubah salah satunya bila Anda memakai nama lain).
   4. Jalankan workflow `ios-testflight`. Codemagic menandatangani aplikasi untuk
      bundle id `id.nusamed.rsione` dan mengunggahnya ke TestFlight.
5. Di iPhone: pasang aplikasi **TestFlight** dari App Store, buka undangan build,
   lalu pasang.

> Keikutsertaan akun GitHub saat login Codemagic memberi Codemagic akses baca ke repo.
> Repo `rsione` bersifat publik sehingga langsung terlihat.

### Jalur alternatif — GitHub Actions

Workflow `.github/workflows/ios-build.yml` menghasilkan `.xcarchive` tanpa signing.
Catatan: file di `.github/workflows/` **hanya bisa di-push** dengan token yang memiliki
izin *Workflows: Read and write* (fine-grained) atau scope `workflow` (classic). Token
yang dipakai untuk push awal belum punya izin itu, sehingga file ini belum ada di repo.

### Jika suatu saat punya akses Mac

```bash
cd rsione
flutter pub get
flutter build ipa --release          # perlu signing di Xcode (Team Anda)
# Hasil: build/ios/ipa/*.ipa
```

---

## 4b. Akun Apple Developer — tidak bisa dihindari untuk pasang di iPhone

iOS hanya menjalankan aplikasi yang ditandatangani Apple.

| Jenis akun | Biaya | Keterangan |
|---|---|---|
| **Apple ID biasa** | Gratis | Signing pribadi 7 hari, 1 perangkat; tidak bisa TestFlight; perlu Mac/Xcode untuk memasang |
| **Apple Developer Program** | US$99/tahun | TestFlight (hingga 10.000 penguji), App Store, signing via Codemagic |

**Cara daftar Apple Developer Program:**
1. Daftar Apple ID di <https://appleid.apple.com>.
2. Buka <https://developer.apple.com/programs/enroll/> → *Start your Enrollment*.
3. Pilih akun *Individual* (perusahaan butuh D-U-N-S). Verifikasi identitas, bayar US$99.

> **Penting:** bundle id di proyek adalah `id.nusamed.rsione`. Nama ini mengandung
> merek pihak lain (Nusamed). Untuk akun Developer Anda sendiri, sebaiknya ganti ke
> bundle id milik Anda — mis. `id.rslavalette.rsione` — di
> `ios/Runner.xcodeproj/project.pbxproj` dan `codemagic.yaml`, karena App ID unik
> secara global dan `id.nusamed.*` kemungkinan sudah terdaftar oleh pemilik aslinya.

---

## 5. Konfigurasi iOS yang sudah disiapkan

`ios/Runner/Info.plist` memuat:
- `NSCameraUsageDescription` — kamera untuk foto wajah absensi
- `NSLocationWhenInUseUsageDescription` — validasi area absensi
- `NSPhotoLibraryUsageDescription` / `NSPhotoLibraryAddUsageDescription`
- `CFBundleDisplayName = RSL One`, dev region `id`

Pengaturan build:
- **Deployment target iOS 15.5** (minimum yang dituntut ML Kit; bisa dinaikkan, tidak boleh diturunkan).
- **`armv7` dikecualikan** di ketiga konfigurasi target Runner (ML Kit tidak mendukung 32-bit).
- **CocoaPods** untuk seluruh plugin: `tflite_flutter`, `google_mlkit_face_detection`,
  `google_mlkit_commons`, dan `flutter_secure_storage` hanya mendukung CocoaPods.
  Karena itu CI menjalankan `flutter config --no-enable-swift-package-manager`.
  Aman karena tidak ada plugin di proyek ini yang *hanya* mendukung SPM.

---

## 6. Batasan yang harus dipahami

1. **Tidak ada konversi APK → IPA.** Aplikasi ini pembangunan ulang dari hasil analisis
   APK, bukan hasil konversi, dan **bukan aplikasi resmi IHC Nusamed**.
2. **Liveness penuh tidak tersedia** di jalur iOS; verifikasi wajah memakai deteksi
   ML Kit (jumlah wajah, mata, orientasi kepala) + embedding MobileFaceNet.
3. **Validasi radius server** sepenuhnya bergantung pada respons backend; koordinat
   dikirim apa adanya dan server yang memutuskan.
4. **Skema API belum teruji end-to-end** tanpa akun uji resmi.
5. **Ikon aplikasi dan layar pembuka masih bawaan Flutter.** Build pertama memberi
   peringatan: *App icon is set to the default placeholder icon* dan *Launch image is
   set to the default placeholder launch image*. Ganti keduanya sebelum aplikasi
   dipakai orang lain.
6. **Yang belum teruji.** Workflow `ios-testflight` belum pernah dijalankan (butuh
   akun Apple). Pada workflow `ios-build`, langkah analisis/unit test sengaja tidak
   memblokir build, jadi build yang berhasil tidak membuktikan tes lulus di CI.
