<?php

use App\Models\TerminalSession;
use App\Models\User;
use App\Services\TerminalService;
use Illuminate\Support\Facades\Auth;

test('pengguna yang dinonaktifkan langsung di-logout pada permintaan berikutnya (FR-ADMIN-04)', function () {
    $user = User::factory()->create(['is_active' => true]);

    $this->actingAs($user)->get('/dashboard')->assertStatus(200);

    // Administrator menonaktifkan akun saat pengguna masih memegang sesi login
    $user->forceFill(['is_active' => false])->save();

    $response = $this->actingAs($user)->get('/dashboard');

    $response->assertRedirect(route('login'));
    $response->assertSessionHas('error', 'Akun Anda dinonaktifkan oleh administrator. Silakan hubungi admin.');
    expect(Auth::check())->toBeFalse();
});

test('pengguna nonaktif ditolak pada permintaan JSON dengan status 403 (FR-ADMIN-04)', function () {
    $user = User::factory()->create(['is_active' => false]);

    $this->actingAs($user)
        ->postJson('/terminal/sessions', [])
        ->assertStatus(403)
        ->assertJsonPath('message', 'Akun Anda dinonaktifkan oleh administrator. Silakan hubungi admin.');
});

test('halaman login menampilkan pesan akun dinonaktifkan', function () {
    $this->withSession(['error' => 'Akun Anda dinonaktifkan oleh administrator. Silakan hubungi admin.'])
        ->get('/login')
        ->assertStatus(200)
        ->assertInertia(fn ($page) => $page
            ->component('Auth/Login')
            ->where('error', 'Akun Anda dinonaktifkan oleh administrator. Silakan hubungi admin.')
        );
});

test('administrator menonaktifkan pengguna menghancurkan sesi terminal aktifnya (SEC-TERM-06)', function () {
    $admin = User::factory()->admin()->create(['is_active' => true]);
    $user = User::factory()->create(['is_active' => true]);

    $session = TerminalSession::create([
        'user_id' => $user->id,
        'container_id' => 'dummy-container-id',
        'status' => 'active',
        'ws_token' => str_repeat('a', 64),
        'expires_at' => now()->addMinutes(30),
    ]);

    $this->mock(TerminalService::class, function ($mock) use ($session) {
        $mock->shouldReceive('destroySession')
            ->once()
            ->withArgs(fn (TerminalSession $target) => $target->id === $session->id)
            ->andReturn(true);
    });

    $this->actingAs($admin)
        ->patch("/admin/users/{$user->id}", ['is_active' => false])
        ->assertRedirect();

    expect($user->fresh()->is_active)->toBeFalse();
});

test('pengguna yang diaktifkan kembali dapat memakai aplikasi seperti biasa (FR-ADMIN-04)', function () {
    $admin = User::factory()->admin()->create(['is_active' => true]);
    $user = User::factory()->create(['is_active' => false]);

    $this->actingAs($admin)
        ->patch("/admin/users/{$user->id}", ['is_active' => true])
        ->assertRedirect();

    $this->actingAs($user->fresh())->get('/dashboard')->assertStatus(200);
});
