# Product Requirements Document (PRD) — ReportKing (v1.1)

**Versi:** 1.1 (Revisi Scope)  
**Tanggal:** 30 November 2026  
**Platform:** Flutter (Android, iOS, & Web Preview)  
**Target Repository:** `ReportKing`

---

## 1. Ringkasan Produk

**ReportKing** adalah aplikasi logbook pribadi berbasis Flutter untuk:
1. **Menyimpan Daftar Wi-Fi / Access Point** secara lokal (fokus pada **SSID**, **Password**, keterangan AP/lokasi, copy cepat, dan QR Wi-Fi). Data Wi-Fi bersifat **lokal saja** dan tidak di-push ke logbook GitHub.
2. **Mencatat Logbook Harian (Maganghub Format)** yang langsung di-push ke repository GitHub (`Maganghub-logbook.txt` dan opsional `Maganghub-logbook.md`) dengan cara **menambahkan (append) entri tanggal baru** di bawah riwayat yang sudah ada di GitHub.
3. **Mencatat Project & Riwayat Perawatan**: mendokumentasikan project yang dikerjakan/diselesaikan (bagaimana berjalan & apa yang dituntaskan) serta riwayat perawatan perangkat/jaringan.

---

## 2. Ruang Lingkup Fitur

### 2.1 Penyimpan Wi-Fi / Access Point (Lokal)
Dirancang ringkas untuk mengelola 4–5+ perangkat Wi-Fi yang di-reset/setting ulang menjadi Access Point:
- **Field Utama:** Nama/Lokasi Perangkat (mis. `AP Ruang Tamu`, `Router Lantai 2`), **SSID**, **Password**, toggle/label **Mode Access Point**, tipe keamanan (`WPA2`/`WPA3`/`Open`), dan catatan singkat.
- **Aksi Cepat:** Show/Hide password, Copy SSID/Password, dan **QR Code Wi-Fi** untuk scan langsung.
- **Privasi:** Tersimpan lokal di perangkat/browser; tidak ikut terkirim ke `Maganghub-logbook.txt`.

### 2.2 Logbook Harian & Push ke GitHub (`Maganghub-logbook.txt` + `.md`)
Mengikuti format baku logbook Maganghub:
```text
DD/MM/YY
Uraian Aktivitas
- Aktivitas 1
- Aktivitas 2

Pembelajaran yang Diperoleh
Paragraf pembelajaran yang diperoleh...

Kendala yang Dialami
Paragraf kendala yang dialami...
```
- **Autentikasi GitHub:** Menggunakan **GitHub Personal Access Token (PAT)** + konfigurasi `owner/repo` dan `branch`.
- **Append-Safe Sync:** Sebelum push, aplikasi membaca isi file `Maganghub-logbook.txt` yang sudah ada di GitHub, lalu **menambahkan entri baru** tanpa menghapus catatan tanggal sebelumnya.
- **Dukungan Markdown (`.md`):** Opsional ikut membuat/memperbarui `Maganghub-logbook.md` agar lebih rapi saat dibaca langsung di GitHub.
- **Preview & Copy:** Pengguna bisa meninjau hasil format `.txt` dan `.md` sebelum menekan **Push ke GitHub**.

### 2.3 Project & Capaian
- Mencatat nama project, klien/site, status (`Direncanakan`, `Berjalan`, `Selesai`, `Ditunda`), tanggal mulai & selesai.
- **Bagaimana Project Berjalan:** Ringkasan & kronologi pengerjaan + kendala/solusi.
- **Apa yang Saya Tuntaskan:** Checklist deliverable yang diselesaikan.
- **Kirim ke Logbook Harian:** Tombol cepat untuk menyalin ringkasan progres/capaian project menjadi draf entri Logbook Harian.

### 2.4 Riwayat Perawatan (Maintenance Logbook)
- Mencatat perawatan (`Preventive`, `Corrective`, `Incident`, `Upgrade`), relasi ke Wi-Fi/AP atau Project terkait, temuan awal, tindakan yang dilakukan, komponen diganti, hasil, dan jadwal berikutnya.
- Dapat diubah menjadi entri Logbook Harian untuk di-push ke GitHub.

---

## 3. Arsitektur & Penyimpanan

- **Arsitektur:** MVVM (`Views` ↔ `LogbookViewModel` ↔ `LogbookRepository` ↔ `LocalStore` / `SecretStore` / `GithubApiService`).
- **Penyimpanan Lokal:** File JSON (`local_storage_io.dart`) di Android/iOS/Desktop dan `window.localStorage` (`local_storage_web.dart`) di Web.
- **Penyimpanan Token PAT:** `flutter_secure_storage` (Keystore/Keychain/WebCrypto).
