# Panduan LinuxLab

> Dokumen ini menjelaskan LinuxLab untuk pembaca yang baru mengenal Linux dan pengembangan web: apa yang dilakukan aplikasi, bagaimana alur belajarnya, dan teknologi apa yang dipakai.

## Daftar Isi

1. [Apa itu LinuxLab?](#1-apa-itu-linuxlab)
2. [Alur belajar](#2-alur-belajar)
3. [Teknologi yang dipakai](#3-teknologi-yang-dipakai)
4. [Cara kerja terminal di browser](#4-cara-kerja-terminal-di-browser)
5. [Cara jawaban dinilai](#5-cara-jawaban-dinilai)
6. [Struktur folder](#6-struktur-folder)
7. [Database dan fungsinya](#7-database-dan-fungsinya)
8. [Bagaimana keamanan dirancang](#8-bagaimana-keamanan-dirancang)
9. [Menjalankan aplikasi dari nol](#9-menjalankan-aplikasi-dari-nol)
10. [Tanya jawab](#10-tanya-jawab)

## 1. Apa itu LinuxLab?

Linux adalah sistem operasi yang dipakai di banyak server, layanan internet, dan perangkat. Pemula sering tertahan sebelum bisa berlatih karena:

- takut salah mengetik perintah yang merusak komputer sendiri;
- memasang Linux di laptop butuh pembagian partisi atau mesin virtual yang berat;
- belajar dari buku dan video tidak memberi umpan balik atas perintah yang diketik.

LinuxLab menyediakan terminal Linux sungguhan di browser. Setiap latihan berjalan di container Docker terpisah yang dibuat hanya untuk satu pengguna. Perintah berbahaya hanya mengenai container itu, bukan komputer atau server tempat aplikasi berjalan. Setelah sesi selesai, container dihapus dan semua perubahan di dalamnya hilang.

LinuxLab juga memeriksa hasil latihan langsung di dalam container, mencatat progres, memberi lencana, menerbitkan sertifikat, dan menyediakan forum tanya jawab.

## 2. Alur belajar

```mermaid
flowchart TD
    A[Pengunjung membuka situs] --> B[Mendaftar dan masuk]
    B --> C[Membuka dashboard]
    C --> D[Memilih modul dan pelajaran]
    D --> E[Membaca materi dan cheat sheet]
    E --> F[Menekan Mulai Praktik]
    F --> G[Terminal Linux terbuka]
    G --> H[Mengetik perintah latihan]
    H --> I[Menekan Periksa Jawaban]
    I -->|Belum tepat| J[Melihat umpan balik dan membuka hint]
    J --> H
    I -->|Benar| K[Skor dan progres bertambah]
    K --> L[Evaluasi lencana]
    K --> M[Evaluasi syarat sertifikat]
    L --> N[Lencana tampil di halaman Pencapaian]
    M --> O[Sertifikat Penyelesaian diterbitkan]
    N --> P[Skor masuk papan peringkat]
```

Tahapan yang dialami murid:

1. Daftar dan masuk memakai sesi Laravel.
2. Dashboard menampilkan persentase belajar, peringkat, dan tombol untuk melanjutkan pelajaran terakhir.
3. Materi disusun bertingkat. Konten awal berisi tiga modul: Dasar File System, Izin dan Hak Akses File, serta Pemrosesan Teks dan Redirection.
4. Tombol Mulai Praktik membuat satu container Linux dan membuka terminal di samping materi.
5. Tombol Periksa Jawaban mengirim permintaan ke server. Server memeriksa kondisi container dan mengembalikan hasil tanpa memuat ulang halaman.
6. Forum menempel pada pelajaran. Penanya dapat menandai satu jawaban sebagai jawaban terbaik.
7. Lencana diberikan saat kriteria terpenuhi. Sertifikat Penyelesaian diterbitkan setelah seluruh modul yang dipublikasikan selesai.

## 3. Teknologi yang dipakai

| Bagian | Teknologi | Peran |
|---|---|---|
| Backend | PHP 8.3+ dan Laravel 13 | Mengatur autentikasi, validasi input, database, penilaian, progres, lencana, sertifikat, dan forum. |
| Frontend | Vue 3 dan TypeScript | Menyusun tampilan interaktif dengan tipe data yang diperiksa saat build. |
| Penghubung halaman | Inertia.js 2 | Mengirim data dari controller Laravel ke komponen Vue tanpa membuat API terpisah. |
| Tampilan terminal | xterm.js 6 dan addon fit | Menampilkan terminal di browser dan menyesuaikan ukuran baris serta kolom. |
| Wadah latihan | Docker | Menjalankan satu container Linux terisolasi untuk setiap sesi praktik. |
| Gateway terminal | Node.js dan pustaka `ws` | Menjembatani WebSocket browser dengan proses shell di dalam container. |
| Database | MySQL | Menyimpan akun, materi, progres, riwayat latihan, forum, dan sertifikat. |
| Pembuat PDF | dompdf | Mengubah template sertifikat HTML menjadi berkas PDF. |

### Mode terang dan gelap

Warna antarmuka memakai token tema di `resources/css/app.css`. Tombol `ThemeToggle.vue` menambahkan kelas `dark` pada elemen `<html>` dan menyimpan pilihan di `localStorage`. Jika pengguna belum memilih, aplikasi mengikuti `prefers-color-scheme` perangkat. Terminal praktik memakai tema gelap tetap agar warna teks perintah mudah dibaca.

## 4. Cara kerja terminal di browser

```text
[Browser: xterm.js]
        |
        | 1. Ketikan dikirim lewat WebSocket
        v
[Terminal Gateway Node.js, port 3001 saat pengembangan]
        |
        | 2. Gateway meminta verifikasi token ke Laravel
        v
[Laravel: GET /internal/terminal/verify]
        |
        | 3. Token valid, gateway menjalankan shell di container
        v
[Container Docker: /bin/bash sebagai user student]
        |
        | 4. Output dikirim balik ke browser
        v
[Browser: xterm.js menampilkan output]
```

Alurnya:

1. Halaman praktik meminta sesi baru lewat `POST /terminal/sessions`. Laravel membuat container dan mencatat `ws_token` acak 64 karakter.
2. Browser membuka WebSocket ke gateway. Saat pengembangan, alamatnya `ws://host:3001/ws/terminal?token=...`. Jika aplikasi diakses lewat HTTPS di balik reverse proxy, browser memakai jalur yang sama dengan origin, yaitu `/ws/terminal`.
3. Gateway mengirim token ke `GET /internal/terminal/verify`. Endpoint ini hanya menerima permintaan dari loopback dan memeriksa header `X-Gateway-Secret` bila `TERMINAL_GATEWAY_SECRET` diisi.
4. Setelah token valid, gateway menjalankan `docker exec` dengan pseudo-terminal. Setiap tombol yang ditekan dikirim mentah ke shell, dan output shell dikirim ke layar.
5. Gateway memeriksa ulang token setiap 60 detik. Jika sesi dicabut, koneksi ditutup.
6. Saat murid menekan tombol akhiri sesi, Laravel menghapus container. Container yang ditinggalkan juga dihapus saat masa berlaku sesi habis.

## 5. Cara jawaban dinilai

Tombol Periksa Jawaban tidak membaca riwayat perintah. Server memeriksa kondisi nyata di dalam container, sehingga beberapa cara berbeda untuk mencapai hasil yang sama tetap dinilai benar.

Setiap latihan punya `validation_type` dan `validation_config`. `validation_type` menjelaskan sifat latihan (`system_state`, `output`, atau `combined`). Pemeriksaan yang benar-benar dijalankan ada di `validation_config.checks`, berupa daftar objek JSON.

| Jenis check | Yang diperiksa |
|---|---|
| `file_exists` | Berkas reguler ada di path tertentu. |
| `directory_exists` | Direktori ada di path tertentu. |
| `file_contains` | Berkas memuat teks tertentu. |
| `file_permission` | Mode izin berkas atau direktori sama dengan nilai yang diminta. |
| `command_output_contains` | Keluaran perintah pemeriksa memuat teks tertentu. |
| `command_output_equals` | Keluaran perintah pemeriksa sama persis dengan teks yang diminta. |

Jawaban benar jika seluruh check lulus. Skor penuh diberikan saat semua check lulus dan `0` saat ada yang gagal. Skor sebagian hanya diberikan bila `validation_config` memuat `"partial": true`. Hint tidak mengurangi skor kecuali latihan mengatur `hint_penalty`.

## 6. Struktur folder

```text
linuxlab/
├── app/
│   ├── Http/
│   │   ├── Controllers/          # Penangan permintaan web per fitur
│   │   │   ├── Admin/            # Panel admin: modul, pelajaran, latihan, hint, lencana, forum, pengguna
│   │   │   ├── Auth/             # Login, registrasi, reset kata sandi, verifikasi email
│   │   │   └── ...               # Dashboard, modul, pelajaran, latihan, forum, progres, sertifikat, terminal
│   │   └── Middleware/           # Pemeriksaan admin dan data bersama Inertia
│   ├── Models/                   # 15 model Eloquent
│   └── Services/                 # Terminal, validasi, progres, lencana, sertifikat
├── bin/
│   ├── terminal-gateway.mjs      # Gateway WebSocket
│   └── deploy-vps.sh             # Skrip deployment
├── config/terminal.php           # Batas CPU, memori, proses, dan durasi sesi
├── database/
│   ├── migrations/               # Skema tabel
│   └── seeders/                  # Akun admin, materi, latihan, lencana
├── resources/
│   ├── css/app.css               # Token warna tema
│   ├── js/
│   │   ├── Components/           # Terminal, ProgressBar, BadgeCard, ThemeToggle, dan komponen bersama
│   │   ├── Layouts/              # PublicLayout, UserLayout, AdminLayout, AuthLayout, GuestLayout
│   │   └── Pages/                # Halaman Inertia
│   └── views/certificates/       # Template PDF sertifikat
├── routes/web.php                # Daftar route aplikasi
└── SPEC.md                       # Spesifikasi fitur dan aturan proyek
```

## 7. Database dan fungsinya

LinuxLab memakai 15 tabel domain:

| No | Tabel | Isi |
|:---:|---|---|
| 1 | `users` | Akun pengguna dan admin, termasuk kolom `role`. |
| 2 | `modules` | Tema besar pembelajaran. |
| 3 | `lessons` | Bab pelajaran di dalam modul. |
| 4 | `exercises` | Soal praktik dan aturan penilaiannya. |
| 5 | `hints` | Petunjuk bertahap untuk latihan. |
| 6 | `terminal_sessions` | Catatan container aktif, token, dan waktu kedaluwarsa. |
| 7 | `exercise_attempts` | Riwayat setiap penekanan Periksa Jawaban, skor, dan umpan balik. |
| 8 | `lesson_progress` | Status pelajaran: belum mulai, sedang berjalan, atau selesai. |
| 9 | `module_progress` | Persentase dan status penyelesaian modul. |
| 10 | `badges` | Daftar lencana dan kriterianya. |
| 11 | `user_badges` | Lencana yang sudah diperoleh pengguna. |
| 12 | `questions` | Pertanyaan forum pada suatu pelajaran. |
| 13 | `answers` | Jawaban pada pertanyaan forum. |
| 14 | `answer_votes` | Upvote jawaban, satu vote per pengguna per jawaban. |
| 15 | `certificates` | Sertifikat Penyelesaian, satu per pengguna. |

## 8. Bagaimana keamanan dirancang

Terminal Linux di browser berisiko jika tidak diisolasi. LinuxLab memakai beberapa lapis pembatas:

1. Docker daemon tidak diekspos ke browser atau jaringan publik. Pembuatan dan penghapusan container hanya dilakukan backend. Gateway hanya menjalankan `docker exec` setelah token diverifikasi.
2. Setiap pengguna mendapat satu container sendiri. Endpoint terminal dan penilaian memeriksa bahwa sesi itu milik pengguna yang sedang login.
3. Container berjalan dengan `--network none`, sehingga tidak punya akses internet.
4. Sumber daya dibatasi: CPU 0.5 core, RAM 256 MB, dan maksimal 64 proses. Batas ini mengurangi risiko fork bomb dan kehabisan memori.
5. Container berjalan sebagai user non-root bernama `student`.
6. Sesi berlaku 30 menit. Perintah terjadwal `terminal:clean-expired` berjalan setiap menit untuk menghapus container yang sudah kedaluwarsa.
7. Gateway hanya menerima koneksi dengan token valid. Verifikasi ke Laravel dibatasi ke loopback dan dilindungi `TERMINAL_GATEWAY_SECRET`.
8. Form web memakai proteksi CSRF bawaan Laravel, query database memakai binding Eloquent, dan output pengguna di-escape oleh Vue.

Pemeriksaan ini menutup jalur serangan yang umum, tetapi bukan jaminan bahwa sistem bebas dari semua celah. Pengujian keamanan tetap perlu dilakukan saat ada perubahan besar.

## 9. Menjalankan aplikasi dari nol

### Kebutuhan

- Linux, disarankan Ubuntu atau Debian.
- PHP 8.3 atau lebih baru dengan ekstensi `pdo_mysql`, `mbstring`, dan `gd`.
- Composer.
- Node.js 20.19+ atau 22.12+ dan npm.
- MySQL 8.0+ atau MariaDB.
- Docker yang aktif dan dapat dipanggil oleh pengguna yang menjalankan PHP.

### Langkah 1: Pasang dependensi

```bash
cd linuxlab
composer install
npm install
```

### Langkah 2: Siapkan `.env`

```bash
cp .env.example .env
php artisan key:generate
```

Sesuaikan bagian database dan terminal:

```ini
APP_NAME=LinuxLab
APP_URL=http://127.0.0.1:8000

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=linuxlab
DB_USERNAME=root
DB_PASSWORD=ganti_dengan_password_anda

TERMINAL_IMAGE=linuxlab-terminal:latest
TERMINAL_CPU_LIMIT=0.5
TERMINAL_MEMORY_LIMIT=256m
TERMINAL_SESSION_TTL=30
TERMINAL_MAX_SESSIONS=5
TERMINAL_WS_PORT=3001
TERMINAL_GATEWAY_SECRET=
```

Isi `TERMINAL_GATEWAY_SECRET` dengan nilai acak, misalnya hasil `openssl rand -hex 32`. Nilai yang sama dipakai Laravel dan gateway.

### Langkah 3: Bangun image terminal

```bash
docker build -t linuxlab-terminal:latest docker/terminal/
```

### Langkah 4: Buat tabel dan isi data awal

```bash
php artisan migrate --seed
```

Seeder membuat akun admin awal, 3 modul, 9 pelajaran, 18 latihan, dan 7 lencana.

### Langkah 5: Bangun frontend

```bash
npm run build
```

### Langkah 6: Jalankan layanan

Buka tiga terminal:

```bash
# Terminal 1: server web
php artisan serve

# Terminal 2: gateway WebSocket
node bin/terminal-gateway.mjs

# Terminal 3: penjadwal pembersih sesi
php artisan schedule:work
```

Buka `http://127.0.0.1:8000` di browser.

### Menjalankan test

```bash
php artisan test
npm run build
```

`php artisan test` menjalankan test backend. `npm run build` menjalankan pemeriksaan TypeScript sekaligus membangun aset frontend. Keduanya harus selesai tanpa error.

## 10. Tanya jawab

**Jika saya mengetik `rm -rf /*`, apakah komputer saya rusak?**

Tidak. Perintah itu berjalan di dalam container latihan. Yang terhapus hanya berkas di container tersebut, bukan komputer atau server LinuxLab. Container akan dihapus setelah sesi berakhir.

**Mengapa file latihan saya hilang saat login lagi?**

Karena setiap sesi praktik memakai container baru yang bersih. Ini disengaja agar latihan dimulai dari keadaan yang sama, dan agar container lama bisa dibuang untuk menghemat sumber daya.

**Apakah orang lain bisa memakai sertifikat saya?**

Sertifikat punya kode acak dan disimpan di database. Halaman verifikasi mencocokkan kode itu dengan data penerbitan. Kode yang tidak terdaftar akan ditolak.

**Apakah LinuxLab berbayar?**

Versi 1 dirancang sebagai platform belajar mandiri tanpa langganan.
