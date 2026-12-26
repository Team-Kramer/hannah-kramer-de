import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
	// SvelteKit's default base is '' (relative) — correct for the custom domain
	// hannah-kramer.de (apex), not a /repo/ subpath (D2).
	plugins: [sveltekit(), tailwindcss()],
	server: { host: '127.0.0.1', port: 5180, strictPort: true },
	preview: { host: '127.0.0.1', port: 4180, strictPort: true }
});
