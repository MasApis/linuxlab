<script setup lang="ts">
import { onMounted, onUnmounted, ref } from 'vue';

const dark = ref(false);
let systemTheme: MediaQueryList | undefined;
let hasPreference = false;

function syncSystemTheme(event: MediaQueryListEvent) {
    if (!hasPreference) {
        dark.value = event.matches;
        document.documentElement.classList.toggle('dark', dark.value);
    }
}

onMounted(() => {
    dark.value = document.documentElement.classList.contains('dark');
    try {
        const theme = localStorage.getItem('theme');
        hasPreference = theme === 'light' || theme === 'dark';
    } catch {
        // Sakelar masih dapat dipakai ketika penyimpanan browser diblokir.
    }
    systemTheme = window.matchMedia('(prefers-color-scheme: dark)');
    systemTheme.addEventListener('change', syncSystemTheme);
});

onUnmounted(() => systemTheme?.removeEventListener('change', syncSystemTheme));

function toggleTheme() {
    dark.value = !dark.value;
    hasPreference = true;
    document.documentElement.classList.toggle('dark', dark.value);
    try {
        localStorage.setItem('theme', dark.value ? 'dark' : 'light');
    } catch {
        // Terapkan tema pada halaman saat ini.
    }
}
</script>

<template>
    <button
        type="button"
        class="inline-flex min-h-11 min-w-11 shrink-0 items-center justify-center gap-2 rounded-button px-2.5 text-xs font-bold text-text-secondary hover:bg-surface-high hover:text-text-primary focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-brand-primary"
        :aria-label="dark ? 'Aktifkan mode terang' : 'Aktifkan mode gelap'"
        @click="toggleTheme"
    >
        <svg v-if="dark" class="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true">
            <circle cx="12" cy="12" r="4" />
            <path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19m0-14-1.5 1.5m-11 11L5 19" />
        </svg>
        <svg v-else class="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round" aria-hidden="true">
            <path d="M20.9 13.3A9 9 0 0 1 10.7 3.1a9 9 0 1 0 10.2 10.2Z" />
        </svg>
    </button>
</template>
