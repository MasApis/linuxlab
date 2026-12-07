<script setup lang="ts">
import { ref, watch, nextTick, onBeforeUnmount } from 'vue';
import AppCard from '@/Components/AppCard.vue';
import AppButton from '@/Components/AppButton.vue';

/**
 * Konfirmasi aksi destruktif dengan gaya aplikasi (pengganti window.confirm()).
 * Tombol fokus awal ada di "Batal" agar Enter tidak langsung menghapus data.
 */
interface Props {
    show: boolean;
    title: string;
    message: string;
    confirmLabel?: string;
    cancelLabel?: string;
    processing?: boolean;
}

const props = withDefaults(defineProps<Props>(), {
    confirmLabel: 'Hapus',
    cancelLabel: 'Batal',
    processing: false,
});

const emit = defineEmits<{
    confirm: [];
    cancel: [];
}>();

const cancelRef = ref<HTMLButtonElement | null>(null);

const onKeydown = (e: KeyboardEvent) => {
    if (e.key === 'Escape') emit('cancel');
};

watch(
    () => props.show,
    async (open) => {
        if (open) {
            window.addEventListener('keydown', onKeydown);
            await nextTick();
            cancelRef.value?.focus();
        } else {
            window.removeEventListener('keydown', onKeydown);
        }
    },
    { immediate: true }
);

onBeforeUnmount(() => window.removeEventListener('keydown', onKeydown));
</script>

<template>
    <div
        v-if="props.show"
        class="fixed inset-0 z-50 overflow-y-auto flex items-center justify-center p-4"
        role="alertdialog"
        aria-modal="true"
        aria-labelledby="app-confirm-title"
        aria-describedby="app-confirm-message"
    >
        <div class="fixed inset-0 bg-black/70 backdrop-blur-xs" @click="emit('cancel')" />

        <AppCard class="relative w-full max-w-md">
            <div class="flex items-start gap-3">
                <div class="w-10 h-10 rounded-full bg-brand-danger/10 border border-brand-danger/30 flex items-center justify-center shrink-0">
                    <svg class="w-5 h-5 text-brand-danger-light" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
                    </svg>
                </div>
                <div class="space-y-1">
                    <h3 id="app-confirm-title" class="text-base font-bold text-text-primary">{{ props.title }}</h3>
                    <p id="app-confirm-message" class="text-sm text-text-muted leading-relaxed">{{ props.message }}</p>
                </div>
            </div>

            <div class="flex items-center justify-end gap-3 pt-5 mt-5 border-t border-border">
                <button
                    ref="cancelRef"
                    type="button"
                    class="px-4 py-2 min-h-10 text-xs font-semibold rounded-button bg-surface-elevated text-text-muted hover:text-text-primary border border-border focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-brand-primary"
                    @click="emit('cancel')"
                >
                    {{ props.cancelLabel }}
                </button>
                <AppButton
                    type="button"
                    variant="danger"
                    size="sm"
                    :loading="props.processing"
                    @click="emit('confirm')"
                >
                    {{ props.confirmLabel }}
                </AppButton>
            </div>
        </AppCard>
    </div>
</template>
