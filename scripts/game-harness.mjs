import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import {
	access, lstat, mkdir, readFile, readdir, realpath, rm, writeFile
} from 'node:fs/promises';
import { dirname, extname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium, expect } from '@playwright/test';

export const RUN_KIND = 'lichtwald-harness/v1';
export const RUN_ID = /^\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}-\d{3}Z$/;
const ROOT = fileURLToPath(new URL('../', import.meta.url));
const OUTPUT = join(ROOT, 'test-results', 'lichtwald-harness');
const BUILD = join(ROOT, 'game', '.export', 'playtest');
const NPC_PATTERNS = ['0000', '1111', '0011', '1100', '0101', '1010', '0110', '1001'];
let deadline = Infinity;
const traces = new WeakMap();

export function timestamp(date = new Date()) {
	return date.toISOString().replace(/[:.]/g, '-');
}

export async function createRun(root = OUTPUT, date = new Date()) {
	for (const path of [dirname(root), root]) {
		try {
			if ((await lstat(path)).isSymbolicLink()) throw new Error('Evidence directories must not be symlinks.');
		} catch (error) { if (error.code !== 'ENOENT') throw error; }
	}
	await mkdir(root, { recursive: true });
	if ((await lstat(root)).isSymbolicLink()) throw new Error('Screenshot root must not be a symlink.');
	const runId = timestamp(date);
	const path = join(root, runId);
	await mkdir(path);
	await writeFile(join(path, 'run.json'), JSON.stringify({
		kind: RUN_KIND, runId, status: 'running', startedAt: date.toISOString()
	}, null, 2));
	return { runId, path };
}

export async function validateRun(root, runId) {
	if (!RUN_ID.test(runId)) throw new Error('Invalid timestamped run ID.');
	const path = join(root, runId);
	const stat = await lstat(path);
	if (!stat.isDirectory() || stat.isSymbolicLink()) throw new Error('Run must be a regular directory.');
	const canonicalRoot = await realpath(root);
	if (await realpath(path) !== join(canonicalRoot, runId)) throw new Error('Run escapes the evidence root.');
	const marker = JSON.parse(await readFile(join(path, 'run.json'), 'utf8'));
	if (marker.kind !== RUN_KIND || marker.runId !== runId) throw new Error('Run marker does not match.');
	if (!['passed', 'failed'].includes(marker.status)) throw new Error('Refusing to delete an active or unfinished run.');
	return path;
}

export async function cleanRuns(root, selector) {
	if ((await lstat(dirname(root))).isSymbolicLink()) throw new Error('Evidence parent must not be a symlink.');
	if ((await lstat(root)).isSymbolicLink()) throw new Error('Evidence root must not be a symlink.');
	const entries = await readdir(root);
	const runs = entries.filter(name => RUN_ID.test(name)).sort();
	const selected = selector === 'all' ? runs
		: selector === 'latest' ? runs.slice(-1) : [selector];
	if (!selected.length) throw new Error('No matching evidence run exists.');
	const paths = await Promise.all(selected.map(id => validateRun(root, id)));
	for (const path of paths) await rm(path, { recursive: true });
	return selected;
}

export function evidenceCasePath(root, id) {
	if (!/^[a-z0-9][a-z0-9_-]{0,219}$/.test(id)) throw new Error('Unsafe evidence case ID.');
	return join(root, id);
}

export function compareReports(current, baseline) {
	if (baseline.status !== 'passed') throw new Error('Comparison baseline must be a passed run.');
	if (!Array.isArray(baseline.cases) || !baseline.build || !baseline.matrix ||
		typeof baseline.durationMs !== 'number') throw new Error('Invalid comparison baseline report.');
	const prior = new Map(baseline.cases.map(item => [item.id, item]));
	const sameProfile = current.cases.length === baseline.cases.length &&
		current.cases.every(item => prior.has(item.id));
	return {
		baseline: baseline.runId, sameProfile,
		timingComparable: sameProfile && current.build.cached === baseline.build.cached,
		durationDeltaMs: current.durationMs - baseline.durationMs,
		exhaustiveCasesDelta: current.matrix.caseCount - baseline.matrix.caseCount,
		changedOutcomes: current.cases.filter(item => prior.has(item.id) && prior.get(item.id).outcome !== item.outcome)
			.map(item => ({ id: item.id, before: prior.get(item.id).outcome, after: item.outcome })),
		screenshotPairs: current.cases.filter(item => prior.has(item.id) && item.id.startsWith('npc-'))
			.map(item => ({ id: item.id, current: `${current.runId}/${item.id}/outcome.png`,
				baseline: `${baseline.runId}/${item.id}/outcome.png` }))
	};
}

