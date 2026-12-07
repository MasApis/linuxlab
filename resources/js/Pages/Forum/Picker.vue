<script setup lang="ts">
import { computed, ref } from 'vue';
import { Head, Link } from '@inertiajs/vue3';
import UserLayout from '@/Layouts/UserLayout.vue';
import Breadcrumbs from '@/Components/Breadcrumbs.vue';

interface PickerLesson {
    id: number;
    title: string;
    slug: string;
    order: number;
    questions_count: number;
}

interface PickerModule {
    id: number;
    title: string;
    slug: string;
    order: number;
    lessons: PickerLesson[];
}

interface Props {
    modules: PickerModule[];
    lessonProgress: Record<number, string>;
}

const props = defineProps<Props>();

const searchQuery = ref('');

const activeModule = computed(() =>
    props.modules.find((m) => m.lessons.some((l) => (props.lessonProgress[l.id] ?? '') === 'in_progress')) ?? null,
);

const matches = (text: string) => text.toLowerCase().includes(searchQuery.value.trim().toLowerCase());

const visibleModules = computed(() =>
    props.modules
        .map((m) => ({
            ...m,
            lessons: searchQuery.value.trim() === '' ? m.lessons : m.lessons.filter((l) => matches(l.title)),
        }))
        .filter((m) => m.lessons.length > 0 || (searchQuery.value.trim() !== '' && matches(m.title))),
);

const totalQuestions = computed(() =>
    props.modules.reduce((sum, m) => sum + m.lessons.reduce((s, l) => s + l.questions_count, 0), 0),
);

const statusLabel = (lesson: PickerLesson) => {
    const status = props.lessonProgress[lesson.id];
    if (status === 'completed') return 'Selesai dipelajari';
    if (status === 'in_progress') return 'Sedang dipelajari';
    return 'Belum dimulai';
};
</script>

<template>
    <UserLayout>
        <Head title="Forum Diskusi - LinuxLab" />

        <div class="py-8 space-y-6">
            <Breadcrumbs :items="[{ label: 'Beranda', href: route('dashboard') }, { label: 'Forum Diskusi' }]" />

            <!-- Header -->
            <div class="space-y-3">
                <h1 class="font-display text-2xl sm:text-3xl font-bold text-ink tracking-tight">Forum Diskusi</h1>
                <p class="text-sm text-text-muted max-w-2xl leading-relaxed">
                    Setiap pelajaran punya ruang diskusinya sendiri. Pilih pelajaran yang ingin kamu tanyakan atau bantu jawab.
                </p>
                <p class="text-xs text-text-dim font-mono">{{ totalQuestions }} pertanyaan di {{ modules.length }} modul</p>
            </div>

            <!-- Lanjutkan belajar -->
            <Link
                v-if="activeModule"
                :href="route('modules.show', activeModule.slug)"
                class="flex items-center justify-between gap-4 rounded-card border border-brand-primary/30 bg-brand-primary/5 px-5 py-4 transition-colors hover:border-brand-primary/60"
            >
                <div class="min-w-0">
                    <p class="text-xs text-text-muted">Lanjutkan belajar</p>
                    <p class="text-sm font-semibold text-ink truncate">
                        Modul {{ activeModule.order }}: {{ activeModule.title }}
                    </p>
                </div>
                <span class="shrink-0 text-xs font-semibold text-brand-primary-light">Buka modul</span>
            </Link>

            <!-- Cari pelajaran -->
            <div class="relative max-w-md">
                <label for="forum-lesson-search" class="sr-only">Cari pelajaran</label>
                <span class="absolute inset-y-0 left-0 pl-3.5 flex items-center pointer-events-none text-text-muted" aria-hidden="true">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
                    </svg>
                </span>
                <input
                    id="forum-lesson-search"
                    v-model="searchQuery"
                    type="text"
                    placeholder="Cari pelajaran..."
                    class="w-full pl-9 pr-4 py-2.5 rounded-lg bg-surface-card border-2 border-border-input text-sm text-text-primary placeholder:text-text-dim focus:outline-none focus:border-brand-primary focus:ring-2 focus:ring-brand-primary/30 transition-colors"
                />
            </div>

            <!-- Modul & pelajaran -->
            <div v-if="visibleModules.length > 0" class="grid gap-4 md:grid-cols-2">
                <section
                    v-for="mod in visibleModules"
                    :key="mod.id"
                    class="rounded-card border border-border bg-surface-card p-5 space-y-3"
                >
                    <div class="flex items-baseline justify-between gap-3">
                        <h2 class="font-display text-base font-bold text-ink leading-snug">
                            Modul {{ mod.order }}: {{ mod.title }}
                        </h2>
                        <Link :href="route('modules.show', mod.slug)" class="shrink-0 text-xs text-text-muted hover:text-brand-primary-light">
                            Materi
                        </Link>
                    </div>

                    <ul class="divide-y divide-border/60">
                        <li v-for="lesson in mod.lessons" :key="lesson.id">
                            <Link
                                :href="route('forum.index', lesson.slug)"
                                class="flex items-center justify-between gap-3 py-2.5 -mx-2 px-2 rounded-md transition-colors hover:bg-surface-high"
                            >
                                <div class="min-w-0">
                                    <p class="text-sm text-text-primary truncate">
                                        {{ lesson.order }}. {{ lesson.title }}
                                    </p>
                                    <p class="text-xs text-text-dim">{{ statusLabel(lesson) }}</p>
                                </div>
                                <span class="shrink-0 text-xs font-mono text-text-muted">
                                    {{ lesson.questions_count }} pertanyaan
                                </span>
                            </Link>
                        </li>
                    </ul>
                </section>
            </div>

            <div v-else class="rounded-card border border-border bg-surface-card p-8 text-center space-y-2">
                <p class="text-sm font-semibold text-ink">Pelajaran tidak ditemukan</p>
                <p class="text-sm text-text-muted">Tidak ada pelajaran yang cocok dengan "{{ searchQuery.trim() }}".</p>
                <button type="button" class="text-sm font-semibold text-brand-primary-light hover:underline" @click="searchQuery = ''">
                    Tampilkan semua pelajaran
                </button>
            </div>
        </div>
    </UserLayout>
</template>
