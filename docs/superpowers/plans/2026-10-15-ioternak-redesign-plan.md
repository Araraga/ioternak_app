# IoTernak App Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesign IoTernak App to match Betternak App's clean, minimalist visual style (onboarding, cage management, profile, 3D feeder hero, rotation slider takaran), add device username support across Home and Detail, update the backend API, and deploy to VPS.

**Architecture:** Adopt Betternak's design token system (warm cream `#FFFDF7`, flat cards, hairline borders `#E2E8F0`, forest green accent) while retaining IoTernak's business logic, device types, and backend services. Add device username persistence in backend PostgreSQL and Flutter `StorageService`.

**Tech Stack:** Flutter 3.x (Dart), Express.js backend (Node.js), HiveMQ MQTT, PostgreSQL on Linux VPS (`38.103.170.74`), Nginx, PM2.

**Spec:** `docs/superpowers/specs/2026-10-15-ioternak-redesign-spec.md`

## Global Constraints

- Latar belakang utama: `AppColors.warmCream` (`#FFFDF7` / `#F8F9FA`).
- Kartu: Berlatar putih, border hairline `#E2E8F0`, tanpa drop shadow tebal (`boxShadow: null` atau sangat lembut).
- Identitas IoTernak dipertahankan: Logo `assets/images/logo.png`, nama "IoTernak", layanan IoTernak (langganan, WhatsApp CS, sensor IoPeka, feeder IoPakan).
- Device ID (seperti `IOPAKAN_001` atau `IOPAKAN_E80B18FE8CE`) bersifat immutable; yang dapat diubah dan ditampilkan adalah *device username / alias*.
- Opsi takaran pakan piringan pada IoPakan: Slider Putaran (1 s/d 5 Putaran) dengan kalkulasi `~25g` per putaran.
- Low C: drive space constraint: Ekspor `TEMP="D:/Temp"` dan `TMP="D:/Temp"` sebelum menjalankan perintah Flutter build/test.

## Review Focus

- **Asset 404/Missing**: Semua aset visual baru (`assets/images/onboarding/*`, `assets/images/manajemenkandang/*`, `assets/icons/*`) harus terdaftar di `pubspec.yaml` dan bisa di-load runtime tanpa exception.
- **Device Username Fallback**: Jika perangkat belum memiliki `device_name`, UI harus fallback dengan anggun ke nama default (misal *"Mesin Pakan <ID>"* atau *"Sensor IoPeka"*).
- **Slider Takaran Granularity**: Slider harus memiliki 5 step diskrit (1, 2, 3, 4, 5) dan mengupdate nilai gram secara realtime pada badge dialog.
- **Gestur Onboarding & Swipe-Up**: Transisi dari slide 3 ke halaman auth harus mulus tanpa hentakan layout.
- **Kandang Management Persistence**: Data agenda, checklist vaksinasi, dan transaksi keuangan harus tersimpan di local storage dan tidak hilang saat navigasi tab.

---

### Task 1: Aset Visual & Token Desain Tema

