import { fireEvent, render, screen } from '@testing-library/svelte';
import { afterEach, describe, expect, it } from 'vitest';
import Page from '../src/routes/+page.svelte';
import Header from '../src/lib/components/Header.svelte';
import Blog from '../src/routes/blog/+page.svelte';
import { getAllPosts } from '../src/lib/blog';
import { page } from './mocks/state';

afterEach(() => {
	page.url = new URL('http://localhost/');
});

describe('landing page smoke', () => {
	it('renders the Lichtwald hero + CTA to the game', () => {
		render(Page);
		expect(screen.getByRole('heading', { name: /Entdeck den Lichtwald/i })).toBeInTheDocument();
		const heroCta = screen
			.getAllByRole('link', { name: /Spiel jetzt/i })
			.find((el) => el.className.includes('glow-gold'));
		expect(heroCta).toBeDefined();
		expect(heroCta).toHaveAttribute('href', '/spiel/mission-01/');
	});

	it('hero CTA has a ≥56px touch target', () => {
		render(Page);
		const heroCta = screen
			.getAllByRole('link', { name: /Spiel jetzt/i })
			.find((el) => el.className.includes('glow-gold'));
		expect(heroCta).toBeDefined();
		expect(heroCta!.className).toContain('touch-target');
	});

	it('opens and closes mobile navigation with an accessible toggle', async () => {
		render(Header);
		const toggle = screen.getByRole('button', { name: 'Menü' });
		expect(toggle).toHaveAttribute('aria-expanded', 'false');
		await fireEvent.click(toggle);
		expect(toggle).toHaveAttribute('aria-expanded', 'true');
		expect(screen.getByRole('button', { name: 'Schließen' })).toBe(toggle);
		await fireEvent.click(screen.getByRole('link', { name: 'Blog' }));
		expect(toggle).toHaveAttribute('aria-expanded', 'false');
	});

	it('marks the active section for nested routes and exposes a skip link', () => {
		page.url = new URL('http://localhost/blog/ein-beitrag/');
		render(Header);
		expect(screen.getByRole('link', { name: 'Blog' })).toHaveAttribute('aria-current', 'page');
		expect(screen.getByRole('link', { name: 'Zum Inhalt' })).toHaveAttribute('href', '#main-content');
	});

	it('renders blog loader data inside the shared navigation shell', () => {
		const posts = getAllPosts();
		render(Blog, { data: { posts }, params: {} });
		expect(screen.getByRole('navigation', { name: 'Hauptnavigation' })).toBeInTheDocument();
		for (const post of posts) {
			expect(screen.getByRole('heading', { name: post.title })).toBeInTheDocument();
		}
	});
});
