# Spesifikasi Desain & Teknis Redesign IoTernak App & Backend

Tanggal: 15 Oktober 2026  
Status: Approved

---

## 1. Latar Belakang & Tujuan
Tujuan proyek ini adalah mentransformasi tampilan dan pengalaman pengguna (UI/UX) pada **IoTernak App** agar memiliki estetika visual premium yang bersih, modern, dan tenang layaknya **Betternak App**, dengan tetap mempertahankan esensi dan identitas fungsional IoTernak.

Pekerjaan ini mencakup:
1. **Pembaruan Aset & Tema**: Mengadopsi palet warna hangat (*Warm Cream Canvas* `#FFFDF7`), *flat cards* dengan *hairline border* (`#E2E8F0`), tanpa *drop shadow* tebal.
2. **Onboarding Baru**: Menggantikan halaman *onboarding* lama dengan *intro slider* interaktif 3 *slide* dinamis persis Betternak (dilengkapi morphing 3D ioPakan dan transisi *swipe-up* ke auth), disesuaikan untuk logo dan nama IoTernak.
3. **Manajemen Kandang Komprehensif**: Mengadopsi halaman manajemen kandang Betternak secara utuh (Agenda, Populasi & Siklus Umur DOC, Pakan & Silo Storage, Kesehatan & Vaksinasi, serta Keuangan Transaksi Riil).
4. **Halaman Profil Minimalis**: Perombakan visual profil ala Betternak dengan tetap mempertahankan fitur IoTernak (status perangkat online/offline, paket langganan, dan WhatsApp customer support).
5. **Home Page & Username Perangkat**: Mempertahankan susunan kartu utama IoTernak namun menyertakan *Username / Nama Kustom Perangkat* pada kartu IoPeka dan IoPakan.
6. **Halaman Detail Perangkat & IoPakan**:
   - Menampilkan dan memungkinkan pengeditan *Username* perangkat secara langsung.
   - Mengubah opsi takaran pakan dari tombol diskrit (*sedikit/sedang/banyak*) menjadi **Slider Putaran Pakan (1 s/d 5 Putaran)** dengan perkiraan gram (`~25g` s/d `~125g`).
   - Mengganti hero image IoPakan dengan render 3D *realistic feeder* dan bayangan elips lembut.
7. **Backend & VPS**:
   - Menambahkan endpoint `PUT /api/devices/:deviceId/name` pada `ioternak_backend` untuk menyimpan nama kustom perangkat ke tabel `devices`.
   - Sinkronisasi perubahan backend ke VPS `38.103.170.74` (`/root/ioternak_backend`) dan restart PM2 `ioternak-backend`.
   - Mengompilasi `flutter build web` dan merilis hasilnya ke `/var/www/ioternak-web` (port 8085).

---

## 2. Arsitektur Komponen & Alur Data

### 2.1 Sinkronisasi Aset Visual
Aset yang disalin dari `betternak_app` ke `ioternak_app`:
- `assets/images/onboarding/`: `hp.png`, `kandang.png`, `lingkaran.png`, `ayam.png`, `iopakan.png`
- `assets/images/manajemenkandang/`: `telur.png`, `pakan.png`, `fasestarter.png`, `fasegrower.png`, `fasefinisher.png`, `fasebrooding.png`, `chartnaik.png`, `chartturun.png`, `ayambroiler.png`, `ayampetelur.png`
- `assets/icons/`: `iopakan.png`, `iopakanshadow.png`, `iopakanicon.png`, dan `assets/props/iopakanrill.png`
Folder-folder ini didaftarkan secara eksplisit di `pubspec.yaml`.

### 2.2 Alur Onboarding
- File target: `lib/features/0_splash/view/onboarding_page.dart` (direfaktor menggunakan arsitektur `IntroSliderPage`).
- Menggunakan `PageController` dengan 3 slide:
  - Slide 1: Ringkasan pemantauan kandang terintegrasi.
  - Slide 2: Otomasi penjadwalan dan kontrol pakan.
  - Slide 3: Visualisasi hero 3D ioPakan dengan gesture drag vertikal interaktif yang memunculkan preview formulir Login/Register.
- Teks dan logo menggunakan `assets/images/logo.png` dan nama "IoTernak".
- Penyimpanan flag: memanggil `StorageService.setOnboardingComplete()`.

### 2.3 Manajemen Kandang (`KandangManagementPage`)
- File target: `lib/features/5_kandang_management/view/kandang_management_page.dart`.
- Menampilkan 5 pilar manajemen kandang:
  1. **Agenda Harian**: Jadwal pakan harian riil (sinkron dengan IoPakan) + tugas kebersihan kandang dengan checklist status selesai.
  2. **Populasi & Siklus**: Statistik populasi ayam hidup, persentase mortalitas, fase umur DOC saat ini (Brooding / Starter / Grower / Finisher) beserta kurva target bobot.
  3. **Pakan**: Status isi Silo pakan dalam kilogram, takaran per pemberian (gram), serta frekuensi pemberian harian.
  4. **Kesehatan**: Indikator status ayam ("Prima"), tabel vaksinasi (ND Hitchner, Gumboro, dsb) dengan status sudah/belum dilakukan.
  5. **Keuangan**: Rekapitulasi transaksi keuangan riil (pakan, listrik, bibit DOC, hasil panen) dengan form tambah transaksi.
- Data disimpan secara persisten di `StorageService` dan terhubung ke API backend.

