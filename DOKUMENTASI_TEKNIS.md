# Dokumentasi Teknis LinuxLab

> Dokumen ini menjelaskan struktur kode, alasan di balik keputusan arsitektur, dan aliran data dari browser sampai ke container terminal. Pembaca yang dituju adalah pengembang yang akan merawat atau mengembangkan LinuxLab.

## Daftar Isi

1. [Keputusan arsitektur](#1-keputusan-arsitektur)
2. [Peta kode backend](#2-peta-kode-backend)
3. [Service layer](#3-service-layer)
4. [Peta kode frontend](#4-peta-kode-frontend)
5. [Terminal dan gateway WebSocket](#5-terminal-dan-gateway-websocket)
6. [Alur penilaian dari ujung ke ujung](#6-alur-penilaian-dari-ujung-ke-ujung)
7. [Model dan database](#7-model-dan-database)
8. [Keamanan dan isolasi](#8-keamanan-dan-isolasi)
9. [Glosarium](#9-glosarium)

## 1. Keputusan arsitektur

### Inertia.js, bukan API terpisah

Frontend dan backend berada dalam satu repositori. Controller Laravel mengirim data sebagai props ke halaman Vue melalui Inertia. Dengan cara ini:

- route tidak perlu ditulis dua kali di Laravel dan Vue Router;
- autentikasi memakai sesi Laravel, bukan token JWT yang harus disimpan dan disegarkan;
- data tidak perlu melewati lapisan transformer API untuk setiap halaman.

Pemisahan API tetap mungkin dilakukan nanti, tetapi untuk versi ini Inertia mengurangi kode yang harus dirawat.

### Service layer, bukan logika di controller

Controller menangani permintaan HTTP, validasi input, dan pemanggilan service. Aturan bisnis disimpan di `app/Services/` agar dapat diuji tanpa browser dan dipakai ulang oleh controller lain.

- `TerminalService` mengurus container.
- `ValidationService` menilai latihan.
- `ProgressService` menghitung progres.
- `BadgeService` mengevaluasi lencana.
- `CertificateService` menerbitkan dan memverifikasi sertifikat.

### Gateway Node.js terpisah

PHP-FPM memproses satu permintaan lalu selesai. Terminal membutuhkan stream dua arah yang tetap terbuka selama sesi. Karena itu, `bin/terminal-gateway.mjs` berjalan sebagai proses Node.js terpisah di port 3001 dan menjadi jembatan antara WebSocket browser dan proses shell di container.

Gateway tidak membuat container dan tidak menyentuh Docker daemon secara langsung untuk pembuatan sesi. Tugasnya memverifikasi token, membuka `docker exec`, meneruskan data, dan menutup proses saat koneksi berakhir.

### Penilaian berbasis kondisi sistem

Latihan tidak dinilai dari riwayat perintah. Membuat file bisa dilakukan dengan `touch`, `echo`, redirection, atau editor teks. Memeriksa `.bash_history` akan menyalahkan murid yang memakai cara lain. `ValidationService` memeriksa kondisi akhir di container: keberadaan file, isi file, izin akses, dan keluaran perintah pemeriksa.

## 2. Peta kode backend

```text
app/
├── Console/Commands/
│   └── CleanExpiredTerminalSessions.php   # Perintah terminal:clean-expired
├── Http/
│   ├── Controllers/
│   │   ├── Admin/
│   │   │   ├── AdminDashboardController.php
│   │   │   ├── AdminModuleController.php
│   │   │   ├── AdminLessonController.php
│   │   │   ├── AdminExerciseController.php
│   │   │   ├── AdminHintController.php
│   │   │   ├── AdminBadgeController.php
│   │   │   ├── AdminForumController.php
│   │   │   └── AdminUserController.php
│   │   ├── Auth/                          # Login, registrasi, reset kata sandi, verifikasi email
│   │   ├── AchievementController.php
│   │   ├── CertificateController.php
│   │   ├── DashboardController.php
│   │   ├── ExerciseController.php
│   │   ├── ForumController.php
│   │   ├── LeaderboardController.php
│   │   ├── LessonController.php
│   │   ├── ModuleController.php
│   │   ├── ProfileController.php
│   │   ├── ProgressController.php
│   │   └── TerminalSessionController.php
│   └── Middleware/
│       ├── EnsureUserIsAdmin.php          # Menolak pengguna non-admin dari route /admin
│       └── HandleInertiaRequests.php      # Membagikan auth.user dan flash message ke Vue
├── Models/                                # 15 model Eloquent
└── Services/                              # 5 service
```

## 3. Service layer

### TerminalService

Method utama:

- `createSession(User $user, ?int $exerciseId = null)`
  - Membuka transaksi database dan mengunci baris pengguna dengan `lockForUpdate()` agar dua permintaan bersamaan tidak membuat dua sesi.
  - Menjalankan `cleanExpiredSessions()` lebih dulu agar kuota akurat.
  - Menolak pembuatan sesi baru jika jumlah sesi aktif mencapai `terminal.max_sessions`.
  - Menjalankan container baru sebelum menghapus sesi lama, sehingga kegagalan Docker tidak menghilangkan pekerjaan di sesi lama.
  - Membuat baris `terminal_sessions` dengan `ws_token` acak 64 karakter dan `expires_at` sesuai TTL.
- `destroySession(TerminalSession $session, string $status = 'terminated')`
  - Menjalankan `docker rm -f`, mengisi `ended_at`, dan menghapus `ws_token`.
- `executeCommand(TerminalSession $session, string $command)`
  - Menjalankan `docker exec -u student -w /home/student <container> bash -c <command>`.
  - Mengembalikan `exit_code`, `output`, dan `error`.
- `cleanExpiredSessions()`
  - Mencari sesi aktif dengan `expires_at <= now()` lalu menghancurkannya.

Opsi isolasi container yang dipakai saat `docker run`:

```text
--cpus 0.5
-m 256m
--pids-limit 64
--network none
--cap-drop ALL
--security-opt no-new-privileges:true
--user student
-w /home/student
```

Nilai CPU, memori, jumlah proses, TTL, dan kuota sesi dibaca dari `config/terminal.php` dan dapat diubah lewat `.env`.

### ValidationService

Method `validate(User $user, Exercise $exercise, ?TerminalSession $session, int $unlockedHintsCount)` menjalankan alur berikut:

1. Jika tidak ada sesi aktif, sistem mencatat `exercise_attempts` dengan nilai 0 dan pesan agar murid memulai sesi. Hasil dikembalikan dengan `success = false`.
2. Jika sesi bukan milik pengguna, sistem melempar `AuthorizationException`.
3. Daftar pemeriksaan dibaca dari `exercise.validation_config['checks']`.
4. Setiap check dijalankan di container lewat `TerminalService`.
5. Jawaban benar jika semua check lulus. Skor penuh diberikan saat benar. Jika `validation_config` memuat `"partial": true`, skor dihitung dari jumlah check yang lulus. Di luar itu, skor 0.
6. Jika `hint_penalty` diatur dan jawaban benar, skor dikurangi sebesar jumlah hint yang dibuka dikali nilai penalti, minimal 0.
7. Umpan balik berisi ringkasan setiap check dalam bahasa Indonesia.
8. Hasil disimpan ke `exercise_attempts`, lalu `ProgressService`, `BadgeService`, dan `CertificateService` dipanggil.

Jenis check yang didukung:

| Tipe | Parameter | Pemeriksaan |
|---|---|---|
| `file_exists` | `path` | `test -f` pada berkas |
| `directory_exists` | `path` | `test -d` pada direktori |
| `file_contains` | `path`, `text` | Berkas ada dan `grep -F -q` menemukan teks |
| `file_permission` | `path`, `mode` | `stat -c "%a"` sama dengan mode yang diminta |
| `command_output_contains` | `command`, `text` | Keluaran perintah memuat teks |
| `command_output_equals` | `command`, `text` | Keluaran perintah sama persis setelah `trim()` |

Nilai `validation_type` (`system_state`, `output`, `combined`) menjelaskan sifat latihan untuk pengelolaan di panel admin. Pemeriksaan yang dieksekusi tetap ditentukan oleh isi `validation_config`.

### ProgressService

- `updateProgressForExercise(User $user, Exercise $exercise)` memperbarui progres pelajaran lalu modul.
- `updateLessonProgress()` menandai pelajaran `completed` jika jumlah latihan berbeda yang pernah dijawab benar minimal sama dengan jumlah latihan pada pelajaran tersebut. Jika belum, statusnya `in_progress`.
- `updateModuleProgress()` menghitung persentase dari jumlah pelajaran `completed` dibagi jumlah pelajaran di modul, lalu membulatkan hasilnya. Status modul menjadi `completed` saat persentase mencapai 100.

### BadgeService

`evaluateBadges(User $user)` mengambil lencana yang belum dimiliki pengguna, memeriksa kriteria, dan memberikan lencana yang lolos. `awardBadge()` memakai `firstOrCreate` pada pasangan `user_id` dan `badge_id`, sehingga satu lencana tidak diberikan dua kali.

Kriteria yang didukung:

- `first_exercise`: pengguna pernah menjawab benar satu latihan.
- `lesson_completed`: satu pelajaran tertentu selesai.
- `module_completed`: satu modul tertentu mencapai 100 persen.
- `exercises_count`: jumlah latihan berbeda yang dijawab benar mencapai nilai tertentu.
- `first_question`: pengguna pernah membuat pertanyaan forum.
- `best_answer`: jawaban pengguna ditandai sebagai jawaban terbaik sejumlah nilai tertentu.

### CertificateService

- `isEligible()` hanya mengembalikan benar untuk pengguna dengan role `user` yang telah menyelesaikan seluruh modul dengan `is_published = true`.
- `issueCertificateIfEligible()` menerbitkan sertifikat satu kali. Jika sudah ada, sertifikat lama dikembalikan.
- `generateUniqueCertificateCode()` menghasilkan kode `LLAB-<tahun>-<6 karakter acak>` dan mengulang bila kode sudah dipakai.
- `generatePdf()` merender template `resources/views/certificates/pdf.blade.php` dengan dompdf.

## 4. Peta kode frontend

```text
resources/js/
├── app.ts                       # Inisialisasi Inertia, Vue, dan tema
├── types/                       # Tipe data bersama
├── Layouts/
│   ├── PublicLayout.vue
│   ├── UserLayout.vue
│   ├── AuthenticatedLayout.vue
│   ├── AdminLayout.vue
│   ├── AuthLayout.vue
│   └── GuestLayout.vue
├── Components/
│   ├── Terminal.vue
│   ├── ProgressBar.vue
│   ├── BadgeCard.vue
│   ├── BadgeIcon.vue
│   ├── ModuleIcon.vue
│   ├── EmptyState.vue
│   ├── AppButton.vue
│   ├── AppCard.vue
│   ├── AppConfirmDialog.vue
│   ├── AppPagination.vue
│   ├── FormInput.vue
│   ├── ThemeToggle.vue
│   ├── Breadcrumbs.vue
│   └── Modal.vue
└── Pages/
    ├── Welcome.vue
    ├── Dashboard.vue
    ├── Modules/
    ├── Lessons/
    ├── Progress/
    ├── Achievements/
    ├── Leaderboard/
    ├── Certificates/
    ├── Forum/
    ├── Profile/
    ├── Auth/
    ├── Admin/
    └── Error.vue
```

Warna didefinisikan sebagai token di `resources/css/app.css` untuk mode terang dan gelap. `ThemeToggle.vue` menambahkan kelas `dark` pada `<html>` dan menyimpan pilihan di `localStorage`. Bila belum ada pilihan, tema mengikuti `prefers-color-scheme`. Komponen memakai token yang sama, sehingga tidak ada warna yang ditulis ulang per halaman.

## 5. Terminal dan gateway WebSocket

### Komponen `Terminal.vue`

1. Membuat instance xterm.js dengan tema gelap, font monospace, dan ukuran font 12 px pada layar sempit atau 14 px pada layar lebar.
2. Memuat `FitAddon` agar jumlah baris dan kolom mengikuti ukuran wadah.
3. Mengirim setiap input keyboard lewat `terminal.onData()` ke WebSocket.
4. Menulis setiap pesan dari WebSocket ke layar dengan `terminal.write()`.
5. Memakai `ResizeObserver`. Saat ukuran berubah, komponen mengirim JSON `{ "type": "resize", "cols": ..., "rows": ... }`.

Alamat WebSocket ditentukan dari lokasi halaman:

- Pada HTTPS, browser memakai `wss://<origin>/ws/terminal?token=...` dan reverse proxy meneruskan ke gateway.
- Pada pengembangan dengan port, browser memakai `ws://<host>:<wsPort>/ws/terminal?token=...`.

### Gateway `bin/terminal-gateway.mjs`

1. Membaca port dari `TERMINAL_WS_PORT` (default 3001) dan alamat backend dari `APP_INTERNAL_URL` atau `APP_URL`.
2. Menyediakan `GET /health` untuk pemeriksaan proses.
3. Menerima upgrade WebSocket hanya pada path `/ws/terminal`.
4. Mengirim token ke `GET /internal/terminal/verify`. Jika `TERMINAL_GATEWAY_SECRET` diisi, gateway menambahkan header `X-Gateway-Secret`.
5. Membatasi tiga koneksi aktif per token.
6. Memvalidasi nama container dengan pola `^[a-zA-Z0-9][a-zA-Z0-9_.-]+$` sebelum dipakai.
7. Menjalankan PTY di Linux dengan `script -qec "docker exec -it -e TERM=xterm-256color <container> /bin/bash" /dev/null`.
8. Meneruskan sinyal resize ke container dengan `stty cols <n> rows <n>`.
9. Memeriksa ulang token setiap 60 detik. Jika sesi dicabut, koneksi ditutup.
10. Menutup proses shell saat koneksi WebSocket berakhir.
11. Tidak mencetak token ke log. Log hanya memuat ID pengguna dan ID container.

Menutup koneksi WebSocket hanya menghentikan proses shell. Container tetap ada sampai murid mengakhiri sesi lewat `DELETE /terminal/sessions/{session}` atau sampai pembersih TTL menghapusnya.

Endpoint verifikasi di `TerminalSessionController::verifyInternal()` hanya menerima `127.0.0.1` atau `::1` dan membandingkan secret dengan `hash_equals()`.

## 6. Alur penilaian dari ujung ke ujung

```mermaid
sequenceDiagram
    autonumber
    actor Murid
    participant Vue as Practice.vue
    participant Ctrl as ExerciseController
    participant Val as ValidationService
    participant Term as TerminalService
    participant Docker as Container Docker
    participant DB as MySQL
    participant Prog as ProgressService
    participant Badge as BadgeService
    participant Cert as CertificateService

    Murid->>Vue: Klik Periksa Jawaban
    Vue->>Ctrl: POST /exercises/{id}/check
    Ctrl->>Ctrl: Pastikan modul dipublikasikan
    Ctrl->>DB: Ambil sesi aktif dan jumlah hint
    Ctrl->>Val: validate(user, exercise, session, hintCount)
    Val->>DB: Baca validation_config
    loop Setiap check
        Val->>Term: executeCommand(session, perintah)
        Term->>Docker: docker exec -u student ... bash -c ...
        Docker-->>Term: exit_code, stdout, stderr
        Term-->>Val: Hasil pemeriksaan
    end
    Val->>Val: Hitung skor dan susun umpan balik
    Val->>DB: INSERT exercise_attempts
    Val->>Prog: updateProgressForExercise()
    Prog->>DB: Perbarui lesson_progress dan module_progress
    Val->>Badge: evaluateBadges()
    Badge->>DB: INSERT user_badges bila kriteria terpenuhi
    Val->>Cert: issueCertificateIfEligible()
    Cert->>DB: INSERT certificates bila semua modul selesai
    Val-->>Ctrl: Hasil penilaian
    Ctrl-->>Vue: Respons JSON
    Vue-->>Murid: Tampilkan umpan balik, lencana baru, dan status sertifikat
```

Catatan penting: `ValidationService` memanggil ketiga service setelah setiap percobaan, termasuk saat jawaban salah. Progres hanya berubah menjadi selesai ketika seluruh latihan yang diwajibkan sudah pernah dijawab benar. Lencana dan sertifikat juga baru memenuhi syarat setelah kondisi datanya terpenuhi.

## 7. Model dan database

Ada 15 tabel domain. Tabel `cache` dan `jobs` berasal dari kerangka Laravel dan tidak termasuk hitungan domain.

```mermaid
erDiagram
    users ||--o{ terminal_sessions : memiliki
    users ||--o{ exercise_attempts : melakukan
    users ||--o{ lesson_progress : mencatat
    users ||--o{ module_progress : mencatat
    users ||--o{ user_badges : mengoleksi
    users ||--o{ questions : menulis
    users ||--o{ answers : menjawab
    users ||--o{ answer_votes : memberi_vote
    users ||--o| certificates : menerima

    modules ||--o{ lessons : berisi
    modules ||--o{ module_progress : diagregasi

    lessons ||--o{ exercises : memiliki
    lessons ||--o{ questions : terikat
    lessons ||--o{ lesson_progress : dilacak

    exercises ||--o{ hints : menyediakan
    exercises ||--o{ exercise_attempts : dinilai

    questions ||--o{ answers : memiliki
    answers ||--o{ answer_votes : divote
    badges ||--o{ user_badges : diberikan
```

Aturan integritas:

- Menghapus modul ikut menghapus pelajaran, latihan, hint, dan pertanyaan forum di bawahnya melalui `cascadeOnDelete`.
- `questions.user_id` dan `answers.user_id` memakai `nullOnDelete`, sehingga tulisan forum tetap ada ketika akun pengguna dihapus. Upvote pada `answer_votes.user_id` ikut terhapus.
- `answer_votes` memiliki unique `(answer_id, user_id)`, sehingga satu pengguna hanya bisa memberi satu vote per jawaban.
- `certificates.user_id` unik. Satu pengguna hanya punya satu sertifikat.

## 8. Keamanan dan isolasi

| Risiko | Penanganan | Lokasi |
|---|---|---|
| Akses langsung ke Docker | Container hanya dibuat dan dihapus oleh backend. Gateway tidak memiliki jalur pembuatan container. | `app/Services/TerminalService.php`, `bin/terminal-gateway.mjs` |
| Akses sesi pengguna lain | Setiap endpoint sesi dan penilaian memeriksa `user_id` sesi terhadap pengguna yang login. | `TerminalSessionController`, `ValidationService` |
| Kehabisan CPU, RAM, atau proses | Container dibatasi `0.5` CPU, `256m` memori, dan `64` proses. | `config/terminal.php`, `TerminalService::createSession()` |
| Kontainer dipakai menyerang jaringan | Container berjalan dengan `--network none`. | `TerminalService::createSession()` |
| Eskalasi hak akses | Container berjalan sebagai user `student`, dengan `--cap-drop ALL` dan `no-new-privileges`. | `TerminalService::createSession()` |
| Container menumpuk | Sesi kedaluwarsa setelah 30 menit, dihapus oleh `destroySession()`, dan dibersihkan terjadwal setiap menit. | `TerminalService`, `routes/console.php` |
| Command injection di host | Perintah murid hanya dijalankan di dalam container. Backend tidak membangun perintah shell host dari input pengguna. Path pada check dibungkus `escapeshellarg()`. | `TerminalService::executeCommand()`, `ValidationService` |
| Penyalahgunaan token gateway | Verifikasi dibatasi ke loopback, memakai secret bersama, memeriksa ulang token setiap 60 detik, dan membatasi tiga koneksi per token. | `TerminalSessionController::verifyInternal()`, `bin/terminal-gateway.mjs` |
| XSS, CSRF, dan SQL injection | CSRF bawaan Laravel, query melalui Eloquent, dan escaping output oleh Vue. | Middleware Laravel, model Eloquent, template Vue |

Dokumen ini mencatat pengamanan yang ada di kode, bukan hasil audit keamanan menyeluruh. Setiap perubahan pada terminal, gateway, atau aturan akses perlu diuji ulang.

## 9. Glosarium

- **Container**: proses terisolasi yang berjalan di atas kernel Linux dan memiliki filesystem sendiri.
- **Docker daemon**: layanan yang membuat dan menjalankan container. Akses ke layanan ini tidak dibuka ke browser.
- **PTY**: pseudo-terminal, pasangan perangkat virtual yang membuat shell berperilaku seperti terminal interaktif.
- **WebSocket**: koneksi dua arah yang tetap terbuka, dipakai untuk mengalirkan input dan output terminal.
- **Inertia props**: data yang dikirim controller Laravel ke komponen Vue.
- **Service layer**: kumpulan kelas yang menyimpan aturan bisnis agar controller tetap tipis.
- **Eloquent**: lapisan Laravel untuk membaca dan menulis database memakai objek PHP.
- **Migration**: berkas PHP yang mendefinisikan perubahan skema database.
- **Seeder**: berkas PHP yang mengisi data awal.
- **Middleware**: lapisan pemeriksaan yang dilewati permintaan sebelum mencapai controller.
- **Cascade delete**: aturan database yang menghapus baris anak ketika baris induk dihapus.
- **`nullOnDelete`**: aturan database yang mengosongkan foreign key ketika baris induk dihapus, sehingga baris anak tetap ada.