export function selectCases(matrix, full = false) {
	const cases = matrix.cases;
	if (full) {
		const traces = new Map();
		for (const item of cases) {
			const key = [item.firstChoice, item.secondChoice, item.outcome].join('|');
			if (!traces.has(key)) traces.set(key, item);
		}
		return [...traces.values()].map((item, index) => cases.find(candidate =>
			candidate.firstChoice === item.firstChoice && candidate.secondChoice === item.secondChoice &&
			candidate.outcome === item.outcome && candidate.id.startsWith(`npc-${NPC_PATTERNS[index % 8]}__`)
		));
	}
	const combinations = new Map();
	for (const item of cases) {
		const first = item.firstChoice.replace(/^build_/, '');
		const second = item.secondChoice?.replace(/^add_/, '');
		const set = [first, ...(second && second !== 'finish' ? [second] : [])].sort();
		const key = set.join('+');
		const preferred = set.includes('barrierefrei') && set.length > 1 ? 'good'
			: !set.includes('barrierefrei') && set.some(id => ['rutsche', 'fussball'].includes(id)) ? 'middle'
			: 'weak';
		if (item.outcome === preferred && !combinations.has(key)) combinations.set(key, item);
	}
	return [...combinations.values()].map((item, index) => cases.find(candidate =>
		candidate.firstChoice === item.firstChoice && candidate.secondChoice === item.secondChoice &&
		candidate.outcome === item.outcome && candidate.id.startsWith(`npc-${NPC_PATTERNS[index % 8]}__`)
	));
}

async function command(program, args, log, timeout = 45000) {
	return await new Promise((resolveCommand, reject) => {
		const child = spawn(program, args, { cwd: ROOT, stdio: ['ignore', 'pipe', 'pipe'] });
		let text = '';
		let expired = false;
		const append = bytes => { text += bytes.toString(); };
		child.stdout.on('data', append);
		child.stderr.on('data', append);
		const timer = setTimeout(() => {
			expired = true;
			child.kill('SIGTERM');
			setTimeout(() => child.kill('SIGKILL'), 2000).unref();
		}, Math.max(1, Math.min(timeout, deadline - performance.now())));
		child.on('error', error => { clearTimeout(timer); reject(error); });
		child.on('close', async code => {
			clearTimeout(timer);
			try {
				if (log) await writeFile(log, text);
				if (expired || code !== 0 || /SCRIPT ERROR|Failed to load script|Parse Error/.test(text)) {
					throw new Error(`${program} ${args.join(' ')} failed${expired ? ' (timeout)' : ''}.\n${text.slice(-8000)}`);
				}
				resolveCommand(text.trim());
			} catch (error) { reject(error); }
		});
	});
}

async function fingerprint() {
	const hash = createHash('sha256');
	async function walk(folder) {
		for (const entry of (await readdir(folder, { withFileTypes: true })).sort((a, b) => a.name.localeCompare(b.name))) {
			if (entry.name.startsWith('.') || entry.name === 'docs') continue;
			const path = join(folder, entry.name);
			if (entry.isSymbolicLink()) throw new Error(`Unexpected symlink in game sources: ${path}`);
			if (entry.isDirectory()) await walk(path);
			else { hash.update(relative(ROOT, path)); hash.update(await readFile(path)); }
		}
	}
	await walk(join(ROOT, 'game'));
	return hash.digest('hex');
}