### 2.4 Halaman Profil (`ProfilePage`)
- File target: `lib/features/4_profile/view/profile_page.dart`.
- Menggunakan palet warm cream dan kartu datar putih.
- Komponen:
  - Header profil ringkas: Nama pengguna, nomor telepon, dan lokasi kota.
  - Tombol edit profil yang membuka modal bottom sheet untuk memperbarui nama dan kota.
  - Kartu **Perangkat Saya**: Daftar perangkat terhubung (IoPeka & IoPakan), menampilkan ID dan username perangkat beserta status online/offline dot hijau/abu-abu.
  - Kartu **Langganan IoTernak**: Paket aktif dan masa berlaku.
  - Tombol **Bantuan WhatsApp**: Tautan direct ke customer care `+62 831-9739-1127`.
  - Tombol **Keluar Akun (Logout)** dengan konfirmasi dialog aman.

### 2.5 Halaman Home & Device Username
- File target: `lib/features/2_Dashboard/view/home_page.dart`.
- Menjaga susunan komponen utama IoTernak: Ringkasan kandang dan kartu cuaca.
- Memperbarui `_buildIoPekaCard()` dan `_buildIoPakanCard()`:
  - Membaca username perangkat dari `StorageService` (misal `storage.getPakanName()`, `storage.getSensorName()`).
  - Menampilkan nama perangkat sebagai judul kartu, dengan subjudul tipe perangkat (*Monitoring Suhu & Amonia* / *Dispenser Pakan Otomatis*).
  - Menampilkan ID perangkat dan status online/ringkasan data secara elegan.

### 2.6 Halaman Detail IoPakan (`SchedulePage`)
- File target: `lib/features/3_schedule/view/schedule_page.dart`.
- **Header & Username**:
  - Menampilkan username perangkat di bagian atas dengan tombol edit nama.
  - Saat diedit, pengguna dapat menyimpan nama baru yang langsung di-update ke `StorageService` dan endpoint backend `PUT /api/devices/:deviceId/name`.
- **Hero Image**:
  - Menggunakan gambar 3D feeder `assets/icons/iopakan.png` (fallback `assets/props/iopakanrill.png`) dengan bayangan elips realistis.
- **Dialog Tambah / Ubah Jadwal Pakan**:
  - Pemilihan waktu jam & menit menggunakan Cupertino Time Picker 24 jam.
  - Bagian takaran: **Slider Putaran (1 s/d 5 Putaran)** dengan badge keterangan putaran & estimasi gram (`~25g` s/d `~125g`).
  - Simpan format jadwal ke format string `"HH:mm|<rotations>"` atau sinkron ke `ScheduleSlot`.

---

## 3. Pembaruan Backend & Database (`ioternak_backend`)

### 3.1 Endpoint Baru: Update Device Name
- **Route**: `PUT /api/devices/:deviceId/name`
- **Payload**:
  ```json
  {
    "device_name": "Mesin Pakan Kandang Belakang"
  }
  ```
- **Query**:
  ```sql
  UPDATE devices 
  SET device_name = $1 
  WHERE device_id = $2
  RETURNING device_id, device_name, type;
  ```
- **Response**:
  ```json
  {
    "status": "success",
    "message": "Nama perangkat berhasil diperbarui",
    "data": {
      "device_id": "IOPAKAN_E80B18FE8CE",
      "device_name": "Mesin Pakan Kandang Belakang"
    }
  }
  ```

### 3.2 Endpoint Eksisting Terkait
- `/api/my-devices?user_id=...` sudah mengambil kolom `d.*` dari tabel `devices`, sehingga otomatis memuat `device_name`.
- `/api/devices/:deviceId/portion-config` (GET & PUT) sudah tersedia untuk konfigurasi putaran servo/stepper (1 s/d 5 putaran).

---

## 4. Alur Deployment ke VPS (`38.103.170.74`)

1. **Sinkronisasi Backend**:
   - Salin file backend yang diperbarui (`server.js`, dsb.) ke VPS `/root/ioternak_backend/`.
   - Jalankan `pm2 restart ioternak-backend` via plink.
   - Uji endpoint dengan `curl` dari VPS atau terminal lokal.
2. **Build & Rilis Frontend Flutter Web**:
   - Jalankan `flutter build web --release` pada `D:/iot/ioternak/ioternak_app` dengan konfigurasi environment temp yang aman.
   - Arsipkan `build/web` menjadi tarball.
   - Unggah tarball ke VPS via `pscp.exe` dan ekstrak ke `/var/www/ioternak-web/`.
   - Pastikan kepemilikan file `chown -R www-data:www-data /var/www/ioternak-web`.
   - Verifikasi akses web di `http://38.103.170.74:8085/`.

---

## 5. Rencana Pengujian & Kriteria Sukses
1. **Verifikasi Aset**: Semua gambar ter-load tanpa `AssetImage` error atau 404.
2. **Uji Onboarding**: Tiga slide bergeser mulus, morphing ioPakan berotasi/bergeser secara presisi, tombol lewati dan swipe-up berfungsi menuju auth.
3. **Uji Manajemen Kandang**: Tab dan aspek (Agenda, Populasi, Pakan, Kesehatan, Keuangan) dapat dibuka, data tersimpan persisten.
4. **Uji Profil**: Edit profil berhasil memperbarui nama dan kota, daftar perangkat dan langganan tampil rapi.
5. **Uji Device Username**:
   - Nama perangkat tampil di kartu Home Page.
   - Nama perangkat dapat diedit di halaman detail IoPakan dan tersimpan di server.
6. **Uji Takaran Pakan**:
   - Dialog jadwal pakan menampilkan Slider 1-5 Putaran dengan badge gram.
   - Jadwal tersimpan dan terkirim dengan benar ke backend / MQTT.
7. **Uji Server Produksi**:
   - Backend PM2 online tanpa error.
   - Flutter web di `http://38.103.170.74:8085/` aktif dan menampilkan perubahan terbaru.
