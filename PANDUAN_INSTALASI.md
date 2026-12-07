# Panduan Instalasi LinuxLab

Dokumen ini menjelaskan langkah-lengkap memasang dan menjalankan LinuxLab di mesin pengembangan (laptop/server lokal). Cocok untuk instalasi dari repositori Git **atau** dari berkas ZIP.

---

## 1. Prasyarat Sistem

Pastikan berikut sudah terpasang dan berjalan:

| Perangkat Lunak | Versi Minimum | Catatan |
|---|---|---|
| PHP | 8.3+ | Ekstensi: `pdo_mysql`, `mbstring`, `gd`, `curl` |
| Composer | 2.x | |
| Node.js | 20.19+ (atau 22.12+) | Termasuk `npm` |
| MySQL | 8.0+ | Server berjalan, bisa buat database |
| Docker | 24+ | Daemon aktif, user bisa `docker` tanpa `sudo` |

> **Docker tanpa sudo:** `sudo usermod -aG docker $USER` lalu logout/login.

---

## 2. Dapatkan Kode Sumber

### Opsi A: Git Clone (direkomendasikan)
```bash
git clone <url-repositori> linuxlab
cd linuxlab
```

### Opsi B: Ekstrak ZIP
```bash
unzip linuxlab.zip
cd linuxlab
```
> Bedanya: ZIP tidak punya riwayat Git. Perintah `git` tidak tersedia, tapi kode program sama.

---

## 3. Pasang Dependensi

```bash
composer install
npm install
```

---

## 4. Konfigurasi Lingkungan (`.env`)

```bash
cp .env.example .env
php artisan key:generate
```

Edit file `.env` dan **isi variabel wajib** berikut:

```ini
# Database (sesuaikan dengan server MySQL Anda)
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=linuxlab
DB_USERNAME=root
DB_PASSWORD=                # isi jika MySQL pakai password

# Secret gateway WebSocket terminal (WAJIB diisi, sama di frontend & gateway)
# Generate: openssl rand -hex 32
TERMINAL_GATEWAY_SECRET="isi-string-acak-panjang-di-sini"

# Akun administrator awal (WAJIB diisi sebelum migrate --seed)
ADMIN_EMAIL="admin@contoh.local"
ADMIN_PASSWORD="KataSandiAdminKuatAnda"
# ADMIN_USERNAME=admin
# ADMIN_NAME="Administrator LinuxLab"

# Opsional: penandatangan sertifikat
# CERTIFICATE_SIGNATORY_NAME="Nama Penandatangan"
# CERTIFICATE_SIGNATORY_TITLE="Jabatan"
```

> **Penting:** `TERMINAL_GATEWAY_SECRET` dan `ADMIN_PASSWORD` **tidak ada default**. Tanpa keduanya:
> - Terminal tidak bisa konek ke container (gateway tolak koneksi)
> - Akun admin **tidak dibuat** oleh seeder (hanya warning)

---

## 5. Siapkan Database & Docker Image

### Buat database kosong
```bash
mysql -u root -p -e "CREATE DATABASE linuxlab CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
```

### Bangun image container terminal
```bash
docker build -t linuxlab-terminal:latest docker/terminal/
```
> Image ini dipakai setiap sesi praktik terminal. Hanya dibangun sekali (kecuali Dockerfile berubah).

---

## 6. Migrasi, Seed, & Build Frontend

```bash
php artisan migrate --seed
npm run build
```

- `migrate --seed`: buat 15 tabel + akun admin (pakai `ADMIN_EMAIL`/`ADMIN_PASSWORD` dari `.env`) + konten awal (modul, pelajaran, latihan, lencana).
- `npm run build`: kompilasi TypeScript + bundling aset produksi (Vite).

---

## 7. Menjalankan Layanan (Development)

Butuh **3 terminal terpisah** (atau gunakan `screen`/`tmux`/`systemd` untuk produksi):

```bash
# Terminal 1: Server HTTP Laravel (port 8000)
php artisan serve

# Terminal 2: WebSocket Gateway Terminal (port 3001)
node bin/terminal-gateway.mjs
# atau: npm run terminal-gateway

# Terminal 3 (opsional, hanya saat koding): Vite hot-reload
npm run dev
```

> Gateway membaca `TERMINAL_GATEWAY_SECRET` dari `.env` otomatis (lewat `bin/load-dotenv-secret.mjs`). Pastikan secret di `.env` **sama persis** dengan yang dipakai frontend.

---

## 8. Verifikasi & Akses

Buka peramban: **`http://127.0.0.1:8000`**

- Halaman utama → **Masuk** → gunakan kredensial admin dari `.env`
- Masuk ke **Panel Admin** → kelola modul, pelajaran, latihan, lencana
- Buka **Materi** → pilih pelajaran → **Praktik** → terminal Linux nyata muncul

### Cek cepat gateway
```bash
curl http://127.0.0.1:3001/health
# {"status":"ok","service":"linuxlab-terminal-gateway"}
```

---

## 9. Troubleshooting Singkat

| Gejala | Penyebab Umum | Solusi |
|---|---|---|
| `docker: permission denied` | User tidak di grup `docker` | `sudo usermod -aG docker $USER` → logout/login |
| Gateway error "invalid secret" | `TERMINAL_GATEWAY_SECRET` kosong / beda | Isi di `.env`, restart gateway |
| Admin tidak bisa login | `ADMIN_PASSWORD` kosong saat `migrate --seed` | Isi `.env`, jalankan `php artisan db:seed --class=AdminUserSeeder` |
| Port 3001 sudah dipakai | Proses lain / gateway lama jalan | `lsof -ti:3001 \| xargs kill -9` lalu restart gateway |
| Terminal putus / "container not found" | Docker daemon berhenti / image belum dibangun | `docker build -t linuxlab-terminal:latest docker/terminal/` |
| `npm run build` error TypeScript | Kode frontend punya error tipe | Jalankan `npx vue-tsc --noEmit` untuk lihat detail |
| `php artisan migrate` error DB | DB belum ada / kredensial salah | Buat DB dulu, cek `DB_*` di `.env` |

---

## 10. Catatan Penting

- **Sesi terminal**: Setiap pengguna = 1 container Docker. Container dibatasi CPU 0.5, RAM 256 MB, 30 menit TTL, non-root, tanpa jaringan keluar. Container **dihancurkan otomatis** saat selesai/waktu habis.
- **Keamanan**: `TERMINAL_GATEWAY_SECRET` mirip API key internal. Jangan dibagikan, jangan di-commit. Di produksi, gunakan secret manager / env server.
- **Produksi**: Lihat `PANDUAN_HOSTING.md` untuk Nginx, SSL, PM2, systemd, dan hardening.
- **Spesifikasi fitur**: Lihat `SPEC.md` (sumber kebenaran tunggal).
- **Dokumentasi arsitektur**: Lihat `DOKUMENTASI_TEKNIS.md`.

---

## 11. Perintah Berguna

```bash
# Reset database bersih + seed ulang
php artisan migrate:fresh --seed

# Hanya seed admin (kalau lupa ADMIN_PASSWORD sebelumnya)
php artisan db:seed --class=AdminUserSeeder

# Jalankan test backend
php artisan test

# Cek TypeScript tanpa build
npx vue-tsc --noEmit

# Bersihkan cache Laravel
php artisan optimize:clear

# Lihat container terminal yang jalan
docker ps --filter "ancestor=linuxlab-terminal:latest"
```

---

**Selesai.** LinuxLab siap dipakai untuk belajar Linux interaktif dengan terminal nyata, auto-grading, lencana, sertifikat, dan forum.