async function build(run, rebuild) {
	await mkdir(BUILD, { recursive: true });
	const key = await fingerprint();
	const metadata = join(BUILD, 'build.json');
	let cached = false;
	try {
		const prior = JSON.parse(await readFile(metadata, 'utf8'));
		if (prior.fingerprint === key && !rebuild) {
			await access(join(BUILD, 'harness', 'index.html'));
			await access(join(BUILD, 'production', 'index.html'));
			cached = true;
		}
	} catch (error) {
		if (error.code !== 'ENOENT') throw error;
	}
	if (!cached) {
		await command('godot', ['--headless', '--path', 'game', '--import'], join(run.path, 'import.log'));
		for (const [preset, folder] of [['Lichtwald Harness', 'harness'], ['The Best Game Ever', 'production']]) {
			const output = join(BUILD, folder);
			await mkdir(output, { recursive: true });
			await command('godot', ['--headless', '--path', 'game', '--export-release', preset, join(output, 'index.html')],
				join(run.path, `${folder}-export.log`));
		}
		await writeFile(metadata, JSON.stringify({ fingerprint: await fingerprint(), builtAt: new Date().toISOString() }));
	}
	return { cached, fingerprint: await fingerprint() };
}

async function serve() {
	const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json' };
	const server = createServer(async (request, response) => {
		try {
			const pathname = decodeURIComponent(new URL(request.url, 'http://127.0.0.1').pathname);
			const path = resolve(BUILD, `.${pathname}`);
			if (!path.startsWith(BUILD + sep)) { response.writeHead(403).end(); return; }
			if (!(await realpath(path)).startsWith((await realpath(BUILD)) + sep)) {
				response.writeHead(403).end(); return;
			}
			const file = await readFile(path);
			response.writeHead(200, { 'Content-Type': types[extname(path)] ?? 'application/octet-stream', 'Cache-Control': 'no-store' });
			response.end(file);
		} catch (error) {
			if (error.code === 'ENOENT') response.writeHead(404).end('Not found');
			else { console.error(error); response.writeHead(500).end('Local harness server error'); }
		}
	});
	await new Promise((resolveServer, reject) => {
		server.once('error', reject);
		server.listen(0, '127.0.0.1', resolveServer);
	});
	return { server, origin: `http://127.0.0.1:${server.address().port}` };
}

async function snapshot(page) {
	return await page.evaluate(() => {
		const api = window.__lichtwaldHarness;
		return api?.ready ? api.snapshot() : null;
	});
}

async function ready(page) {
	await expect.poll(async () => (await snapshot(page))?.runtime.currentNodeId, { timeout: 10000, intervals: [20, 40, 80] }).toBeTruthy();
	return await snapshot(page);
}

async function reset(page) {
	const before = await ready(page);
	const result = await page.evaluate(() => window.__lichtwaldHarness.reset('de'));
	assert.equal(result.ok, true, result.error);
	await expect.poll(async () => {
		const state = await snapshot(page);
		return state !== null && state.epoch !== before.epoch;
	}, { timeout: 10000, intervals: [20, 40, 80] }).toBe(true);
	const state = await ready(page);
	assert.equal(state.runtime.currentNodeId, 'opening');
	assert.equal(state.resources.lichttropfen, 120);
	assert.equal(state.resources.holz, 0);
	assert.equal(state.resources.stein, 0);
	assert.equal(state.resources.freundschaft, 0);
	assert.equal(state.resources.mut_sterne, 0);
	assert.equal(state.runtime.processedChoiceInputs.length, 0);
	assert.equal(state.saveName, 'lichtwald-playtest.json');
	traces.set(page, []);
	return state;
}

const stateKey = state => JSON.stringify([state.runtime, state.inventory, state.relationships, state.flags]);

export function isClickableRect(rect, viewport) {
	return !!rect && rect.width > 0 && rect.height >= 56 &&
		rect.x >= 0 && rect.y >= 0 &&
		rect.x + rect.width <= viewport.width && rect.y + rect.height <= viewport.height;
}

