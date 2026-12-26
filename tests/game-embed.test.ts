import { render, screen } from '@testing-library/svelte';
import { describe, expect, it } from 'vitest';
import GameEmbed from '../src/lib/components/GameEmbed.svelte';

describe('integrated game embed', () => {
	it('opens the shared world through existing mission links', async () => {
		render(GameEmbed, { mission: 'mission-01' });
		const frame = await screen.findByTitle('Hannahs Lichtwald — Spiel');
		expect(frame).toHaveAttribute('src', '/spiel/engine/index.html?mission=mission-01&load=last');
	});

	it('forwards shared snapshots into the engine rather than losing them outside the iframe', async () => {
		window.history.replaceState({}, '', '/spiel/#z=shared-snapshot');
		render(GameEmbed);
		const frame = await screen.findByTitle('Hannahs Lichtwald — Spiel');
		expect(frame).toHaveAttribute('src', '/spiel/engine/index.html?load=last#z=shared-snapshot');
		window.history.replaceState({}, '', '/');
	});
});
