<script setup lang="ts">
import { ref, computed } from 'vue';
import { Head, Link, useForm, usePage } from '@inertiajs/vue3';
import UserLayout from '@/Layouts/UserLayout.vue';
import AppCard from '@/Components/AppCard.vue';
import AppButton from '@/Components/AppButton.vue';
import Breadcrumbs from '@/Components/Breadcrumbs.vue';
import FormInput from '@/Components/FormInput.vue';
import EmptyState from '@/Components/EmptyState.vue';
import type { Question } from '@/types';

interface LessonContext {
    id: number;
    title: string;
    slug: string;
    order: number;
    module: {
        id: number;
        title: string;
        slug: string;
        order: number;
    };
}

interface Props {
    lesson: LessonContext;
    questions: Question[];
}

const props = defineProps<Props>();
const page = usePage();

const isAsking = ref(false);
const searchQuery = ref('');
const activeFilter = ref<'all' | 'resolved' | 'unresolved'>('all');

const form = useForm({
    title: '',
    body: '',
});

const titleInput = ref<HTMLInputElement | null>(null);
const bodyInput = ref<HTMLTextAreaElement | null>(null);

const submitQuestion = () => {
    form.post(route('forum.store', props.lesson.slug), {
        onSuccess: () => {
            form.reset();
            isAsking.value = false;
        },
        // Fokus ke field pertama yang gagal agar pesan error langsung terbaca.
        onError: (errors) => {
            if (errors.title) titleInput.value?.focus();
            else if (errors.body) bodyInput.value?.focus();
        },
    });
};

const resolvedCount = computed(() => props.questions.filter((q) => q.is_resolved).length);
const unresolvedCount = computed(() => props.questions.filter((q) => !q.is_resolved).length);

const filteredQuestions = computed(() => {
    return props.questions.filter((q) => {
        const matchesSearch =
            searchQuery.value.trim() === '' ||
            q.title.toLowerCase().includes(searchQuery.value.toLowerCase()) ||
            q.body.toLowerCase().includes(searchQuery.value.toLowerCase());

        if (!matchesSearch) return false;

        if (activeFilter.value === 'resolved') {
            return q.is_resolved;
        }
        if (activeFilter.value === 'unresolved') {
            return !q.is_resolved;
        }
        return true;
    });
});

const isFiltering = computed(() => searchQuery.value.trim() !== '' || activeFilter.value !== 'all');

// Tiga keadaan kosong yang berbeda: tanpa pertanyaan, pencarian nihil, filter nihil.
const emptyState = computed(() => {
    if (searchQuery.value.trim() !== '') {
        return {
            title: 'Pertanyaan Tidak Ditemukan',
            description: `Tidak ada diskusi yang cocok dengan "${searchQuery.value.trim()}". Coba kata kunci lain atau tampilkan semua diskusi.`,
        };
    }
    if (activeFilter.value === 'resolved') {
        return {
            title: 'Belum Ada Diskusi Selesai',
            description: 'Belum ada pertanyaan yang ditandai selesai pada pelajaran ini. Tampilkan semua diskusi untuk melihat yang masih terbuka.',
        };
    }
    if (activeFilter.value === 'unresolved') {
        return {
            title: 'Tidak Ada Diskusi Terbuka',
            description: 'Semua pertanyaan pada pelajaran ini sudah selesai. Tampilkan semua diskusi untuk melihatnya.',
        };
    }
    return {
        title: 'Belum Ada Diskusi Pada Pelajaran Ini',
        description: 'Jadilah yang pertama mengajukan pertanyaan atau memulai diskusi untuk membantu proses belajar teman-teman lainnya!',
    };
});

const resetFilters = () => {
    searchQuery.value = '';
    activeFilter.value = 'all';
};
</script>