async function click(page, id, changes = true) {
	const started = performance.now();
	const { before, focused } = await page.evaluate(async id => {
		const api = window.__lichtwaldHarness;
		const before = api.snapshot();
		const button = before.buttons.find(item => item.id === id);
		if (!button || button.disabled) throw new Error(`UI button missing or disabled: ${id}`);
		const result = api.focus(id);
		if (!result.ok) throw new Error(result.error);
		const limit = performance.now() + 3000;
		let previous;
		while (performance.now() < limit) {
			await new Promise(resolveFrame => requestAnimationFrame(resolveFrame));
			const state = api.snapshot();
			const focused = state.buttons.find(item => item.id === id);
			const rect = focused?.rect;
			const stable = rect && JSON.stringify(rect) === JSON.stringify(previous);
			previous = rect;
			if (stable && rect.width > 0 && rect.height >= 56 && rect.x >= 0 && rect.y >= 0 &&
				rect.x + rect.width <= state.viewport.width && rect.y + rect.height <= state.viewport.height) {
				return { before, focused };
			}
		}
		throw new Error(`UI button layout did not stabilize inside the viewport: ${id}`);
	}, id);
	assert.ok(isClickableRect(focused.rect, before.viewport), `Invalid click target: ${id}`);
	await page.mouse.click(focused.rect.x + focused.rect.width / 2, focused.rect.y + focused.rect.height / 2, { delay: 30 });
	let after;
	if (changes) {
		after = await page.evaluate(async beforeKey => {
			const limit = performance.now() + 3000;
			while (performance.now() < limit) {
				const state = window.__lichtwaldHarness.snapshot();
				const key = JSON.stringify([state.runtime, state.inventory, state.relationships, state.flags]);
				if (key !== beforeKey) return state;
				await new Promise(resolveFrame => requestAnimationFrame(resolveFrame));
			}
			throw new Error('Real UI input did not change game state.');
		}, stateKey(before));
	} else {
		await page.evaluate(() => new Promise(resolveFrame => requestAnimationFrame(() => requestAnimationFrame(resolveFrame))));
		after = await snapshot(page);
	}
	traces.get(page)?.push({ button: id, from: before.runtime.currentNodeId,
		to: after.runtime.currentNodeId, dialogue: after.runtime.currentDialogueNodeId,
		resources: after.resources, durationMs: Math.round(performance.now() - started) });
	return after;
}

async function toDecision(page, choices) {
	let state = await snapshot(page);
	for (let count = 0; state.runtime.currentNodeId !== 'first_choice' && count < 18; count++) {
		const pending = state.runtime.pendingInput;
		const id = pending.kind === 'conversationChoice'
			? 'conversation-choice-' + (choices[pending.conversationId] ??
				(pending.conversationId === 'hannah_listening' ? 'weiter' : 'listen'))
			: 'story-continue';
		state = await click(page, id);
	}
	assert.equal(state.runtime.currentNodeId, 'first_choice');
	return state;
}

async function persistAndReload(page) {
	const before = await snapshot(page);
	await click(page, 'SaveGame', false);
	await expect.poll(async () => await page.evaluate(async expected => {
		const db = await new Promise((resolveDb, reject) => {
			const request = indexedDB.open('/userfs');
			request.onsuccess = () => resolveDb(request.result);
			request.onerror = () => reject(request.error);
		});
		const entries = await new Promise((resolveEntries, reject) => {
			const request = db.transaction('FILE_DATA').objectStore('FILE_DATA').getAll();
			request.onsuccess = () => resolveEntries(request.result);
			request.onerror = () => reject(request.error);
		});
		db.close();
		for (const entry of entries) {
			if (!entry.contents?.length) continue;
			const text = new TextDecoder().decode(entry.contents);
			if (!text.startsWith('{')) continue;
			const save = JSON.parse(text.split('$$$')[0]);
			if (save.metadata?.save_file_name !== 'lichtwald-playtest') continue;
			return save.story_state?.story.runtime.currentNodeId === expected.runtime.currentNodeId &&
				Object.entries(expected.resources).every(([id, amount]) => save.resources[id] === amount);
		}
		return false;
	}, before), { timeout: 5000, intervals: [50, 100, 250] }).toBe(true);
	await page.reload();
	const resumed = await ready(page);
	assert.deepEqual(resumed.resources, before.resources);
	assert.deepEqual(resumed.relationships, before.relationships);
	assert.equal(resumed.runtime.currentNodeId, before.runtime.currentNodeId);
	return resumed;
}

async function capture(page, folder, name) {
	await page.screenshot({ path: join(folder, `${name}.png`) });
	await writeFile(join(folder, `${name}.json`), JSON.stringify(await snapshot(page), null, 2));
}

