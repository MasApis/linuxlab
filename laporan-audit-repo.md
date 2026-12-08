# Audit Repo — LinuxLab (branch `audit-repo`)

**Apa yang dikerjakan repo ini:** LinuxLab adalah aplikasi belajar Linux berbasis web. Laravel melayani halaman Inertia/Vue, menyimpan data di MySQL, dan menjadi satu-satunya pihak yang berbicara ke Docker untuk membuat container terminal per pengguna. Browser terhubung ke container lewat WebSocket gateway Node (`bin/terminal-gateway.mjs`) yang diproksi Nginx. Fitur: materi, latihan dengan penilaian otomatis, progres, lencana, leaderboard, sertifikat PDF, forum, dan panel admin.

**Beban yang diasumsikan:** satu server pengembangan untuk satu kelas pemula — puluhan akun (30–60), paling banyak `TERMINAL_MAX_SESSIONS` terminal berjalan bersamaan (bawaan 5). Halaman publik (beranda, leaderboard, verifikasi sertifikat) terbuka untuk siapa saja. Skala bukan ribuan pengguna; yang dinilai adalah ketahanan pada pemakaian kelas normal dan kesalahan yang mahal (kehilangan pekerjaan siswa, akses terminal orang lain).

---

## Must fix

1. **Batas percobaan login bisa dilewati dengan spasi** (`app/Http/Requests/Auth/LoginRequest.php:122` vs `:62`)
   - **Apa ini:** setelah 5 password salah, akun dikunci sementara berdasarkan kunci `login|ip`.
   - **Masalah:** saat login, teks yang diketik dipangkas (`trim`) sebelum dicocokkan ke akun, tetapi kunci pembatasnya memakai teks mentah. `"budi"`, `"budi "`, dan `"budi  "` adalah tiga kunci berbeda yang semuanya menembak akun `budi`. Jadi penyerang mendapat 5 percobaan baru hanya dengan menambah spasi. `POST /login` juga tidak punya `throttle` di route (`routes/auth.php:23`), jadi tidak ada batas lain.
   - **Perbaikan:** pangkas di `throttleKey()`: `Str::lower(trim($identifier))`. Satu baris. Tambahkan satu test yang mengirim `login` dengan spasi dan memastikan percobaan ke-6 tetap ditolak.
   - **Kalau dilewati:** password akun mana pun bisa ditebak tanpa batas.

2. **Token sesi terminal tertulis di access log Nginx** (`resources/js/Components/Terminal.vue:143`, `bin/deploy-vps.sh:307-315`, `PANDUAN_HOSTING.md:350-358`)
   - **Apa ini:** browser membuka `/ws/terminal?token=<64 karakter>`; token itu satu-satunya bukti pemilik sesi.
   - **Masalah:** format log bawaan Nginx mencatat seluruh baris permintaan, termasuk query string. Setiap token terminal masuk ke `/var/log/nginx/access.log` (juga riwayat browser). Siapa pun yang bisa membaca log itu — atau layanan pengirim log — dapat membuka shell di container pengguna dengan memutar ulang token sebelum sesi habis.
   - **Perbaikan:** tambahkan `access_log off;` di dalam `location /ws/terminal` pada kedua konfigurasi (dua tempat). Langkah berikutnya bila perlu: kirim token lewat header `Sec-WebSocket-Protocol` agar tidak pernah muncul di URL.
   - **Kalau dilewati:** pembaca log = akses terminal pengguna lain.

3. **Sesi baru menghancurkan sesi lama sebelum container baru siap** (`app/Services/TerminalService.php:49-94`)
   - **Apa ini:** menekan "Muat Ulang" atau memulai praktik lagi mengganti container pengguna.
   - **Masalah:** urutannya `destroySession($existingSession)` dulu, baru `docker run`. Kalau `docker run` gagal (daemon sibuk, image belum ada, disk penuh), pengguna sudah kehilangan container lamanya **dan** tidak mendapat yang baru; pekerjaan di dalam container hilang tanpa bisa dikembalikan.
   - **Perbaikan:** jalankan `docker run` lebih dulu; setelah berhasil, hancurkan sesi lama dan simpan baris baru. Pindahkan ±10 baris, tidak ada perubahan aturan.
   - **Kalau dilewati:** satu kegagalan Docker menghapus hasil kerja siswa di tengah latihan.

---

## Should fix

4. **Kegagalan menghapus container diabaikan** (`app/Services/TerminalService.php:116-133` dan `:187-194`)
   - **Apa ini:** akhir sesi menjalankan `docker rm -f`, lalu menandai sesi `terminated` di database.
   - **Masalah:** `destroyContainer()` mengembalikan `true/false`, tetapi hasilnya tidak pernah diperiksa. Kalau `docker rm` gagal (mis. daemon Docker sedang restart), baris sesi tetap ditutup, sehingga container tetap hidup tetapi tidak ada lagi yang bisa menemukannya: pembersih terjadwal hanya membaca tabel, dan `TERMINAL_MAX_SESSIONS` hanya menghitung baris. Beberapa kejadian seperti ini membuat RAM server habis oleh container tak terlihat, sementara aplikasi mengira masih ada kapasitas.
   - **Perbaikan:** catat `Log::warning` dan ulangi sekali saat `destroyContainer()` gagal. Penyelarasan murah saat start: `docker ps --filter name=linuxlab-session-` lalu hapus yang tidak punya sesi aktif.
   - **Kalau dilewati:** container yatim menumpuk sampai server kehabisan memori.