<template>
    <UserLayout>
        <Head :title="`Forum: ${lesson.title} - LinuxLab`" />

        <div class="py-8 space-y-6">
            <!-- Breadcrumbs Navigation -->
            <Breadcrumbs
                :items="[
                    { label: 'Beranda', href: route('dashboard') },
                    { label: `Modul ${lesson.module.order}: ${lesson.module.title}`, href: route('modules.show', lesson.module.slug) },
                    { label: `Pelajaran ${lesson.order}: ${lesson.title}`, href: route('lessons.show', [lesson.module.slug, lesson.slug]) },
                    { label: 'Forum Diskusi' },
                ]"
            />

            <!-- Forum Header Card -->
            <AppCard class="p-6 sm:p-8 bg-surface-card border-border">
                <div class="flex flex-col md:flex-row md:items-center justify-between gap-4">
                    <div class="space-y-2">
                        <div class="flex items-center gap-2">
                            <span class="text-xs font-mono font-bold px-2.5 py-0.5 rounded bg-brand-primary/10 text-brand-primary-light border border-brand-primary/30">
                                PELAJARAN {{ lesson.order }}
                            </span>
                            <span class="text-xs font-mono px-2 py-0.5 rounded bg-surface-elevated text-text-muted border border-border">
                                {{ lesson.module.title }}
                            </span>
                        </div>
                        <h1 class="font-display text-2xl sm:text-3xl font-bold text-ink tracking-tight">
                            Forum Diskusi: {{ lesson.title }}
                        </h1>
                        <p class="text-sm text-text-muted max-w-2xl leading-relaxed">
                            Diskusikan kendala, tanyakan konsep yang membingungkan, atau bagikan temuan menarik seputar materi dan latihan pada pelajaran ini bersama komunitas LinuxLab.
                        </p>
                    </div>

                    <!-- Action Buttons -->
                    <div class="flex flex-wrap items-center gap-3">
                        <Link :href="route('lessons.practice', lesson.slug)" class="w-full sm:w-auto">
                            <AppButton variant="secondary" size="md" class="w-full sm:w-auto">
                                <svg class="w-4 h-4 mr-2 text-brand-primary dark:text-brand-primary-light" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 9l3 3-3 3m5 0h3M5 20h14a2 2 0 002-2V6a2 2 0 00-2-2H5a2 2 0 00-2 2v12a2 2 0 002 2z" />
                                </svg>
                                Buka Praktik Terminal
                            </AppButton>
                        </Link>
                        <AppButton
                            v-if="!isAsking"
                            variant="primary"
                            size="md"
                            class="w-full sm:w-auto"
                            @click="isAsking = true"
                        >
                            <svg class="w-4 h-4 mr-2" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4" />
                            </svg>
                            Tanya Pertanyaan
                        </AppButton>
                    </div>
                </div>

                <!-- Flash Message Notification -->
                <div
                    v-if="page.props.flash?.success"
                    role="status"
                    class="mt-4 p-4 rounded-xl bg-brand-primary/10 border border-brand-primary/30 text-brand-primary-light text-sm font-medium flex items-center gap-2"
                >
                    <svg class="w-5 h-5 shrink-0" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
                        <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd" />
                    </svg>
                    <span>{{ page.props.flash.success }}</span>
                </div>
            </AppCard>

            <!-- Form Buat Pertanyaan Baru (FR-FORUM-01) -->
            <transition
                enter-active-class="transition duration-200 ease-out"
                enter-from-class="transform opacity-0 -translate-y-2"
                enter-to-class="transform opacity-100 translate-y-0"
                leave-active-class="transition duration-150 ease-in"
                leave-from-class="transform opacity-100 translate-y-0"
                leave-to-class="transform opacity-0 -translate-y-2"
            >
                <AppCard v-if="isAsking" class="p-6 sm:p-8 bg-surface-card border-brand-primary/40 shadow-lg shadow-brand-primary/5">
                    <div class="flex items-center justify-between pb-4 mb-4 border-b border-border">
                        <div class="flex items-center gap-2">
                            <span class="w-2.5 h-2.5 rounded-full bg-brand-primary"></span>
                            <h2 class="font-display text-lg font-bold text-ink">Ajukan Pertanyaan Baru</h2>
                        </div>
                        <button
                            type="button"
                            @click="isAsking = false"
                            class="text-xs text-text-muted hover:text-text-primary transition-colors"
                        >
                            Batal
                        </button>
                    </div>

                    <form @submit.prevent="submitQuestion" class="space-y-4">
                        <!-- Judul Pertanyaan -->
                        <div>
                            <label for="question-title" class="block text-xs font-semibold text-text-muted uppercase tracking-wider mb-1.5">
                                Judul Pertanyaan <span class="text-brand-danger dark:text-brand-danger-light" aria-hidden="true">*</span>
                            </label>
                            <input
                                id="question-title"
                                ref="titleInput"
                                v-model="form.title"
                                type="text"
                                aria-required="true"
                                :aria-invalid="form.errors.title ? 'true' : undefined"
                                :aria-describedby="form.errors.title ? 'question-title-help question-title-error' : 'question-title-help'"
                                placeholder="Contoh: Mengapa perintah cd .. membawa saya ke root bukannya folder sebelumnya?"
                                class="w-full px-4 py-2.5 rounded-xl bg-surface-card border-2 text-text-primary text-sm placeholder:text-text-dim focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                                :class="form.errors.title ? 'border-brand-danger' : 'border-border-input focus:border-brand-primary'"
                            />
                            <p id="question-title-help" class="mt-1 text-xs text-text-muted">5–255 karakter.</p>
                            <p v-if="form.errors.title" id="question-title-error" class="mt-1 text-xs text-brand-danger dark:text-brand-danger-light">
                                {{ form.errors.title }}
                            </p>
                        </div>

                        <!-- Isi Pertanyaan -->
                        <div>
                            <label for="question-body" class="block text-xs font-semibold text-text-muted uppercase tracking-wider mb-1.5">
                                Rincian Pertanyaan & Konteks <span class="text-brand-danger dark:text-brand-danger-light" aria-hidden="true">*</span>
                            </label>
                            <textarea
                                id="question-body"
                                ref="bodyInput"
                                v-model="form.body"
                                rows="5"
                                aria-required="true"
                                :aria-invalid="form.errors.body ? 'true' : undefined"
                                :aria-describedby="form.errors.body ? 'question-body-help question-body-error' : 'question-body-help'"
                                placeholder="Contoh: Saya menjalankan ls -la di /home/student lalu muncul pesan Permission denied..."
                                class="w-full px-4 py-3 rounded-xl bg-surface-card border-2 text-text-primary text-sm placeholder:text-text-dim focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all font-sans leading-relaxed"
                                :class="form.errors.body ? 'border-brand-danger' : 'border-border-input focus:border-brand-primary'"
                            ></textarea>
                            <p id="question-body-help" class="mt-1 text-xs text-text-muted">Minimal 10 karakter. Sebutkan perintah yang dijalankan dan pesan kesalahan yang muncul.</p>
                            <p v-if="form.errors.body" id="question-body-error" class="mt-1 text-xs text-brand-danger dark:text-brand-danger-light">
                                {{ form.errors.body }}
                            </p>
                        </div>

                        <div class="flex flex-wrap items-center justify-between gap-3 pt-2">
                            <span class="text-xs text-text-muted flex items-center gap-1.5">
                                <svg class="w-4 h-4 text-brand-primary dark:text-brand-primary-light" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
                                </svg>
                                Pertanyaan akan terhubung secara otomatis ke pelajaran ini.
                            </span>

                            <AppButton
                                type="submit"
                                variant="primary"
                                size="md"
                                :disabled="form.processing"
                            >
                                {{ form.processing ? 'Mengirim...' : 'Kirim Pertanyaan' }}
                            </AppButton>
                        </div>
                    </form>
                </AppCard>
            </transition>

            <!-- Search & Filter Controls -->
            <div class="bg-surface-card p-4 rounded-xl border border-border flex flex-col sm:flex-row gap-3 sm:items-center justify-between">
                <!-- Search Box -->
                <div class="relative flex-1 max-w-md">
                    <label for="forum-search" class="sr-only">Cari pertanyaan diskusi</label>
                    <span class="absolute inset-y-0 left-0 pl-3.5 flex items-center pointer-events-none text-text-muted" aria-hidden="true">
                        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
                        </svg>
                    </span>
                    <input
                        id="forum-search"
                        v-model="searchQuery"
                        type="text"
                        placeholder="Cari pertanyaan diskusi..."
                        class="w-full pl-9 pr-4 py-2 rounded-lg bg-surface-card border-2 border-border-input text-sm text-text-primary placeholder:text-text-dim focus:outline-none focus:border-brand-primary focus:ring-2 focus:ring-brand-primary/30 transition-colors"
                    />
                </div>

                <!-- Filter Chips -->
                <div class="flex flex-wrap items-center gap-1.5 p-1 bg-surface-base rounded-lg border border-border" role="group" aria-label="Filter diskusi">
                    <button
                        type="button"
                        @click="activeFilter = 'all'"
                        :aria-pressed="activeFilter === 'all'"
                        class="px-3 py-1 text-xs font-semibold rounded transition-colors"
                        :class="[
                            activeFilter === 'all'
                                ? 'bg-brand-primary text-on-color font-bold'
                                : 'text-text-muted hover:text-text-primary',
                        ]"
                    >
                        Semua ({{ questions.length }})
                    </button>
                    <button
                        type="button"
                        @click="activeFilter = 'resolved'"
                        :aria-pressed="activeFilter === 'resolved'"
                        class="px-3 py-1 text-xs font-semibold rounded transition-colors"
                        :class="[
                            activeFilter === 'resolved'
                                ? 'bg-brand-primary text-on-color font-bold'
                                : 'text-text-muted hover:text-text-primary',
                        ]"
                    >
                        Selesai ({{ resolvedCount }})
                    </button>
                    <button
                        type="button"
                        @click="activeFilter = 'unresolved'"
                        :aria-pressed="activeFilter === 'unresolved'"
                        class="px-3 py-1 text-xs font-semibold rounded transition-colors"
                        :class="[
                            activeFilter === 'unresolved'
                                ? 'bg-brand-primary text-on-color font-bold'
                                : 'text-text-muted hover:text-text-primary',
                        ]"
                    >
                        Terbuka ({{ unresolvedCount }})
                    </button>
                </div>
            </div>

            <!-- Daftar Pertanyaan (FR-FORUM-05: Terurut dari yang terbaru) -->
            <div v-if="filteredQuestions.length > 0" class="space-y-3">
                <Link
                    v-for="q in filteredQuestions"
                    :key="q.id"
                    :href="route('forum.show', q.id)"
                    class="block group"
                >
                    <AppCard class="p-5 sm:p-6 bg-surface-card border-border hover:border-brand-primary/50 transition-all duration-150">
                        <div class="flex flex-col sm:flex-row sm:items-start justify-between gap-4">
                            <div class="space-y-2 flex-1">
                                <!-- Status Badge & Metadata -->
                                <div class="flex items-center gap-2 flex-wrap text-xs">
                                    <span
                                        v-if="q.is_resolved"
                                        class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full font-mono text-xs font-semibold bg-brand-primary/10 text-brand-primary-light border border-brand-primary/30"
                                    >
                                        <svg class="w-3.5 h-3.5 text-brand-primary dark:text-brand-primary-light" fill="currentColor" viewBox="0 0 20 20">
                                            <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd" />
                                        </svg>
                                        Selesai
                                    </span>
                                    <span
                                        v-else
                                        class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full font-mono text-xs font-semibold bg-brand-secondary/10 text-brand-secondary-light border border-brand-secondary/30"
                                    >
                                        <svg class="w-3.5 h-3.5 text-brand-secondary-light" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
                                        </svg>
                                        Terbuka
                                    </span>

                                    <span class="text-text-dim">•</span>
                                    <span class="text-text-muted">{{ q.created_at_human || q.created_at }}</span>
                                    <span class="text-text-dim">•</span>
                                    <span class="text-text-muted">oleh <strong class="text-text-primary">{{ q.user.name }}</strong></span>
                                </div>

                                <!-- Judul Pertanyaan (di-escape via {{ }}) -->
                                <h3 class="font-display text-base sm:text-lg font-bold text-ink group-hover:text-brand-primary-light transition-colors leading-snug">
                                    {{ q.title }}
                                </h3>

                                <!-- Cuplikan Isi -->
                                <p class="text-xs sm:text-sm text-text-muted line-clamp-2 leading-relaxed">
                                    {{ q.body }}
                                </p>
                            </div>

                            <!-- Jawaban Counter Pill + petunjuk kartu bisa dibuka -->
                            <div class="sm:text-right shrink-0 flex sm:flex-col items-center sm:items-end gap-1.5 sm:gap-1">
                                <div class="inline-flex items-center gap-1.5 px-3 py-1 rounded-lg bg-surface-high border border-border text-xs font-semibold tabular-nums text-text-primary">
                                    <svg class="w-4 h-4 text-brand-primary dark:text-brand-primary-light" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 12h.01M12 12h.01M16 12h.01M21 12c0 4.418-4.03 8-9 8a9.863 9.863 0 01-4.255-.949L3 20l1.395-3.72C3.512 15.042 3 13.574 3 12c0-4.418 4.03-8 9-8s9 3.582 9 8z" />
                                    </svg>
                                    <span>{{ q.answers_count }} Jawaban</span>
                                </div>
                                <svg class="w-4 h-4 shrink-0 text-text-muted transition-transform group-hover:translate-x-0.5 group-hover:text-brand-primary-light" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M14 5l7 7m0 0l-7 7m7-7H3" />
                                </svg>
                            </div>
                        </div>
                    </AppCard>
                </Link>
            </div>

            <!-- Empty State: tanpa pertanyaan (UI-02), pencarian nihil, atau filter nihil -->
            <EmptyState
                v-else
                icon="forum"
                :title="emptyState.title"
                :description="emptyState.description"
            >
                <template #action v-if="isFiltering || !isAsking">
                    <AppButton v-if="isFiltering" variant="secondary" size="md" @click="resetFilters">
                        Tampilkan Semua Diskusi
                    </AppButton>
                    <AppButton v-else-if="!isAsking" variant="primary" size="md" @click="isAsking = true">
                        + Ajukan Pertanyaan Pertama
                    </AppButton>
                </template>
            </EmptyState>
        </div>
    </UserLayout>
</template>
