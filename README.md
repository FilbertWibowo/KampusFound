# KampusFound — Sistem Lost & Found Barang Mahasiswa UNTIDAR

**Kelompok 4 — Sistem Web dan Seluler Lanjut (SWSL)**
Universitas Tidar (Kampus Tuguran & Kampus Sidotopo) · Dosen Pengampu: Imam Adi Nata
**Video Demo Aplikasi (Pertemuan 12):** https://youtu.be/QMRpFh3JUTU

| No | Nama Anggota | NIM | Peran |
|---:|---|---|---|
| 1 | Filbert Wibowo | 2440506049 | Mobile Client, Integrasi Offline & Sinkronisasi |
| 2 | Satrio Putro Utomo | 2440506063 | UI/UX, StateView, Optimasi Anti-Lag & Dokumentasi |
| 3 | Jabbar Hakim | 2440506076 | Backend REST API, SQLite 3NF & Upload Foto |
| 4 | Tio Restu | 2440506074 | Keamanan (RBAC, OWASP API1), Auto-Matching & Pengujian |

---

## Indeks Artefak Proyek (Dari Pertemuan Awal sampai Akhir)

| No | Pertemuan / Tahap | Tag Rilis | Folder & Berkas Deliverable |
|---:|---|---|---|
| **01** | Pertemuan 8 — Analisis Kebutuhan | `v0.1.0` | `docs/01_Pertemuan08_Analisis_Kebutuhan/01_Usulan_Topik_Proyek_KampusFound.docx` |
| **02** | Pertemuan 10 — Perancangan Sistem | `v0.2.0` | `docs/02_Pertemuan10_Perancangan_Sistem/01_SWSL10_Kel4_KampusFound_Rancangan.pdf` & `.docx` |
| **03** | Pertemuan 11 — Implementasi Backend & REST API | `v0.3.0` | `kampusfound_backend/`, `test_integration.php`, `postman_collection.json`, `.env.example`, `.github/workflows/tests.yml`, `docs/03_Pertemuan11_Implementasi_Backend_API/` |
| **04** | Pertemuan 12 — Implementasi Client & Integrasi | `v0.4.0` | `kampusfound_mobile/`, `test/kampusfound_controller_test.dart`, `tool/uji_integrasi.dart`, `docs/04_Pertemuan12_Implementasi_Client_Integrasi/` |

---

## Cara Menjalankan Aplikasi Lokal

### 1. Backend REST API v0.4.0 (PHP 8.3 + SQLite 3NF)
```powershell
php -S 127.0.0.1:8000 -t kampusfound_backend/public
```
Database SQLite (`kampusfound_backend/database/kampusfound.sqlite`) beserta akun seeder dan 6 barang temuan berfoto dibuat otomatis pada permintaan pertama. Verifikasi: `GET http://127.0.0.1:8000/api/v1/health`.

### 2. Frontend Flutter Client v0.4.0
```powershell
cd kampusfound_mobile
flutter pub get

# Mode Web Release (Optimal 60fps tanpa lag)
flutter build web --release
php -S 127.0.0.1:5000 -t build/web

# Android Emulator
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api/v1
```
Buka `http://127.0.0.1:5000` di peramban.

---

## Akun Demo (Seeder Otomatis)

| Peran | Email | Kata Sandi |
|---|---|---|
| Mahasiswa (Filbert) | `filbert.wibowo@students.untidar.ac.id` | `KampusFound2026!` atau `password123` |
| Mahasiswa (Satrio) | `satrio@students.untidar.ac.id` | `KampusFound2026!` atau `password123` |
| Petugas Keamanan (Satpam) | `satpam@untidar.ac.id` | `KampusFound2026!` atau `password123` |
| Admin Kemahasiswaan | `admin@untidar.ac.id` | `KampusFound2026!` atau `password123` |

---

## Pengujian Otomatis (100% Lulus)

```powershell
# 1. Uji integrasi backend (16/16 PASS)
php test_integration.php

# 2. Analisis statis & Unit/State Test Flutter dengan MockClient (9/9 PASS)
cd kampusfound_mobile
flutter analyze
flutter test

# 3. Uji integrasi nyata Client <-> API (16/16 LULUS)
dart run tool/uji_integrasi.dart
```