5. **Gateway tidak membatasi jumlah koneksi per token** (`bin/terminal-gateway.mjs:109-161`)
   - **Apa ini:** setiap koneksi WebSocket yang sah menjalankan proses host `script` + `docker exec` ke container pengguna.
   - **Masalah:** tidak ada hitungan koneksi. Satu siswa dapat membuka ratusan socket dengan tokennya sendiri (loop `new WebSocket(...)`), dan host menjalankan ratusan proses sekaligus. Token yang sama juga dipakai ulang, jadi tidak perlu menebak apa pun.
   - **Perbaikan:** simpan `Map<token, jumlah>`; tolak (`close 1008`) di atas ±3 koneksi per token. Sekitar 10 baris.
   - **Kalau dilewati:** satu pengguna bisa membuat server kehabisan proses/memori.

6. **Dua permintaan bersamaan bisa menghasilkan 500, bukan hasil normal** (`app/Services/ProgressService.php:61` dan `:118`, `app/Services/CertificateService.php:52-64`)
   - **Apa ini:** progres pelajaran/modul dan sertifikat dibuat dengan pola "cek dulu, lalu insert" (`firstOrNew()->save()`, `Certificate::create()`).
   - **Masalah:** kunci unik (`UNIQUE(user_id, lesson_id)`, `UNIQUE(user_id, module_id)`, `UNIQUE(user_id)` pada sertifikat) memang mencegah duplikat, tetapi pola ini tidak menangani pelanggarannya. Contoh nyata: pengguna membuka halaman praktik langsung lewat tautan (tanpa pernah membuka halaman materi, jadi baris progres belum ada), lalu menekan "Periksa Jawaban" di dua tab hampir bersamaan. Kedua permintaan insert; yang kedua kena pelanggaran kunci unik dan berakhir error 500 — bukan pesan yang bisa dipahami.
   - **Perbaikan:** `updateOrCreate()` untuk progres; untuk sertifikat, tangkap pelanggaran unik lalu baca ulang baris yang sudah ada. Tombol di UI hanya mencegah satu tab.
   - **Kalau dilewati:** sesekali muncul 500 saat siswa mengklik ganda.

---

## Nice to have

7. **Leaderboard dihitung dua kali di halaman leaderboard dan sekali di setiap dashboard** (`app/Http/Controllers/LeaderboardController.php:23,26`, `app/Http/Controllers/DashboardController.php:82`, `app/Services/CertificateService.php:181-240`)
   - `getUserRank()` memanggil `getLeaderboard()` lagi, padahal `LeaderboardController` baru saja membangun daftar yang sama. Query-nya memindai seluruh `exercise_attempts`, menggabungkan dua kali, dan menjalankan dua subquery per pengguna.
   - Perbaikan: beri `getUserRank(User $user, ?Collection $leaderboard = null)` dan kirim daftar yang sudah ada dari controller. Dashboard tetap satu kali hitung.
   - Pada puluhan pengguna ini belum terasa; jadi masalah saat jumlah percobaan bertambah.

8. **Empat dependensi tidak dipakai** (`package.json:17,27`, `composer.json:13`)
   - `concurrently` dan `@laravel/multiplex`: tidak dirujuk script atau kode mana pun (`npm run dev` hanya `vite`).
   - `xterm` ^5.3.0: kode mengimpor `@xterm/xterm`, bukan paket lama ini.
   - `laravel/sanctum`: autentikasi memakai sesi Laravel; tidak ada `routes/api.php`, tidak ada `HasApiTokens`, tidak ada migrasi `personal_access_tokens`.
   - Perbaikan: `npm remove concurrently @laravel/multiplex xterm` dan `composer remove laravel/sanctum`, lalu jalankan test dan build sekali.

9. **Kode mati kecil**
   - `app/Models/Answer.php:65` `isVotedBy()` tidak dipanggil di mana pun (controller memakai `has_voted` dari query).
   - `app/Models/Question.php:67` `bestAnswer()` tidak dipakai (`ForumController` mengurutkan lewat `orderByDesc('is_best_answer')`).
   - `tests/Pest.php` fungsi contoh `something()` tidak dipakai.
   - `AdminExerciseController::validateExercise(Request $request, ?Exercise $exercise = null)` — parameter `$exercise` tidak pernah dipakai.
   - `app/Services/.gitkeep` tidak perlu karena foldernya berisi file.
   - Perbaikan: hapus. Tidak mengubah perilaku.

*Tiga hal kecil lain tidak dimasukkan agar laporan tetap terbaca: 14 query `COUNT` terpisah di `AdminDashboardController`, `ProgressService::updateModuleProgress` yang memanggil `lessons()->pluck('id')` sampai tiga kali, dan jumlah hint yang hilang bila siswa berganti perangkat (disimpan di session, bukan tabel).*

---

**Verdict:** sehat untuk dipakai kelas, tetapi perbaiki nomor 1 dan 2 lebih dulu — keduanya membuka akses akun/terminal, bukan sekadar kenyamanan.

**Lean:** -±25 baris, -4 dependensi.

**Yang tidak diperiksa:** saya tidak menguji alur terminal sungguhan di browser (membuat container, mengetik perintah, koneksi WebSocket lewat Nginx HTTPS), tidak memeriksa tampilan visual di banyak ukuran layar, dan tidak membaca `PANDUAN_INSTALASI.md`, `DOKUMENTASI*.md`, serta seluruh komponen Vue satu per satu. `php artisan test` (106 test, 623 assertion) lulus dan `npm run build` (termasuk `vue-tsc`) bersih saat audit ini dijalankan.
