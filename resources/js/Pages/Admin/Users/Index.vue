<script setup lang="ts">
import { ref, watch } from 'vue';
import { Head, router } from '@inertiajs/vue3';
import AdminLayout from '@/Layouts/AdminLayout.vue';
import AppCard from '@/Components/AppCard.vue';
import AppButton from '@/Components/AppButton.vue';
import AppPagination from '@/Components/AppPagination.vue';
import AppConfirmDialog from '@/Components/AppConfirmDialog.vue';

interface UserItem {
    id: number;
    name: string;
    username: string;
    email: string;
    role: 'user' | 'admin';
    is_active: boolean;
    created_at: string;
    exercise_attempts_count?: number;
    lesson_progress_count?: number;
    badges_count?: number;
}

interface PaginatedData<T> {
    data: T[];
    current_page: number;
    last_page: number;
    total: number;
    links: Array<{ url: string | null; label: string; active: boolean }>;
}

interface Props {
    users: PaginatedData<UserItem>;
    filters: {
        search?: string | null;
        role?: string | null;
        status?: string | null;
    };
    currentAdminId: number;
}

const props = defineProps<Props>();

const searchInput = ref(props.filters.search ?? '');
const roleFilter = ref(props.filters.role ?? '');
const statusFilter = ref(props.filters.status ?? '');

const applyFilters = () => {
    router.get(
        '/admin/users',
        {
            search: searchInput.value || undefined,
            role: roleFilter.value || undefined,
            status: statusFilter.value || undefined,
        },
        { preserveState: true, replace: true }
    );
};

watch([roleFilter, statusFilter], () => {
    applyFilters();
});

// Akun sendiri tidak pernah masuk sini: tombolnya diganti keterangan.
const pendingToggle = ref<UserItem | null>(null);

const toggleUserStatus = (user: UserItem) => {
    if (user.id === props.currentAdminId) return;

    pendingToggle.value = user;
};

const confirmToggleUserStatus = () => {
    if (!pendingToggle.value) return;

    const target = pendingToggle.value;
    router.patch(`/admin/users/${target.id}`, {
        is_active: !target.is_active,
    }, {
        preserveScroll: true,
        onFinish: () => (pendingToggle.value = null),
    });
};

const formatDate = (dateStr: string) => {
    try {
        return new Intl.DateTimeFormat('id-ID', {
            dateStyle: 'medium',
        }).format(new Date(dateStr));
    } catch {
        return dateStr;
    }
};
</script>

