<script setup lang="ts">
import { Link } from '@inertiajs/vue3';

/**
 * Paginasi tabel admin yang seragam.
 * Menerima objek paginator Laravel apa adanya (`data`, `links`, `current_page`, ...).
 */
interface PaginatorLink {
    url: string | null;
    label: string;
    active: boolean;
}

interface Paginator {
    current_page: number;
    last_page: number;
    links: PaginatorLink[];
}

const props = defineProps<{ paginator: Paginator }>();

// Label bawaan Laravel berbahasa Inggris; diterjemahkan agar satu bahasa dengan UI.
const labelFor = (label: string) => {
    const clean = label.replace(/&[a-z]+;/g, '').trim();

    if (clean === 'Previous') return 'Sebelumnya';
    if (clean === 'Next') return 'Berikutnya';

    return clean;
};
</script>

<template>
    <div
        v-if="props.paginator.last_page > 1"
        class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 px-4 py-3 border-t border-border text-xs text-text-muted"
    >
        <span>Halaman {{ props.paginator.current_page }} dari {{ props.paginator.last_page }}</span>

        <nav class="flex items-center gap-1.5 flex-wrap" aria-label="Navigasi halaman">
            <template v-for="(link, i) in props.paginator.links" :key="i">
                <span
                    v-if="!link.url"
                    class="min-w-9 min-h-9 px-2 inline-flex items-center justify-center rounded-button border border-border bg-surface-elevated opacity-40 select-none"
                    aria-hidden="true"
                    v-html="labelFor(link.label)"
                />
                <Link
                    v-else
                    :href="link.url"
                    preserve-state
                    preserve-scroll
                    class="min-w-9 min-h-9 px-2 inline-flex items-center justify-center rounded-button border font-mono transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-brand-primary"
                    :class="link.active
                        ? 'bg-brand-primary text-white border-brand-primary'
                        : 'bg-surface-elevated border-border hover:bg-surface-high'"
                    :aria-label="`Halaman ${labelFor(link.label)}`"
                    :aria-current="link.active ? 'page' : undefined"
                    v-html="labelFor(link.label)"
                />
            </template>
        </nav>
    </div>
</template>