**Files:**
- Create: `assets/images/manajemenkandang/*` (disalin dari `betternak_app`)
- Create: `assets/images/onboarding/*` (disalin dari `betternak_app`)
- Create: `assets/icons/iopakan.png`, `assets/icons/iopakanshadow.png`, `assets/props/iopakanrill.png`
- Modify: `pubspec.yaml`
- Modify: `lib/core/constants/app_colors.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Produces: `AppColors.warmCream` (`Color(0xFFFFFDF7)`), `AppColors.forestGreen` (`Color(0xFF16A34A)`), `AppColors.cardBorder` (`Color(0xFFE2E8F0)`).

- [ ] **Step 1: Salin aset visual dari betternak_app ke ioternak_app**
  Salin folder gambar onboarding, manajemen kandang, dan icon feeder realistis.

- [ ] **Step 2: Perbarui `pubspec.yaml`**
  Daftarkan path aset baru:
  ```yaml
    - assets/images/onboarding/
    - assets/images/manajemenkandang/
    - assets/icons/
    - assets/props/
  ```

- [ ] **Step 3: Perbarui token warna pada `lib/core/constants/app_colors.dart`**
  Tambahkan konstanta warna `warmCream`, `forestGreen`, `pastureGreen`, `cardBorder`, dan `textDark`.

- [ ] **Step 4: Jalankan `flutter pub get` dan verifikasi integritas aset**
  Periksa tidak ada error resolving assets.

- [ ] **Step 5: Commit**
  `git commit -m "feat: add design tokens and assets from betternak"`

---

### Task 2: Backend API — Device Name Endpoint

**Files:**
- Modify: `D:/iot/ioternak/ioternak_backend/server.js`
- Test: `D:/iot/ioternak/ioternak_backend/test_device_name.js`

**Interfaces:**
- Produces: `PUT /api/devices/:deviceId/name` with body `{ "device_name": String }` returning `{ "status": "success", "data": { "device_id", "device_name" } }`.

- [ ] **Step 1: Buat test skrip verifikasi endpoint device name**
  Uji request PUT ke endpoint dengan device id dummy/terdaftar.

- [ ] **Step 2: Implementasikan endpoint `PUT /api/devices/:deviceId/name` di `server.js`**
  Ambil `deviceId` dari params dan `device_name` dari body, jalankan query update ke tabel `devices`.

- [ ] **Step 3: Pastikan `/api/my-devices` menyertakan `device_name`**
  Periksa SELECT statement pada `/api/my-devices` sudah menyertakan `d.device_name`.

- [ ] **Step 4: Jalankan tes lokal**
  Verifikasi query dan handler berhasil mengembalikan HTTP 200 dengan payload JSON yang benar.

- [ ] **Step 5: Sinkronisasi dan restart PM2 di VPS `38.103.170.74`**
  Kirim file `server.js` via `pscp.exe` dan jalankan `pm2 restart ioternak-backend` via `plink.exe`.

- [ ] **Step 6: Commit backend**
  `git commit -m "feat: add PUT /api/devices/:deviceId/name endpoint"`

---

### Task 3: Service Layer (`StorageService` & `ApiService`)

**Files:**
- Modify: `lib/core/services/storage_service.dart`
- Modify: `lib/core/services/api_service.dart`
- Modify: `lib/core/constants/api_endpoints.dart`
- Test: `test/services_test.dart`

**Interfaces:**
- Produces:
  - `StorageService.getPakanName() -> String`
  - `StorageService.setPakanName(String name) -> Future<void>`
  - `StorageService.getSensorName() -> String`
  - `StorageService.setSensorName(String name) -> Future<void>`
  - `ApiService.updateDeviceName(String deviceId, String name) -> Future<bool>`

- [ ] **Step 1: Tulis unit test untuk `StorageService` device name dan `ApiService.updateDeviceName`**
  Uji penyimpanan lokal dan pemanggilan HTTP PUT endpoint.

- [ ] **Step 2: Implementasi endpoint helper di `api_endpoints.dart`**
  `static String updateDeviceName(String deviceId) => '$baseUrl/api/devices/$deviceId/name';`

- [ ] **Step 3: Implementasi getter & setter di `storage_service.dart`**
  Simpan key `pakan_name` dan `sensor_name` dengan fallback yang aman.

- [ ] **Step 4: Implementasi `updateDeviceName` di `api_service.dart`**
  Kirim HTTP PUT ke backend dengan `jsonEncode({'device_name': name})`.

- [ ] **Step 5: Jalankan tes service**
  Verifikasi tes lulus.

- [ ] **Step 6: Commit**
  `git commit -m "feat: add device name storage and api methods"`

---

### Task 4: Onboarding Baru (`IntroSliderPage`)

**Files:**
- Modify: `lib/features/0_splash/view/onboarding_page.dart`
- Test: `test/onboarding_test.dart`

**Interfaces:**
- Consumes: `StorageService.setOnboardingComplete()`
- Produces: `OnboardingPage` widget dengan 3 slide interaktif, visual kandang, morphing ioPakan, dan swipe-up preview ke Login.

- [ ] **Step 1: Buat widget test untuk `OnboardingPage`**
  Pastikan widget merender 3 halaman dan tombol "Lewati".

- [ ] **Step 2: Refaktor `onboarding_page.dart` menggunakan arsitektur slider Betternak**
  - Implementasikan `PageController`, `_bubbleController`, dan `_exitController`.
  - Pasang Slide 1 (pemantauan lingkungan), Slide 2 (otomasi pakan), dan Slide 3 (hero morphing ioPakan).
  - Hubungkan tombol navigasi menuju `LoginPage`.
  - Sesuaikan teks dan branding untuk "IoTernak" dan logo `assets/images/logo.png`.

- [ ] **Step 3: Verifikasi build dan interaktivitas slider**
  Pastikan swipe horizontal, morphing posisi ioPakan, dan transisi ke login berjalan mulus.

- [ ] **Step 4: Commit**
  `git commit -m "feat: modernize onboarding with 3-slide morphing intro slider"`

---

### Task 5: Halaman Manajemen Kandang Komprehensif

**Files:**
- Modify: `lib/features/5_kandang_management/view/kandang_management_page.dart`
- Test: `test/kandang_management_test.dart`

**Interfaces:**
- Produces: `KandangManagementPage` dengan 5 pilar (Agenda, Populasi, Pakan, Kesehatan, Keuangan), modal popup, dan penyimpanan lokal.

- [ ] **Step 1: Buat test widget `KandangManagementPage`**
  Pastikan halaman merender kartu ringkasan kuantitas, siklus, silo pakan, dan rekap keuangan.

- [ ] **Step 2: Porting dan sesuaikan modul `KandangManagementPage` dari Betternak**
  - Pasang subview: Agenda Harian dengan checklist, Populasi dengan kurva fase umur DOC, Pakan Silo kg & takaran gram, Kesehatan & Vaksinasi, serta Keuangan pemasukan & pengeluaran.
  - Hubungkan dengan `StorageService` IoTernak agar seluruh mutasi nilai tersimpan persisten.
  - Gunakan palet `AppColors.warmCream` dan flat cards dengan hairline border `#E2E8F0`.