async function play(page, scenario, folder, reload) {
	await reset(page);
	await toDecision(page, scenario.npcChoices);
	let state = await click(page, 'story-choice-' + scenario.firstChoice);
	if (scenario.firstChoice !== 'later') {
		assert.equal(state.runtime.currentNodeId, 'second_choice');
		state = await click(page, 'story-choice-' + scenario.secondChoice);
		assert.equal(state.runtime.currentNodeId, 'check_outcome');
		state = await click(page, 'story-choice-' + scenario.outcome);
	}
	assert.equal(state.runtime.currentNodeId, scenario.outcome);
	assert.equal(state.resources.lichttropfen, scenario.expectedLight);
	assert.equal(state.resources.mut_sterne, scenario.outcome === 'good' ? 15 : 0);
	assert.equal(state.resources.freundschaft, scenario.outcome === 'good' ? 20 : 0);
	for (const [conversation, choice] of Object.entries(scenario.npcChoices)) {
		assert.equal(state.relationships[conversation.replace(/_wishes$/, '')], choice === 'listen' ? 5 : 0);
	}
	await capture(page, folder, 'outcome');
	if (reload) { await persistAndReload(page); await capture(page, folder, 'resumed'); }
	if (scenario.outcome === 'weak') {
		state = await click(page, 'story-continue');
		assert.equal(state.runtime.currentNodeId, 'first_choice');
	} else {
		for (let count = 0; state.runtime.pendingInput.kind !== 'complete' && count < 6; count++) {
			state = await click(page, state.runtime.pendingInput.kind === 'conversationChoice'
				? 'conversation-choice-stand_firm' : 'story-continue');
		}
		assert.equal(state.runtime.pendingInput.kind, 'complete');
	}
	return { id: scenario.id, status: 'passed', outcome: scenario.outcome, resources: state.resources,
		finalNode: state.runtime.currentNodeId, npcChoices: scenario.npcChoices,
		storyNodes: [...new Set(state.runtime.visits)], steps: traces.get(page) };
}

async function recovery(page, folder) {
	await reset(page);
	await toDecision(page, {});
	for (let attempt = 0; attempt < 3; attempt++) {
		await click(page, 'story-choice-build_rutsche');
		await click(page, 'story-choice-finish');
		await click(page, 'story-choice-weak');
		await click(page, 'story-continue');
	}
	let state = await snapshot(page);
	assert.equal(state.resources.lichttropfen, 0);
	assert.equal(state.buttons.find(button => button.id === 'story-choice-build_rutsche').disabled, true);
	await capture(page, folder, 'blocked');
	for (let count = 0; count < 4; count++) {
		await click(page, 'gather_holz');
		await click(page, 'gather_stein');
		await click(page, 'make_lichttropfen');
	}
	state = await snapshot(page);
	assert.equal(state.resources.lichttropfen, 40);
	assert.equal(state.buttons.find(button => button.id === 'story-choice-build_rutsche').disabled, false);
	await click(page, 'story-choice-build_rutsche');
	await capture(page, folder, 'recovered');
	return { id: 'repeated-choice-and-resource-recovery', status: 'passed', outcome: 'recovery', steps: traces.get(page) };
}

async function repeatedRetry(page, folder) {
	await reset(page);
	await toDecision(page, {});
	for (let count = 0; count < 2; count++) {
		await click(page, 'story-choice-later');
		await click(page, 'story-continue');
	}
	const state = await snapshot(page);
	assert.equal(state.resources.lichttropfen, 120);
	assert.equal(state.runtime.processedChoiceInputs.length, 2);
	await capture(page, folder, 'retry');
	return { id: 'same-later-choice-after-retry', status: 'passed', outcome: 'retry', steps: traces.get(page) };
}

