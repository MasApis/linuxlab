# Langkah Kerja: Mode Gelap

Panduan urut untuk mengerjakan mode gelap di branch `feat/dark-mode`. Kerjakan langkah demi langkah, jangan lompat. Baca `PLAN.md` di folder ini untuk alasan dan keputusan di balik tiap langkah.

- **Dasar:** `SPEC.md` v1.4. Mode gelap pasca-v1 (Bagian 17).
- **Jangan merge ke `main`** sampai pemilik proyek menaikkan cakupan SPEC.

---

## 0. Ambil branch dan pahami aturan

```bash
git fetch origin
git switch feat/dark-mode
git pull
```

Baca berurutan:

1. `AGENTS.md` — aturan kerja proyek.
2. `SPEC.md` — terutama Bagian 10 (halaman wajib) dan Bagian 17.
3. `docs/dark-mode/PLAN.md` — rencana dan keputusan.

Aturan yang tidak boleh dilanggar: jangan ganti stack, jangan ubah skema database, jangan pasang dependensi baru tanpa izin, teks antarmuka Bahasa Indonesia, dan jangan merge sebelum SPEC dinaikkan.

## 1. Cek kondisi awal

```bash
npm install
npm run build
php artisan test
```

- **Selesai bila:** `npm run build` bersih. Kalau `php artisan test` gagal karena `Class "DOMDocument" not found`, pasang ekstensi PHP-nya (`php-xml`); kalau tidak bisa, catat dan lanjut.

## 2. Aktifkan mode kelas di Tailwind

Berkas: `tailwind.config.js`

- Tambahkan `darkMode: 'class',` (sejajar dengan `content`).
- **Selesai bila:** build masih bersih.

## 3. Ubah token warna menjadi CSS variable

**3a. `tailwind.config.js`** — ganti nilai hex pada `theme.extend.colors` menjadi `var(--...)`. Contoh:

```js
surface: { card: 'var(--surface-card)' }
```

Lakukan untuk kelompok: `surface`, `border`, `text`, `ink`. Untuk `brand` boleh tetap hex karena warnanya dipakai di kedua tema.

**3b. `resources/css/app.css`** — definisikan nilainya:

```css
:root { --surface-card: #ffffff; /* nilai terang sekarang */ }
.dark  { --surface-card: #1f2937; /* nilai gelap */ }
```

- Ubah `color-scheme` yang sekarang dikunci `light` menjadi mengikuti tema: `:root { color-scheme: light }` dan `.dark { color-scheme: dark }`.
- Ganti warna scrollbar yang masih hex (sekitar baris 24–34) menjadi variable.

- **Selesai bila:** tema terang tampil sama seperti sebelumnya dan `npm run build` bersih.

## 4. Bersihkan warna hardcode

Cari sisa warna:

```bash
grep -rnE "#[0-9a-fA-F]{6}" resources/js --include=*.vue
grep -rnE "\b(bg|border)-white\b" resources/js --include=*.vue
```

Berkas yang perlu dirapikan:

- `resources/js/Components/AppButton.vue`
- `resources/js/Components/ModuleIcon.vue`
- `resources/js/Layouts/AuthLayout.vue`
- `resources/js/Pages/Achievements/Index.vue`
- `resources/js/Pages/Leaderboard/Index.vue`
- `resources/js/Pages/Lessons/Practice.vue`
- `resources/js/Pages/Lessons/Show.vue`
- `resources/js/Pages/Welcome.vue`

Aturan penggantian:

- `bg-white` pada kartu/panel → token seperti `bg-surface-card`.
- Hex warna permukaan/teks → token yang sesuai.
- **Biarkan `text-white` pada tombol berwarna** (memang putih di kedua tema).
- **Jangan sentuh `resources/js/Components/Terminal.vue`** — terminal tetap gelap.

- **Selesai bila:** hasil `grep` di atas hanya menyisakan `Terminal.vue` dan `DesignSystemTest.vue`.

## 5. Buat sakelar tema

**5a.** Buat komponen baru, mis. `resources/js/Components/ThemeToggle.vue`:

- Menambah/menghapus kelas `dark` pada `document.documentElement`.
- Menyimpan pilihan ke `localStorage` dengan kunci tetap, mis. `theme` = `light` atau `dark`.
- Menampilkan tombol dengan teks Bahasa Indonesia dan `aria-label`.

**5b.** Pasang komponen itu di bagian header/navigasi **keempat layout** yang dipakai halaman:

- `resources/js/Layouts/PublicLayout.vue`
- `resources/js/Layouts/UserLayout.vue`
- `resources/js/Layouts/AdminLayout.vue`
- `resources/js/Layouts/AuthLayout.vue`

**5c.** Cegah kedip putih. Di `resources/views/app.blade.php`, tambahkan skrip inline kecil di dalam `<head>` (sebelum konten) yang membaca `localStorage`; kalau kosong, pakai `window.matchMedia('(prefers-color-scheme: dark)')`. Skrip menambahkan kelas `dark` ke `<html>` sebelum halaman tampil.

- **Selesai bila:** tema bisa diganti dari tiap layout, pilihan tetap setelah reload, dan tidak ada kedip putih.

## 6. Pastikan terminal tetap berfungsi

Terminal (`resources/js/Components/Terminal.vue`) sudah bertema gelap dan tidak ikut Tailwind. Tidak perlu diubah. Cukup pastikan setelah tema diganti, terminal masih tersambung dan perintah masih bisa dijalankan.

- **Selesai bila:** buka halaman praktik di kedua tema, jalankan `pwd` atau `ls`, ada keluaran.

## 7. Bersihkan halaman uji

- Hapus rute `/design-system` di `routes/web.php` (sekitar baris 44–46).
- Hapus `resources/js/Pages/DesignSystemTest.vue`.
- Cari sisa referensinya: `grep -rn "DesignSystem" resources routes`.

- **Selesai bila:** `grep` tidak menemukan referensi dan build bersih.

## 8. Verifikasi

```bash
npm run build
php artisan test
```

Cek manual di browser, di **kedua tema**, untuk 9 halaman:

1. Halaman Utama
2. Login & Registrasi
3. Dashboard Pengguna & Daftar Modul
4. Materi & Cheat Sheet
5. Praktik (Terminal)
6. Progres & Pencapaian
7. Forum Diskusi
8. Dashboard Administrator
9. Leaderboard & Verifikasi Sertifikat

Yang dicek tiap halaman: teks terbaca (kontras), kartu dan border terlihat, tombol tetap jelas, tidak ada area putih yang tertinggal di tema gelap, dan tidak ada error di konsol browser.

- **Selesai bila:** semua poin "Kriteria selesai" di `PLAN.md` terpenuhi dan dicatat hasilnya.

## 9. Commit, push, dan PR

```bash
git add -A
git commit -m "feat(ui): tambah mode gelap dengan token tema"
git push -u origin feat/dark-mode
```

Buka Pull Request ke `main`, tetapi **jangan merge**. Minta pemilik proyek memindahkan mode gelap dari Bagian 17 ke cakupan SPEC dulu (naikkan versi, catat di Bagian 18.3). Baru setelah itu PR boleh di-merge.

---

## Kalau macet

- **Build gagal dengan error tipe:** perbaiki tipe di komponen yang diubah, jangan memakai `any`.
- **Masih ada area putih di tema gelap:** jalankan ulang `grep` langkah 4; biasanya `bg-white` atau hex yang terlewat.
- **Kedip putih saat reload:** skrip anti-kedip di langkah 5c harus berjalan di `<head>`, sebelum konten dirender.
- **Terminal kosong/putus:** pastikan gateway jalan (`npm run terminal-gateway`) dan tema terminal tidak diubah.
- **Test backend error `DOMDocument`:** pasang ekstensi `php-xml`.

## Yang tidak termasuk

Tema terminal terang, tema gelap untuk PDF sertifikat, sinkronisasi preferensi antar-perangkat, dan penjadwalan tema otomatis. Jangan dikerjakan tanpa persetujuan pemilik.