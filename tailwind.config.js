import defaultTheme from 'tailwindcss/defaultTheme';
import forms from '@tailwindcss/forms';

/** @type {import('tailwindcss').Config} */
export default {
    darkMode: 'class',
    content: [
        './vendor/laravel/framework/src/Illuminate/Pagination/resources/views/*.blade.php',
        './storage/framework/views/*.php',
        './resources/views/**/*.blade.php',
        './resources/js/**/*.vue',
    ],

    theme: {
        extend: {
            fontFamily: {
                sans: ['Nunito', ...defaultTheme.fontFamily.sans],
                display: ['"Baloo 2"', 'Nunito', ...defaultTheme.fontFamily.sans],
                mono: ['JetBrains Mono', ...defaultTheme.fontFamily.mono],
            },
            colors: {
                // Surface hierarchy (Pencil: surface #F7F7F7, raised #FFFFFF)
                surface: {
                    base: 'rgb(var(--surface-base) / <alpha-value>)',
                    card: 'rgb(var(--surface-card) / <alpha-value>)',
                    'card-hover': 'rgb(var(--surface-card-hover) / <alpha-value>)',
                    elevated: 'rgb(var(--surface-elevated) / <alpha-value>)',
                    high: 'rgb(var(--surface-high) / <alpha-value>)',
                    highest: 'rgb(var(--surface-highest) / <alpha-value>)',
                },
                // Borders (Pencil: border #E5E5E5)
                border: {
                    subtle: 'rgb(var(--border-subtle) / <alpha-value>)',
                    DEFAULT: 'rgb(var(--border) / <alpha-value>)',
                    // Batas field formulir: wajib >= 3:1 terhadap latar (WCAG 1.4.11).
                    input: 'rgb(var(--border-input) / <alpha-value>)',
                    focus: 'rgb(var(--border-focus) / <alpha-value>)',
                },
                // Brand and semantic colors (Pencil Duolingo palette)
                brand: {
                    primary: {
                        DEFAULT: '#2f6e00',
                        hover: '#46a302',
                        light: 'rgb(var(--brand-primary-light) / <alpha-value>)',
                        dark: '#46a302',
                    },
                    secondary: {
                        DEFAULT: '#ff9600',
                        hover: '#e08600',
                        light: 'rgb(var(--brand-secondary-light) / <alpha-value>)',
                        dark: '#e08600',
                    },
                    tertiary: {
                        DEFAULT: '#1cb0f6',
                        hover: '#1899d6',
                        light: 'rgb(var(--brand-tertiary-light) / <alpha-value>)',
                        dark: '#1899d6',
                    },
                    danger: {
                        DEFAULT: '#ff4b4b',
                        hover: '#ea2b2b',
                        light: 'rgb(var(--brand-danger-light) / <alpha-value>)',
                        dark: '#c42b2b',
                    },
                },
                // Text hierarchy (Pencil: #4B4B4B / #6B6B6B / #767676, headlines ink #100F3E)
                text: {
                    primary: 'rgb(var(--text-primary) / <alpha-value>)',
                    secondary: 'rgb(var(--text-secondary) / <alpha-value>)',
                    muted: 'rgb(var(--text-muted) / <alpha-value>)',
                    dim: 'rgb(var(--text-dim) / <alpha-value>)',
                },
                'module-green': 'rgb(var(--module-green) / <alpha-value>)',
                'module-blue': 'rgb(var(--module-blue) / <alpha-value>)',
                'module-orange': 'rgb(var(--module-orange) / <alpha-value>)',
                'module-purple': 'rgb(var(--module-purple) / <alpha-value>)',
                'module-purple-text': 'rgb(var(--module-purple-text) / <alpha-value>)',
                'warning-soft': 'rgb(var(--warning-soft) / <alpha-value>)',
                'warning-surface': 'rgb(var(--warning-surface) / <alpha-value>)',
                'warning-hover': 'rgb(var(--warning-hover) / <alpha-value>)',
                'warning-border': 'rgb(var(--warning-border) / <alpha-value>)',
                'warning-border-strong': 'rgb(var(--warning-border-strong) / <alpha-value>)',
                'warning-icon': 'rgb(var(--warning-icon) / <alpha-value>)',
                'warning-link': 'rgb(var(--warning-link) / <alpha-value>)',
                'warning-text': 'rgb(var(--warning-text) / <alpha-value>)',
                'warning-heading': 'rgb(var(--warning-heading) / <alpha-value>)',
                'error-surface': 'rgb(var(--error-surface) / <alpha-value>)',
                'error-border': 'rgb(var(--error-border) / <alpha-value>)',
                'error-text': 'rgb(var(--error-text) / <alpha-value>)',
                'rank-bronze': 'rgb(var(--rank-bronze) / <alpha-value>)',
                'rank-bronze-border': 'rgb(var(--rank-bronze-border) / <alpha-value>)',
                'rank-bronze-text': 'rgb(var(--rank-bronze-text) / <alpha-value>)',
                'accent-purple': 'rgb(var(--accent-purple) / <alpha-value>)',
                'on-color': 'rgb(var(--on-color) / <alpha-value>)',
                'console': 'rgb(var(--console) / <alpha-value>)',
                'console-terminal': 'rgb(var(--console-terminal) / <alpha-value>)',
                'console-prompt': 'rgb(var(--console-prompt) / <alpha-value>)',
                'console-close': 'rgb(var(--console-close) / <alpha-value>)',
                'console-minimize': 'rgb(var(--console-minimize) / <alpha-value>)',
                'console-expand': 'rgb(var(--console-expand) / <alpha-value>)',
                ink: 'rgb(var(--ink) / <alpha-value>)',
            },
            borderRadius: {
                card: '1rem',       // 16px
                button: '1rem',     // 16px
                input: '1rem',      // 16px
                badge: '9999px',
                panel: '1.5rem',    // 24px
            },
        },
    },

    plugins: [forms],
};