- [ ] **Step 3: Verifikasi interaksi modal form**
  Uji tambah transaksi keuangan, ubah agenda harian, dan sesuaikan takaran pakan harian.

- [ ] **Step 4: Commit**
  `git commit -m "feat: implement full betternak-style cage management page"`

---

### Task 6: Redesign Halaman Profil

**Files:**
- Modify: `lib/features/4_profile/view/profile_page.dart`
- Test: `test/profile_page_test.dart`

**Interfaces:**
- Consumes: `StorageService`, `ApiService`
- Produces: `ProfilePage` dengan header minimalis, bottom sheet edit profil, daftar perangkat IoTernak dengan status online/offline, paket langganan, kontak WA support, dan logout.

- [ ] **Step 1: Buat test widget `ProfilePage`**
  Verifikasi elemen header, kartu perangkat, dan tombol aksi ter-render dengan baik.

- [ ] **Step 2: Desain ulang UI `profile_page.dart`**
  - Terapkan layout kartu krem hangat dan flat card styling.
  - Sediakan modal bottom sheet untuk edit nama pengguna dan kota.
  - Tampilkan kartu perangkat terhubung dengan indikator status dot hijau/abu-abu.
  - Pertahankan tautan bantuan WhatsApp CS IoTernak dan kartu paket langganan.

- [ ] **Step 3: Verifikasi fungsi edit profil dan logout**
  Pastikan data nama dan kota ter-update di local storage dan layar segera refresh.

- [ ] **Step 4: Commit**
  `git commit -m "feat: redesign profile page with minimalist styling and ioternak identity"`

---

### Task 7: Halaman Home & Username Perangkat

**Files:**
- Modify: `lib/features/2_Dashboard/view/home_page.dart`
- Test: `test/home_device_cards_test.dart`

**Interfaces:**
- Consumes: `StorageService.getPakanName()`, `StorageService.getSensorName()`
- Produces: Kartu IoPeka dan IoPakan pada Home Page yang menampilkan nama kustom/username perangkat.

