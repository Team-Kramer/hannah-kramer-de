import { afterEach, test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, readFile, realpath, rm, symlink, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { cleanRuns, compareReports, createRun, evidenceCasePath, isClickableRect, RUN_KIND, selectCases, timestamp } from '../scripts/game-harness.mjs';

const temporary = [];
async function root() {
	const path = await realpath(await mkdtemp(join(tmpdir(), 'lichtwald-harness-test-')));
	temporary.push(path);
	return join(path, 'lichtwald-harness');
}

afterEach(async () => {
	for (const path of temporary.splice(0)) await rm(path, { recursive: true });
});

async function complete(run) {
	await writeFile(join(run.path, 'run.json'), JSON.stringify({
		kind: RUN_KIND, runId: run.runId, status: 'passed'
	}));
}

test('each evidence run is distinct; cleanup deletes only the selected completed run', async () => {
	const folder = await root();
	const first = await createRun(folder, new Date('2026-12-26T10:00:00.000Z'));
	const second = await createRun(folder, new Date('2026-12-26T10:00:01.000Z'));
	await complete(first);
	await complete(second);
	await writeFile(join(folder, 'unrelated.txt'), 'preserve');
	assert.deepEqual(await cleanRuns(folder, 'latest'), [second.runId]);
	assert.equal(await readFile(join(folder, 'unrelated.txt'), 'utf8'), 'preserve');
	assert.ok(await readFile(join(first.path, 'run.json'), 'utf8'));
	await assert.rejects(readFile(join(second.path, 'run.json')), { code: 'ENOENT' });
});

test('cleanup rejects traversal, active runs, foreign markers and symlinked run directories', async () => {
	const folder = await root();
	const run = await createRun(folder);
	await assert.rejects(cleanRuns(folder, '../'), /Invalid timestamp/);
	await assert.rejects(cleanRuns(folder, run.runId), /active or unfinished/);
	await writeFile(join(run.path, 'run.json'), JSON.stringify({ kind: 'other', runId: run.runId, status: 'passed' }));
	await assert.rejects(cleanRuns(folder, run.runId), /marker/);
	const target = join(temporary[0], 'protected');
	await mkdir(target);
	await writeFile(join(target, 'keep.txt'), 'keep');
	const id = timestamp(new Date('2026-01-01T00:00:00.000Z'));
	await symlink(target, join(folder, id), 'dir');
	await assert.rejects(cleanRuns(folder, id), /regular directory/);
	assert.equal(await readFile(join(target, 'keep.txt'), 'utf8'), 'keep');
});

test('cleanup preflights all runs before deleting anything', async () => {
	const folder = await root();
	const first = await createRun(folder, new Date('2026-12-26T10:00:00.000Z'));
	const active = await createRun(folder, new Date('2026-12-26T10:00:01.000Z'));
	await complete(first);
	await assert.rejects(cleanRuns(folder, 'all'), /active or unfinished/);
	assert.ok(await readFile(join(first.path, 'run.json'), 'utf8'));
	assert.ok(await readFile(join(active.path, 'run.json'), 'utf8'));
});

test('creation and cleanup reject a symlinked evidence root or parent', async () => {
	const folder = await root();
	const target = join(temporary[0], 'target');
	await mkdir(target);
	await symlink(target, folder, 'dir');
	await assert.rejects(createRun(folder), /symlink/);
	await assert.rejects(cleanRuns(folder, 'all'), /symlink/);
});

test('fast UI selection covers each build set while full mode retains ordered outcomes', () => {
	const cases = [];
	for (const pattern of ['0000', '1111', '0011', '1100', '0101', '1010', '0110', '1001']) {
		for (const first of ['barrierefrei', 'rutsche', 'fussball', 'ruhebereich']) {
			for (const second of ['finish', ...['barrierefrei', 'rutsche', 'fussball', 'ruhebereich'].filter(id => id !== first)]) {
				const set = [first, ...(second === 'finish' ? [] : [second])];
				const allowed = ['weak'];
				if (set.includes('barrierefrei') && set.length > 1) allowed.push('good');
				if (!set.includes('barrierefrei') && set.some(id => ['rutsche', 'fussball'].includes(id))) allowed.push('middle');
				for (const outcome of allowed) {
					const firstChoice = 'build_' + first;
					const secondChoice = second === 'finish' ? second : 'add_' + second;
					cases.push({ id: `npc-${pattern}__${firstChoice}__${secondChoice}__${outcome}`,
						firstChoice, secondChoice, outcome });
				}
			}
		}
		cases.push({ id: `npc-${pattern}__later__none__weak`, firstChoice: 'later', secondChoice: null, outcome: 'weak' });
	}
	assert.equal(selectCases({ cases }).length, 11);
	assert.equal(selectCases({ cases }, true).length, 31);
	assert.equal(new Set(selectCases({ cases }).map(item => item.id.slice(4, 8))).size, 8);
	assert.deepEqual(new Set(selectCases({ cases }).map(item => item.outcome)), new Set(['good', 'middle', 'weak']));
});

test('case evidence paths cannot escape the timestamped run', () => {
	assert.throws(() => evidenceCasePath('/safe/run', '../../outside'), /Unsafe/);
	assert.throws(() => evidenceCasePath('/safe/run', '/absolute'), /Unsafe/);
	assert.equal(evidenceCasePath('/safe/run', 'npc-0000__later__weak'), '/safe/run/npc-0000__later__weak');
});

test('comparisons expose changed outcomes and avoid misleading cold/warm timing claims', () => {
	const baseline = { runId: 'before', status: 'passed', durationMs: 500,
		build: { cached: false }, matrix: { caseCount: 496 },
		cases: [{ id: 'npc-case', outcome: 'weak' }] };
	const current = { ...baseline, runId: 'after', durationMs: 400, build: { cached: true },
		cases: [{ id: 'npc-case', outcome: 'good' }] };
	const result = compareReports(current, baseline);
	assert.equal(result.timingComparable, false);
	assert.deepEqual(result.changedOutcomes, [{ id: 'npc-case', before: 'weak', after: 'good' }]);
	assert.equal(result.screenshotPairs[0].baseline, 'before/npc-case/outcome.png');
	assert.throws(() => compareReports(current, { ...baseline, status: 'failed' }), /passed/);
});

test('mouse input waits for a real layout and rejects stale desktop coordinates on mobile', () => {
	const viewport = { width: 390, height: 844 };
	assert.equal(isClickableRect({ x: 0, y: 0, width: 0, height: 0 }, viewport), false);
	assert.equal(isClickableRect({ x: 500, y: 40, width: 300, height: 56 }, viewport), false);
	assert.equal(isClickableRect({ x: 20, y: 820, width: 350, height: 56 }, viewport), false);
	assert.equal(isClickableRect({ x: 20, y: 40, width: 350, height: 56 }, viewport), true);
});
