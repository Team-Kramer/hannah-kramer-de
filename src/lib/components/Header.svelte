<script lang="ts">
	import { de } from '$lib/i18n/de';
	import { page } from '$app/state';
	const t = de;
	let menuOpen = $state(false);
	const items = [
		['/missionen/', t.nav.missionen],
		['/spiel/', t.nav.spiel],
		['/so-funktionierts/', t.nav.soFunktionierts],
		['/ueber/', 'Über das Projekt'],
		['/blog/', t.nav.blog]
	];
	function isActive(href: string): boolean {
		return page.url.pathname === href.slice(0, -1) || page.url.pathname.startsWith(href);
	}
</script>

<a href="#main-content" class="skip-link">Zum Inhalt</a>
<header class="sticky top-0 z-50 glass glass-panel--night frosted-nav">
	<nav class="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-2 px-4 py-3 md:px-6" aria-label="Hauptnavigation">
		<a href="/" class="brand touch-target flex items-center gap-2 text-lg font-extrabold text-on-night">
			<span aria-hidden="true">🏮</span>
			<span>Hannahs Lichtwald</span>
		</a>
		<button type="button" class="menu-toggle touch-target rounded-pill border border-on-night/30 px-4 font-bold text-on-night"
			aria-expanded={menuOpen} aria-controls="site-navigation" onclick={() => menuOpen = !menuOpen}>
			{menuOpen ? 'Schließen' : 'Menü'}
		</button>
		<div id="site-navigation" class="site-navigation" class:site-navigation--open={menuOpen}>
			{#each items as [href, label]}
				<a
					href={href}
					aria-current={isActive(href) ? 'page' : undefined}
					onclick={() => menuOpen = false}
					class="nav-link touch-target inline-flex items-center rounded-pill px-4 text-base font-bold text-on-night/80 transition-colors duration-150 hover:bg-on-night/10 hover:text-on-night"
				>
					{label}
				</a>
			{/each}
		</div>
		<a
			href="/spiel/mission-01/"
			class="play-link touch-target inline-flex items-center rounded-pill bg-accent px-5 py-2.5 text-base font-bold text-on-gold transition-colors duration-150 hover:bg-accent-hover"
		>
			{t.hero.ctaPlay}
		</a>
	</nav>
</header>

<style>
	.skip-link {
		position: fixed;
		top: 8px;
		left: 8px;
		z-index: 100;
		padding: 16px;
		border-radius: var(--radius-card);
		background: var(--color-accent);
		color: var(--color-on-gold);
		transform: translateY(-160%);
	}
	.skip-link:focus { transform: translateY(0); }
	.site-navigation { display: flex; gap: 4px; }
	.menu-toggle { display: none; }
	.nav-link[aria-current='page'] {
		background: var(--color-surface);
		color: var(--color-text);
	}
	@media (max-width: 1100px) {
		.brand { font-size: 1rem; }
		.menu-toggle { display: block; }
		.play-link { margin-left: auto; }
		.site-navigation { display: none; order: 4; width: 100%; flex-wrap: wrap; }
		.site-navigation--open { display: flex; }
	}
	@media (max-width: 420px) {
		.brand { width: calc(100% - 96px); }
		.play-link { width: 100%; justify-content: center; }
	}
</style>