- [ ] **Step 1: Buat test kartu perangkat di Home Page**
  Verifikasi teks username perangkat muncul pada kartu IoPeka dan IoPakan.

- [ ] **Step 2: Perbarui `_buildIoPekaCard()` dan `_buildIoPakanCard()` di `home_page.dart`**
  - Ambil username dari storage atau fallback ke nama default.
  - Tampilkan username secara jelas di atas subjudul fungsi alat.
  - Pastikan styling kartu tetap bersih dan selaras dengan tema baru.

- [ ] **Step 3: Verifikasi sinkronisasi saat kembali dari halaman detail**
  Saat nama diedit di detail, kartu di Home Page langsung menampilkan nama terbaru.

- [ ] **Step 4: Commit**
  `git commit -m "feat: display device username on home page device cards"`

---

### Task 8: Halaman Detail IoPakan (Hero Feeder 3D & Slider Putaran)

**Files:**
- Modify: `lib/features/3_schedule/view/schedule_page.dart`
- Test: `test/schedule_page_test.dart`

**Interfaces:**
- Consumes: `StorageService`, `ApiService`
- Produces: Halaman detail IoPakan dengan nama perangkat yang dapat diedit, gambar 3D feeder realistis, serta dialog jadwal pakan dengan slider putaran 1-5.

- [ ] **Step 1: Buat test dialog jadwal pakan dengan slider putaran**
  Uji slider putaran 1 s/d 5 menghasilkan teks badge putaran dan gram yang akurat.

- [ ] **Step 2: Ganti Hero Image IoPakan dengan model 3D realistis**
  Gunakan `assets/icons/iopakan.png` (fallback `assets/props/iopakanrill.png`) dengan bayangan elips realistis.

- [ ] **Step 3: Tambahkan fitur edit username perangkat pada header**
  Tambahkan field inline / modal edit nama perangkat yang tersimpan ke local storage dan backend `PUT /api/devices/:deviceId/name`.

- [ ] **Step 4: Ubah pemilih takaran menjadi Slider Putaran (1 s/d 5 Putaran)**
  - Hapus tombol diskrit "sedikit/sedang/banyak".
  - Pasang `Slider` dengan nilai 1.0 s/d 5.0 (divisions: 4), badge `${val.round()} Putaran (~${val.round() * 25}g)`.
  - Format penyimpanan jadwal disesuaikan agar kompatibel dengan sistem pakan otomatis.

- [ ] **Step 5: Verifikasi interaktivitas dan penyimpanan jadwal**
  Pastikan jadwal baru tersimpan dan terkirim ke backend.

- [ ] **Step 6: Commit**
  `git commit -m "feat: implement 3D feeder hero and rotation slider on iopakan detail page"`

---

### Task 9: Build Web, Deployment VPS & Verifikasi Menyeluruh

**Files:**
- Output: `build/web/*`
- Remote: `/var/www/ioternak-web/` pada VPS `38.103.170.74`

- [ ] **Step 1: Jalankan kompilasi Flutter Web produksi**
  Set `TEMP="D:/Temp"` dan `TMP="D:/Temp"` lalu jalankan:
  `flutter build web --release`

- [ ] **Step 2: Kompres hasil build ke tarball**
  Buat file `ioternak_web_dist.tar.gz`.

- [ ] **Step 3: Transfer ke VPS via `pscp.exe`**
  Upload ke `/tmp/ioternak_web_dist.tar.gz`.

- [ ] **Step 4: Ekstrak ke `/var/www/ioternak-web/` dan atur permission**
  Jalankan perintah `tar -xzf` dan `chown -R www-data:www-data /var/www/ioternak-web` via `plink.exe`.

- [ ] **Step 5: Verifikasi live URL di `http://38.103.170.74:8085/`**
  Uji response HTTP 200 dan periksa halaman aktif di browser/curl.

- [ ] **Step 6: Final commit & push ke Git**
  Push branch `main` ke repository GitHub.