async function main(args) {
	args = args.filter(arg => arg !== '--');
	if (args.includes('--help')) {
		console.log('pnpm game:harness [--full] [--case ID] [--rebuild] [--compare TIMESTAMP] [--budget-seconds N]\n' +
			'pnpm game:harness:clean -- --latest | --all | --run TIMESTAMP\n' +
			'Every scenario resets an isolated browser save. Results are timestamped under test-results/lichtwald-harness/.');
		return;
	}
	if (args[0] === 'clean') {
		const options = args.slice(1);
		const selector = options.length === 1 && options[0] === '--all' ? 'all'
			: options.length === 1 && options[0] === '--latest' ? 'latest'
			: options.length === 2 && options[0] === '--run' ? options[1] : null;
		if (!selector) throw new Error('Choose exactly one of --latest, --all or --run TIMESTAMP.');
		console.log('Removed runs:', (await cleanRuns(OUTPUT, selector)).join(', '));
		return;
	}
	const flags = new Set(['--full', '--case', '--rebuild', '--compare', '--budget-seconds']);
	for (let index = 0; index < args.length; index++) {
		if (!flags.has(args[index])) throw new Error(`Unknown option: ${args[index]}`);
		if (['--case', '--compare', '--budget-seconds'].includes(args[index])) {
			const value = args[++index];
			if (!value || value.startsWith('--')) throw new Error('Option requires a value.');
		}
	}
	const budget = args.includes('--budget-seconds') ? Number(args[args.indexOf('--budget-seconds') + 1]) : 120;
	if (!Number.isFinite(budget) || budget < 10 || budget > 600) throw new Error('Budget must be between 10 and 600 seconds.');
	const run = await createRun();
	const started = performance.now();
	deadline = started + budget * 1000;
	const report = { kind: RUN_KIND, runId: run.runId, status: 'running',
		profile: args.includes('--case') ? 'single-case' : args.includes('--full') ? 'full' : 'quick',
		budgetSeconds: budget, locale: 'de', cases: [], failures: [] };
	let baseline;
	let browser, server, context, page;
	let expired = false;
	const timer = setTimeout(() => {
		expired = true;
		if (browser) void browser.close().catch(error => console.error('Budget close failed:', error.message));
	}, budget * 1000);
	try {
		if (args.includes('--compare')) {
			const id = args[args.indexOf('--compare') + 1];
			const path = await validateRun(OUTPUT, id);
			baseline = JSON.parse(await readFile(join(path, 'report.json'), 'utf8'));
			if (baseline.status !== 'passed') throw new Error('Comparison baseline must be passed.');
		}
		report.commit = await command('git', ['rev-parse', 'HEAD']);
		report.dirty = !!await command('git', ['status', '--porcelain', '--untracked-files=no']);
		report.build = await build(run, args.includes('--rebuild'));
		await command('godot', ['--headless', '--path', 'game', '--script', 'res://tests/test_story_matrix.gd',
			'--', '--report', join(run.path, 'matrix.json')], join(run.path, 'matrix.log'));
		const matrix = JSON.parse(await readFile(join(run.path, 'matrix.json'), 'utf8'));
		assert.equal(matrix.status, 'passed');
		assert.equal(matrix.caseCount, 496);
		assert.deepEqual(matrix.outcomeCounts, { good: 96, middle: 128, weak: 272 });
		assert.ok(Object.values(matrix.coverageGaps).every(gaps => gaps.length === 0), 'Exhaustive coverage has gaps.');
		report.matrix = { caseCount: matrix.caseCount, outcomeCounts: matrix.outcomeCounts,
			coverage: matrix.coverage, durationMs: matrix.durationMs };
		let scenarios = selectCases(matrix, args.includes('--full'));
		if (args.includes('--case')) {
			const id = args[args.indexOf('--case') + 1];
			scenarios = matrix.cases.filter(item => item.id === id);
			if (!scenarios.length) throw new Error(`Unknown matrix case: ${id}`);
		}
		assert.ok(scenarios.every(Boolean), 'Every selected combination must exist in the exhaustive matrix.');
		for (const scenario of scenarios) evidenceCasePath(run.path, scenario.id);
		const serving = await serve();
		server = serving.server;
		browser = await chromium.launch({ headless: true });
		context = await browser.newContext({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1 });
		page = await context.newPage();
		const errors = [];
		let productionStarted = false;
		let phase = 'production';
		page.on('console', message => {
			if (message.type() === 'error') errors.push({ phase, message: message.text(), timeMs: Math.round(performance.now() - started) });
			if (message.text().includes("RuleBridge: loaded package 'lichtwald'")) productionStarted = true;
		});
		page.on('pageerror', error => errors.push({ phase, message: error.message }));
		report.consoleErrors = errors;
		await page.goto(serving.origin + '/production/index.html?load=last');
		await expect.poll(() => productionStarted, { timeout: 10000 }).toBe(true);
		await page.evaluate(() => new Promise(resolveFrame => requestAnimationFrame(() => requestAnimationFrame(resolveFrame))));
		assert.equal(await page.evaluate(() => window.__lichtwaldHarness), undefined, 'Production must not expose reset/inspection hooks.');
		await page.goto(serving.origin + '/harness/index.html?load=last');
		phase = 'harness-start';
		await ready(page);
		const reloaded = new Set();
		for (const scenario of scenarios) {
			phase = scenario.id;
			if (expired) throw new Error('Harness budget exceeded.');
			const folder = evidenceCasePath(run.path, scenario.id);
			await mkdir(folder);
			const caseStarted = performance.now();
			try {
				const result = await play(page, scenario, folder, !reloaded.has(scenario.outcome));
				reloaded.add(scenario.outcome);
				report.cases.push({ ...result, durationMs: Math.round(performance.now() - caseStarted) });
				console.log(`  ${scenario.outcome}: ${scenario.id}`);
			} catch (error) {
				await capture(page, folder, 'failure');
				throw new Error(`${scenario.id}: ${error.message}`, { cause: error });
			}
		}
		if (!args.includes('--case')) {
			for (const [id, action] of [['retry', repeatedRetry], ['recovery', recovery]]) {
				phase = id;
				const folder = join(run.path, id);
				await mkdir(folder);
				try { report.cases.push(await action(page, folder)); }
				catch (error) {
					await capture(page, folder, 'failure');
					throw new Error(`${id}: ${error.message}`, { cause: error });
				}
			}
			const folder = join(run.path, 'mobile');
			phase = 'mobile';
			await mkdir(folder);
			try {
				await page.setViewportSize({ width: 390, height: 844 });
				await play(page, scenarios.find(item => item.outcome === 'good'), folder, false);
				assert.equal((await snapshot(page)).viewport.width, 390);
				for (const button of (await snapshot(page)).buttons.filter(item => item.visible)) {
					assert.ok(button.rect.height >= 56, `${button.id}: touch target below 56px`);
				}
			} catch (error) {
				await capture(page, folder, 'failure');
				throw new Error(`mobile: ${error.message}`, { cause: error });
			}
			report.cases.push({ id: 'mobile-good-outcome', status: 'passed', outcome: 'good' });
		}
		assert.deepEqual(errors, [], 'The harness export must not produce runtime errors.');
		report.status = 'passed';
		report.consoleErrors = errors;
		console.log(`PASS: ${matrix.caseCount} exhaustive paths; ${report.cases.length} real UI cases.`);
	} catch (error) {
		report.status = 'failed';
		report.failures.push(expired ? `Budget exceeded (${budget}s): ${error.message}` : error.stack);
		process.exitCode = 1;
		console.error(report.failures.at(-1));
	} finally {
		clearTimeout(timer);
		deadline = Infinity;
		for (const close of [
			() => context?.close(),
			() => browser?.close(),
			() => server && new Promise((resolveServer, reject) => server.close(error => error ? reject(error) : resolveServer()))
		]) {
			try { await close(); }
			catch (error) {
				report.status = 'failed';
				report.failures.push(`Cleanup failed: ${error.message}`);
				console.error(report.failures.at(-1));
				process.exitCode = 1;
			}
		}
		report.durationMs = Math.round(performance.now() - started);
		if (report.status === 'passed' && report.consoleErrors?.length) {
			report.status = 'failed';
			report.failures.push('Runtime errors occurred during browser cleanup.');
			process.exitCode = 1;
		}
		if (baseline && report.status === 'passed') report.comparison = compareReports(report, baseline);
		await writeFile(join(run.path, 'report.json'), JSON.stringify(report, null, 2));
		await writeFile(join(run.path, 'run.json'), JSON.stringify({
			kind: RUN_KIND, runId: run.runId, status: report.status, finishedAt: new Date().toISOString()
		}, null, 2));
		console.log(`Evidence: ${run.path} (${report.durationMs}ms)`);
	}
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	await main(process.argv.slice(2)).catch(error => { console.error(error); process.exitCode = 1; });
}
