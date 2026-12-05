# Rencana Kerja: Mode Gelap (pasca-v1)

- **Status:** pasca-v1, dikerjakan di branch `feat/dark-mode`.
- **Dasar:** `SPEC.md` v1.4. Mode gelap tercantum di Bagian 17 sebagai *out of scope* v1. **Jangan merge ke `main` sebelum pemilik proyek menaikkan cakupan SPEC.**
- **Aturan kerja:** baca `AGENTS.md` dan `SPEC.md` di root. Satu fase per sesi, langkah kecil, verifikasi tiap langkah.

## Tujuan

Pengguna bisa berganti tampilan terang/gelap. Pilihan tersimpan sehingga tetap sama setelah halaman dimuat ulang atau dibuka lagi. Seluruh halaman tampil benar di kedua tema.

## Keputusan yang sudah ditetapkan

1. **Preferensi tema disimpan di `localStorage`**, bukan database. Ini bukan data progres/latihan, jadi NFR-03 tidak dilanggar.
2. **Bawaan mengikuti sistem** (`prefers-color-scheme`) bila pengguna belum memilih.
3. **Terminal xterm tetap gelap** (sudah bertema gelap). Tidak perlu tema terminal terang.
4. **Sertifikat PDF tetap terang** (wajar untuk dicetak).
5. **Token warna adalah satu-satunya sumber warna.** Jangan menambah warna hardcode baru di komponen.

## Langkah implementasi

### 1. Aktifkan mode kelas di Tailwind

Di `tailwind.config.js`, tambahkan `darkMode: 'class'`.

### 2. Ubah token warna menjadi CSS variable

Saat ini warna di `tailwind.config.js` memakai nilai hex langsung. Ubah menjadi `var(--...)`, misalnya:

```js
surface: { card: 'var(--surface-card)' }
```

Lalu definisikan nilainya di `resources/css/app.css`:

- `:root { ... }` untuk tema terang (nilai sekarang).
- `.dark { ... }` untuk tema gelap.

Ikut ubah:

- `color-scheme` yang sekarang dikunci `light` (baris sekitar 7) agar mengikuti tema.
- Warna scrollbar yang masih hex (baris sekitar 24–34).

Hasilnya: komponen yang sudah memakai token (`bg-surface-card`, `text-text-primary`, `border-border`) otomatis ikut tema tanpa disentuh.

### 3. Bersihkan warna hardcode

Cari dulu dengan:

```bash
grep -rnE "#[0-9a-fA-F]{6}" resources/js --include=*.vue
grep -rnE "\b(bg|border)-white\b" resources/js --include=*.vue
```

File yang terdeteksi saat audit:

- `resources/js/Components/AppButton.vue`
- `resources/js/Components/ModuleIcon.vue`
- `resources/js/Components/Terminal.vue` — **biarkan**, terminal memang gelap
- `resources/js/Layouts/AuthLayout.vue`
- `resources/js/Pages/Achievements/Index.vue`
- `resources/js/Pages/DesignSystemTest.vue` — halaman uji, akan dihapus
- `resources/js/Pages/Leaderboard/Index.vue`
- `resources/js/Pages/Lessons/Practice.vue`
- `resources/js/Pages/Lessons/Show.vue`
- `resources/js/Pages/Welcome.vue`

Ganti `bg-white` pada kartu dan hex menjadi token. **Pertahankan `text-white` pada tombol berwarna** (memang putih di kedua tema).

### 4. Sakelar tema dan pencegah kedip

- Tambah satu tombol sakelar di `resources/js/Layouts/` (layout publik, pengguna, admin) yang menambah/menghapus kelas `dark` pada `<html>` dan menulis pilihan ke `localStorage`.
- Tambah skrip inline kecil di `resources/views/app.blade.php`, **sebelum** konten dirender, untuk membaca `localStorage` (fallback `prefers-color-scheme`) dan memasang `dark` sedini mungkin. Ini mencegah "kedip putih" saat memuat.

### 5. Bersihkan rute uji

Setelah selesai, hapus atau batasi rute publik `/design-system` (`routes/web.php`).

## Kriteria selesai (Definition of Done)

- [ ] Tema terang/gelap bisa diganti dari ketiga layout (publik, pengguna, admin).
- [ ] Pilihan tersimpan dan tetap sama setelah reload.
- [ ] Tanpa pilihan pengguna, tema mengikuti sistem.
- [ ] Tidak ada kedip putih saat memuat halaman.
- [ ] Sembilan halaman SPEC Bagian 10 tampil benar di kedua tema.
- [ ] Kontras teks memadai di tema gelap.
- [ ] Terminal praktik tetap berfungsi di kedua tema.
- [ ] `npm run build` bersih dan `php artisan test` lulus.
- [ ] Tidak ada warna hardcode baru di komponen.

## Halaman yang wajib dicek (SPEC Bagian 10)

1. Halaman Utama
2. Login & Registrasi
3. Dashboard Pengguna & Daftar Modul
4. Materi & Cheat Sheet
5. Praktik (Terminal)
6. Progres & Pencapaian
7. Forum Diskusi
8. Dashboard Administrator
9. Leaderboard & Verifikasi Sertifikat

## Verifikasi

```bash
npm run build
php artisan test
```

Cek manual di browser laptop: ganti tema, reload, buka tiap halaman di atas, buka terminal dan jalankan satu perintah, lalu cek kontras.

### Hasil verifikasi lokal

- Build frontend dan pemeriksaan TypeScript lulus. Rute `/design-system` mengembalikan HTTP 404.
- Uji browser Edge mencakup sembilan kelompok halaman pada lebar 1440 px di kedua tema. Sakelar dan persistensi terverifikasi di layout publik, autentikasi, pengguna, dan admin.
- Tanpa preferensi tersimpan, tema mengikuti pengaturan sistem. Tema yang dipilih sudah diterapkan pada frame pertama setelah navigasi atau pemuatan ulang. Sakelar juga terjangkau pada lebar 390 px di halaman publik, dashboard pengguna, dan dashboard admin.
- Pemeriksaan token teks utama terhadap permukaan tema gelap menghasilkan rasio kontras minimal 4,50:1 pada pasangan yang diuji.
- Terminal di halaman Praktik menjalankan `pwd` di kedua tema dan mengembalikan `/home/student`.
- Tes backend di Windows mencatat 94 lulus dan 6 gagal. Keenam kegagalan di `ExerciseTest` juga muncul pada pemeriksaan awal sebelum perubahan tema. Syarat seluruh tes lulus masih terbuka.

## Sebelum merge

Pemilik proyek harus memindahkan mode gelap dari daftar Bagian 17 ke cakupan SPEC (naikkan versi, catat di Bagian 18.3). Baru setelah itu PR `feat/dark-mode` boleh masuk `main`.

## Di luar cakupan

- Tema terminal terang.
- Tema gelap untuk PDF sertifikat.
- Sinkronisasi preferensi antar-perangkat.
- Penjadwalan tema otomatis (mis. malam hari).

## Risiko

- Jumlah warna hardcode (67 kemunculan hex di 10 file, ditambah `bg-white`) bisa lebih besar dari perkiraan. Audit dulu sebelum menjanjikan waktu selesai.
- Terminal punya tema sendiri di `resources/js/Components/Terminal.vue` dan tidak ikut Tailwind.
