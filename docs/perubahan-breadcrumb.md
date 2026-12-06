# Perubahan Breadcrumb

Tanggal: 2026-12-05
Status: diterapkan (2026-12-05)

## Masalah

Breadcrumb "Beranda / Modul / ..." di lima halaman memakai markup yang sama dan punya masalah yang sama:

- Ikon rumah 16px dengan garis 2px terlihat lebih berat dan lebih besar daripada teks 14px, sehingga tidak sejajar secara optik.
- Jarak ikon ke teks hanya 4px, sedangkan pemisah `/` berjarak 8px. Ritmenya tidak rata.
- Belum ada `aria-label` pada `nav`, `aria-hidden` pada ikon dan pemisah, serta `aria-current` pada crumb terakhir.
- Di layar sempit breadcrumb terpotong: ada yang memakai `overflow-x-auto` (bisa di-scroll tanpa tanda) dan ada yang meluber karena tidak boleh turun baris.

## Halaman yang diperbaiki

1. `resources/js/Pages/Lessons/Show.vue` — breadcrumb pelajaran.
2. `resources/js/Pages/Modules/Show.vue` — tambah `flex-wrap` (sekarang belum ada).
3. `resources/js/Pages/Forum/Index.vue` — pertahankan titik hijau di "Forum Diskusi".
4. `resources/js/Pages/Forum/Show.vue` — pertahankan `truncate` pada judul pertanyaan.
5. `resources/js/Pages/Lessons/Practice.vue` — pertahankan label "Dashboard", garis bawah, dan tautan kanan.

## Perubahan yang sama di kelima halaman

- Ikon rumah diganti path Heroicons v2, `stroke-width="1.75"`, `w-4 h-4 shrink-0`, `aria-hidden="true"`.
- Ikon digeser naik 1px (`-translate-y-px`) supaya sejajar optis dengan huruf; diperiksa di browser.
- Jarak ikon ke teks `gap-1.5` (6px); jarak antar-crumb `gap-x-2 gap-y-1` (8px).
- `nav` diberi `aria-label="Breadcrumb"` dan `flex-wrap`; `overflow-x-auto whitespace-nowrap` dibuang supaya breadcrumb turun baris, bukan terpotong.
- Pemisah `/` diberi `aria-hidden="true"` dan `select-none`.
- Crumb terakhir diberi `aria-current="page"`.

Tidak ada perubahan route, teks, warna, atau susunan halaman.

## Keputusan

Tidak membuat komponen breadcrumb bersama. Markup memang mirip, tetapi tiap halaman punya detail berbeda (garis bawah dan tautan kanan di Practice, titik hijau di Forum, `truncate` judul pertanyaan, jumlah crumb). Komponen bersama harus menampung semua variasi itu sehingga kodenya lebih panjang daripada lima blok kecil yang sudah ada. Kalau detail halaman makin sering berubah, pertimbangkan komponen bersama.

## Verifikasi

- `npm run build` (termasuk pemeriksaan tipe `vue-tsc`).
- `php artisan test`.
- Cek browser pada lebar 1311px dan ±375px: ikon sejajar, breadcrumb turun baris dengan rapi, fokus keyboard terlihat.

### Hasil

- `npm run build` (vue-tsc + vite): lulus.
- `php artisan test`: 100 test lulus, 575 assertion (dijalankan dengan `php8.4`; `php` 8.5 di mesin ini tidak memuat ekstensi `dom`).
- Cek browser pada 1311px dan 375px: transform `-translate-y-px` terpasang di kelima halaman, ikon rumah sejajar dengan teks, breadcrumb turun baris tanpa scroll horizontal.
- Catatan: `Forum/Show` tidak bisa dibuka di browser saat itu karena belum ada pertanyaan di database; kelasnya sama dengan empat halaman lain dan lolos `vue-tsc`.

## Revisi 2026-12-07 — breadcrumb jadi path bar

Permintaan pengguna: breadcrumb dan tautan "Baca Materi Pelajaran" terlihat seperti teks biasa. Keputusan lama (tanpa komponen bersama) dibatalkan.

- Breadcrumb kini satu komponen `resources/js/Components/Breadcrumbs.vue`, dipakai di lima halaman yang sama.
- Bentuknya bar tipis: `rounded-lg border border-border bg-surface-card`, pemisah `/` monospace, crumb aktif `text-ink font-semibold` + titik `bg-brand-primary`, tautan punya hover fill dan focus ring.
- Perbedaan per halaman yang dulu jadi alasan markup terpisah kini diserap komponen: titik hijau selalu ada di crumb aktif, tautan kanan Practice dipindah keluar `nav` menjadi `AppButton` "Baca Materi Pelajaran" (ikon saja 40x40 di bawah `sm`), label "Dashboard" diseragamkan jadi "Beranda", `truncate` judul diganti wrap.
- `npm run build` (vue-tsc + vite) dan `php artisan test` (101 test, 599 assertion) lulus. Dicek di browser: 1311px dan 390px, mode terang dan gelap, lima halaman.

## Pesan commit

```
fix(ui): rapikan breadcrumb di lima halaman

- ikon rumah Heroicons v2, stroke 1.75, kunci ukuran (shrink-0)
- jarak ikon-teks 6px dan pemisah "/" konsisten 8px
- breadcrumb turun baris di layar sempit, tanpa scroll horizontal
- tambah aria-label, aria-hidden, aria-current
- catat masalah, rencana, dan verifikasi di docs/perubahan-breadcrumb.md
```
