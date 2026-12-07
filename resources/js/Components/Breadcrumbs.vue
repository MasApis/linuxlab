<script setup lang="ts">
import { Link } from '@inertiajs/vue3';

export interface BreadcrumbItem {
    label: string;
    href?: string;
}

defineProps<{ items: BreadcrumbItem[] }>();
</script>

<template>
    <nav
        aria-label="Breadcrumb"
        class="flex w-fit max-w-full flex-wrap items-center gap-x-1 gap-y-0.5 rounded-lg border border-border bg-surface-card px-2.5 py-1 text-xs sm:text-sm font-medium"
    >
        <template v-for="(item, index) in items" :key="`${index}-${item.label}`">
            <span v-if="index > 0" class="font-mono text-text-dim select-none" aria-hidden="true">/</span>

            <span
                v-if="index === items.length - 1"
                class="flex max-w-full items-center gap-1.5 px-1.5 py-1 text-ink font-semibold"
                aria-current="page"
            >
                <span class="w-2 h-2 shrink-0 rounded-full bg-brand-primary"></span>
                <span class="min-w-0">{{ item.label }}</span>
            </span>

            <Link
                v-else-if="item.href"
                :href="item.href"
                class="flex max-w-full items-center gap-1.5 rounded-md px-1.5 py-1 text-text-muted transition-colors hover:bg-surface-high hover:text-brand-primary-light focus:outline-none focus-visible:ring-2 focus-visible:ring-brand-primary/50"
            >
                <svg v-if="index === 0" class="w-4 h-4 shrink-0 -translate-y-px" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.75" d="m2.25 12 8.954-8.955c.44-.439 1.152-.439 1.591 0L21.75 12M4.5 9.75v10.125c0 .621.504 1.125 1.125 1.125H9.75v-4.875c0-.621.504-1.125 1.125-1.125h2.25c.621 0 1.125.504 1.125 1.125V21h4.125c.621 0 1.125-.504 1.125-1.125V9.75M8.25 21h8.25" />
                </svg>
                <span class="min-w-0">{{ item.label }}</span>
            </Link>
        </template>
    </nav>
</template>
