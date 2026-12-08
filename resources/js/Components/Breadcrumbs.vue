<script setup lang="ts">
import { computed } from 'vue';
import { Link } from '@inertiajs/vue3';

export interface BreadcrumbItem {
    label: string;
    href?: string;
}

const props = defineProps<{ items: BreadcrumbItem[] }>();

// Judul (halaman aktif & induk langsungnya) bisa sangat panjang di forum, jadi
// dua bagian itu dipotong dengan elipsis; bagian di tengah cukup satu baris.
const crumbs = computed(() => {
    const last = props.items.length - 1;

    return props.items.map((item, index) => ({
        ...item,
        current: index === last,
        truncate: index === 0 ? 'w-4' : index >= last - 1 ? 'max-w-[45%]' : 'max-w-[16ch]',
    }));
});

const hiddenCount = computed(() => Math.max(props.items.length - 2, 0));
</script>

<template>
    <nav
        aria-label="Breadcrumb"
        class="w-fit max-w-full min-w-0 rounded-lg border border-border bg-surface-card px-2.5 py-1 text-xs sm:text-sm font-medium"
    >
        <!-- Layar sempit: ringkas jadi "… › induk › halaman" agar trail panjang tidak meluber -->
        <ol class="flex min-w-0 items-center gap-1 sm:hidden">
            <li v-if="items.length > 2" class="flex shrink-0 items-center gap-1">
                <Link
                    :href="items[0].href ?? '/'"
                    class="inline-flex min-h-9 items-center rounded-md px-1.5 text-text-muted transition-colors hover:bg-surface-high hover:text-brand-primary-light focus:outline-none focus-visible:ring-2 focus-visible:ring-brand-primary/50"
                    :aria-label="`${items[0].label}, ${hiddenCount} tingkat sebelumnya disembunyikan`"
                >
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="m2.25 12 8.954-8.955c.44-.439 1.152-.439 1.591 0L21.75 12M4.5 9.75v10.125c0 .621.504 1.125 1.125 1.125H9.75v-4.875c0-.621.504-1.125 1.125-1.125h2.25c.621 0 1.125.504 1.125 1.125V21h4.125c.621 0 1.125-.504 1.125-1.125V9.75M8.25 21h8.25" />
                    </svg>
                </Link>
                <span class="font-mono text-text-dim select-none" aria-hidden="true">›</span>
            </li>

            <li v-if="items.length > 1" class="flex min-w-0 items-center gap-1">
                <Link
                    :href="items[items.length - 2].href ?? items[0].href ?? '/'"
                    class="block max-w-[45%] truncate rounded-md px-1.5 py-1 text-text-muted transition-colors hover:bg-surface-high hover:text-brand-primary-light focus:outline-none focus-visible:ring-2 focus-visible:ring-brand-primary/50"
                >
                    {{ items[items.length - 2].label }}
                </Link>
                <span class="font-mono text-text-dim select-none" aria-hidden="true">›</span>
            </li>

            <li class="flex min-w-0 items-center gap-1.5 px-1.5 py-1 text-ink font-semibold" aria-current="page">
                <span class="w-2 h-2 shrink-0 rounded-full bg-brand-primary"></span>
                <span class="truncate">{{ items[items.length - 1].label }}</span>
            </li>
        </ol>

        <!-- Layar lebar: trail lengkap, tiap bagian dibatasi agar tetap satu baris -->
        <ol class="hidden sm:flex min-w-0 items-center gap-1">
            <template v-for="(crumb, index) in crumbs" :key="`${index}-${crumb.label}`">
                <li v-if="index > 0" class="shrink-0 font-mono text-text-dim select-none" aria-hidden="true">/</li>

                <li
                    v-if="crumb.current"
                    class="flex min-w-0 items-center gap-1.5 px-1.5 py-1 text-ink font-semibold"
                    aria-current="page"
                >
                    <span class="w-2 h-2 shrink-0 rounded-full bg-brand-primary"></span>
                    <span class="truncate">{{ crumb.label }}</span>
                </li>

                <li v-else-if="crumb.href" class="flex min-w-0 items-center gap-1.5">
                    <Link
                        :href="crumb.href"
                        class="flex min-w-0 items-center gap-1.5 rounded-md px-1.5 py-1 text-text-muted transition-colors hover:bg-surface-high hover:text-brand-primary-light focus:outline-none focus-visible:ring-2 focus-visible:ring-brand-primary/50"
                    >
                        <svg v-if="index === 0" class="w-4 h-4 shrink-0 -translate-y-px" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.75" d="m2.25 12 8.954-8.955c.44-.439 1.152-.439 1.591 0L21.75 12M4.5 9.75v10.125c0 .621.504 1.125 1.125 1.125H9.75v-4.875c0-.621.504-1.125 1.125-1.125h2.25c.621 0 1.125.504 1.125 1.125V21h4.125c.621 0 1.125-.504 1.125-1.125V9.75M8.25 21h8.25" />
                        </svg>
                        <span class="truncate" :class="crumb.truncate">{{ crumb.label }}</span>
                    </Link>
                </li>

                <li v-else class="min-w-0 px-1.5 py-1 text-text-muted">
                    <span class="block truncate" :class="crumb.truncate">{{ crumb.label }}</span>
                </li>
            </template>
        </ol>
    </nav>
</template>