<template>
    <AdminLayout>
        <Head title="Kelola Pengguna - Admin LinuxLab" />

        <div class="space-y-6">
            <!-- Header Halaman -->
            <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4 bg-surface-card p-6 rounded-card border border-border">
                <div>
                    <div class="flex items-center gap-2 mb-1">
                        <svg class="w-6 h-6 text-brand-primary-light" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4.354a4 4 0 110 5.292M15 21H3v-1a6 6 0 0112 0v1zm0 0h6v-1a6 6 0 00-9-5.197M13 7a4 4 0 11-8 0 4 4 0 018 0z" />
                        </svg>
                        <h1 class="text-xl sm:text-2xl font-bold text-text-primary tracking-tight">
                            Manajemen Pengguna
                        </h1>
                    </div>
                    <p class="text-sm text-text-muted">
                        Kelola akun pengguna terdaftar, pantau keaktifan belajar, dan atur status akses login.
                    </p>
                </div>
            </div>

            <!-- Toolbar Pencarian & Filter -->
            <div class="admin-toolbar">
                <form @submit.prevent="applyFilters" class="admin-search">
                    <span class="admin-search-icon">
                        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
                        </svg>
                    </span>
                    <input
                        v-model="searchInput"
                        type="search"
                        placeholder="Cari nama, username, atau email"
                        aria-label="Cari pengguna"
                        class="admin-search-input"
                    />
                </form>

                <div class="admin-toolbar-group">
                    <select
                        v-model="roleFilter"
                        aria-label="Filter peran pengguna"
                        class="admin-field"
                    >
                        <option value="">Semua Peran</option>
                        <option value="user">User Biasa</option>
                        <option value="admin">Administrator</option>
                    </select>

                    <select
                        v-model="statusFilter"
                        aria-label="Filter status akun"
                        class="admin-field"
                    >
                        <option value="">Semua Status</option>
                        <option value="active">Aktif</option>
                        <option value="inactive">Nonaktif</option>
                    </select>
                </div>
            </div>

            <!-- Tabel Pengguna -->
            <AppCard>
                <div class="overflow-x-auto">
                    <table class="w-full text-left text-sm">
                        <thead class="bg-surface-high text-text-dim text-[11px] font-mono uppercase tracking-wider border-b border-border">
                            <tr>
                                <th class="py-3 px-4">PENGGUNA</th>
                                <th class="py-3 px-4">EMAIL</th>
                                <th class="py-3 px-4">PERAN</th>
                                <th class="py-3 px-4">STATUS</th>
                                <th class="py-3 px-4">TERDAFTAR</th>
                                <th class="py-3 px-4 text-right">AKSI KONTROL</th>
                            </tr>
                        </thead>
                        <tbody class="divide-y divide-border">
                            <tr
                                v-for="u in users.data"
                                :key="u.id"
                                class="hover:bg-surface-elevated/40 transition-colors"
                            >
                                <td class="py-3.5 px-4">
                                    <div class="flex items-center gap-3">
                                        <div class="w-8 h-8 rounded-full bg-surface-elevated border border-border flex items-center justify-center font-mono text-xs font-bold text-brand-primary-light shrink-0">
                                            {{ u.name.charAt(0).toUpperCase() }}
                                        </div>
                                        <div>
                                            <div class="font-semibold text-text-primary flex items-center gap-1.5">
                                                <span>{{ u.name }}</span>
                                                <span v-if="u.id === currentAdminId" class="text-[11px] px-2 py-0.5 rounded-badge bg-brand-primary/10 text-brand-primary-light font-semibold">
                                                    Anda
                                                </span>
                                            </div>
                                            <div class="text-xs text-text-dim font-mono">@{{ u.username }}</div>
                                        </div>
                                    </div>
                                </td>
                                <td class="py-3.5 px-4 text-xs font-mono text-text-muted">
                                    {{ u.email }}
                                </td>
                                <td class="py-3.5 px-4">
                                    <span
                                        class="px-2 py-0.5 rounded-badge text-[11px] font-semibold"
                                        :class="u.role === 'admin' ? 'bg-warning-surface text-warning-text border border-warning-border-strong' : 'bg-surface-elevated text-text-muted border border-border'"
                                    >
                                        {{ u.role === 'admin' ? 'Administrator' : 'Pengguna' }}
                                    </span>
                                </td>
                                <td class="py-3.5 px-4">
                                    <span
                                        class="inline-flex items-center gap-1 px-2 py-0.5 rounded-badge text-[11px] font-semibold"
                                        :class="u.is_active ? 'bg-brand-primary/10 text-brand-primary-light border border-brand-primary/30' : 'bg-brand-danger/10 text-brand-danger-light border border-brand-danger/30'"
                                    >
                                        <span class="w-1.5 h-1.5 rounded-full" :class="u.is_active ? 'bg-brand-primary' : 'bg-brand-danger'"></span>
                                        {{ u.is_active ? 'Aktif' : 'Nonaktif' }}
                                    </span>
                                </td>
                                <td class="py-3.5 px-4 text-xs text-text-dim font-mono">
                                    {{ formatDate(u.created_at) }}
                                </td>
                                <td class="py-3.5 px-4 text-right">
                                    <!-- Akun sendiri: status dikunci, tampilkan sebagai keterangan bukan tombol mati -->
                                    <span
                                        v-if="u.id === currentAdminId"
                                        class="inline-block text-xs text-text-dim"
                                    >
                                        Akun Anda
                                    </span>

                                    <!-- Akun pengguna lain -->
                                    <AppButton
                                        v-else
                                        type="button"
                                        :variant="u.is_active ? 'danger' : 'primary'"
                                        size="sm"
                                        @click="toggleUserStatus(u)"
                                    >
                                        {{ u.is_active ? 'Nonaktifkan' : 'Aktifkan' }}
                                    </AppButton>
                                </td>
                            </tr>
                            <tr v-if="users.data.length === 0">
                                <td colspan="6" class="py-8 text-center text-xs text-text-muted">
                                    Tidak ada data pengguna yang sesuai.
                                </td>
                            </tr>
                        </tbody>
                    </table>
                </div>

            </AppCard>

            <AppPagination :paginator="users" />
        </div>

        <AppConfirmDialog
            :show="pendingToggle !== null"
            :title="pendingToggle?.is_active ? 'Nonaktifkan akun ini?' : 'Aktifkan akun ini?'"
            :message="pendingToggle?.is_active
                ? `Akun “${pendingToggle?.name ?? ''}” (@${pendingToggle?.username ?? ''}) tidak akan bisa login sampai diaktifkan kembali.`
                : `Akun “${pendingToggle?.name ?? ''}” (@${pendingToggle?.username ?? ''}) akan bisa login kembali.`"
            :confirm-label="pendingToggle?.is_active ? 'Nonaktifkan' : 'Aktifkan'"
            @confirm="confirmToggleUserStatus"
            @cancel="pendingToggle = null"
        />
    </AdminLayout>
</template>
