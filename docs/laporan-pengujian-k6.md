# Laporan Pengujian Performa LinuxLab dengan k6

**Hasil pengujian:** kedua target dalam skrip tercapai. Dengan 3 pengguna virtual selama 30 detik, seluruh 18 permintaan mendapat respons HTTP 200. Waktu respons persentil ke-95 (p95) tercatat **606,05 milidetik**, di bawah target 1.000 milidetik.

## Tujuan dan cara pengujian

Pengujian ini mengukur waktu respons HTTP dan keberhasilan akses ke tiga halaman publik di [LinuxLab](https://linuxlab.my.id/). Pengguna menjalankan [skrip tes-linuxlab.js](../tes-linuxlab.js) melalui CMD di laptop dengan perintah berikut.

```cmd
k6 run tes-linuxlab.js
```

Selama 30 detik, tiga pengguna virtual mengulang urutan yang sama. Setiap pengguna membuka beranda (`/`), halaman login (`/login`), lalu leaderboard (`/leaderboard`). Setelah setiap permintaan, skrip memeriksa apakah statusnya HTTP 200 dan menunggu 2 detik. Skrip hanya membuka halaman login tanpa mengirim kredensial.

## Target dan hasil

| Pemeriksaan | Target dalam skrip | Hasil | Status |
|---|---|---|---|
| Halaman mengembalikan HTTP 200 | 100% pemeriksaan berhasil | 18 dari 18 berhasil (100%) | Lulus |
| Waktu respons HTTP gabungan | p95 di bawah 1.000 ms | 606,05 ms | Lulus |

| Waktu respons untuk ketiga halaman | Hasil |
|---|---:|
| Tercepat | 83,11 ms |
| Median (p50) | 243,98 ms |
| Rata-rata | 275,35 ms |
| Persentil ke-95 (p95) | 606,05 ms |
| Terlama | 622,77 ms |

P95 menunjukkan bahwa sekitar 95% permintaan memiliki waktu respons paling lama 606,05 ms. Bahkan permintaan terlama dalam pengujian ini masih berada di bawah satu detik.

## Penyelesaian putaran

k6 mencatat `6 complete and 0 interrupted iterations`. Artinya, keenam putaran selesai sampai halaman terakhir dan tidak ada putaran yang terputus. Setiap halaman diakses 6 kali, sehingga totalnya 18 permintaan. Durasi aktual yang tercatat sampai pengujian berakhir adalah 31,3 detik.

## Kesimpulan

Pada beban 3 pengguna virtual, ketiga halaman publik LinuxLab memenuhi target keberhasilan akses dan waktu respons HTTP yang ditetapkan dalam skrip. Angka waktu respons merupakan gabungan dari ketiga halaman. Penilaian terhadap waktu tampil di browser, proses masuk akun, penggunaan terminal praktik, atau kapasitas saat satu kelas mengakses bersamaan memerlukan pengujian tersendiri.
