<?php

namespace Database\Seeders;

use App\Models\Lesson;
use App\Models\Question;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

/**
 * Data contoh khusus audit UI (bukan untuk produksi).
 * Tujuan: mengisi halaman admin sampai beberapa halaman penuh agar paginasi,
 * pencarian, dan filter bisa diuji. Jalankan manual:
 *   APP_ENV=audit php artisan db:seed --class=AuditSampleSeeder --force
 */
class AuditSampleSeeder extends Seeder
{
    public function run(): void
    {
        $users = [
            ['Rani Puspita', 'rani', 'rani@linuxlab.local'],
            ['Bagus Setiawan', 'bagus', 'bagus@linuxlab.local'],
            ['Dewi Anggraini', 'dewi', 'dewi@linuxlab.local'],
            ['Fajar Nugroho', 'fajar', 'fajar@linuxlab.local'],
            ['Siti Halimah', 'siti', 'siti@linuxlab.local'],
            ['Yoga Pratama', 'yoga', 'yoga@linuxlab.local'],
            ['Lestari Wulandari', 'lestari', 'lestari@linuxlab.local'],
            ['Hendra Kusuma', 'hendra', 'hendra@linuxlab.local'],
            ['Maya Sari', 'maya', 'maya@linuxlab.local'],
            ['Iwan Saputra', 'iwan', 'iwan@linuxlab.local'],
            ['Nadia Rahma', 'nadia', 'nadia@linuxlab.local'],
            ['Rizky Ramadhan', 'rizky', 'rizky@linuxlab.local'],
            ['Putri Amelia', 'putri', 'putri@linuxlab.local'],
            ['Arif Hidayat', 'arif', 'arif@linuxlab.local'],
            ['Sinta Maharani', 'sinta', 'sinta@linuxlab.local'],
            ['Bayu Prasetyo', 'bayu', 'bayu@linuxlab.local'],
            ['Ayu Lestari', 'ayu', 'ayu@linuxlab.local'],
        ];

        foreach ($users as $i => [$name, $username, $email]) {
            User::unguarded(fn () => User::updateOrCreate(
                ['email' => $email],
                [
                    'name' => $name,
                    'username' => $username,
                    'password' => Hash::make('password'),
                    'role' => 'user',
                    'is_active' => $i % 7 !== 0, // beberapa akun nonaktif agar filter status teruji
                ]
            ));
        }

        // Soal forum agar halaman moderasi lebih dari satu halaman.
        $admin = User::where('role', 'admin')->first();
        $questions = [
            'Perintah untuk melihat ukuran folder?',
            'Kenapa permission ditolak saat menjalankan script?',
            'Cara menyalin seluruh isi direktori ke folder lain',
            'Apa bedanya hard link dan symbolic link?',
            'Bagaimana cara melihat proses yang memakan RAM terbesar?',
            'Perintah grep untuk mencari kata di semua file',
            'Cara menghentikan proses yang tidak merespons',
            'Apa fungsi chmod 755 pada file?',
            'Cara membuat user baru di Linux',
            'Mengapa output perintah ls berbeda warnanya?',
            'Cara mengompres folder menjadi .tar.gz',
            'Perintah untuk memantau penggunaan disk',
            'Apa arti permission rwx pada direktori?',
            'Cara memindahkan file ke direktori induk',
            'Perintah untuk mencari file berdasarkan nama',
            'Bagaimana cara melihat isi file tanpa membukanya di editor?',
            'Apa itu inode dan kapan perlu diperhatikan?',
        ];

        $lesson = Lesson::query()->first();

        foreach ($questions as $i => $title) {
            $asker = User::where('role', 'user')->skip($i % 10)->first();

            Question::unguarded(fn () => Question::updateOrCreate(
                ['title' => $title],
                [
                    'user_id' => $asker?->id ?? $admin?->id,
                    'lesson_id' => $lesson?->id,
                    'body' => "Saya mencoba mengikuti materi modul tetapi masih bingung. {$title} Mohon penjelasan langkah demi langkah.",
                    'is_resolved' => $i % 3 === 0,
                ]
            ));
        }
    }
}
