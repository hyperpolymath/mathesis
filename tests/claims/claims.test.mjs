// SPDX-License-Identifier: MPL-2.0
// SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
import {test, expect} from 'bun:test';
import {readFileSync} from 'node:fs';
import {validateClaims, stubAudit, isStubPath, renderReader, readerPlan, GENERATED_MARK} from '../../scripts/claims/claims.mjs';
import {parseJsonl} from '../../scripts/atlas/census-atlas.mjs';

const read = p => parseJsonl(readFileSync(new URL(p, import.meta.url), 'utf8'));
const claims = read('../../docs/claims/claims.jsonl');
const topics = read('../../docs/claims/topics.jsonl');
const inventory = read('../../docs/atlas/census/repos.jsonl');
const registry = read('../../docs/atlas/claims/claims.jsonl');
const rows = read('../../docs/atlas/census/rows.jsonl');
const ctx = {topics, inventory, registry};

const C = '0'.repeat(40);
const inv = [{full_name: 'o/a', visibility: 'public'}, {full_name: 'o/p', visibility: 'private'}];
const top = [{topic: 't', title: 'T', summary: 'S', home_repository: 'o/a'}];
const good = {id: 't/x', topic: 't', title: 'X', status: 'PAPER', statement: 'x holds',
  source: {repository: 'o/a', commit: C, path: 'a.adoc'}, depends_on: [], formal: [], cites: [],
  proposed_by: 'agent', reviewed_by: null};
const tctx = {topics: top, inventory: inv, registry: [
  {id: 'o/a#N-1', kind: 'theorem', receipt: 'r1'}, {id: 'o/a#N-2', kind: 'theorem', receipt: null},
  {id: 'o/a#A-1', kind: 'assumption', receipt: 'r3'}, {id: 'o/a#D-1', kind: 'demonstration', receipt: 'r4'},
]};
const v = cs => validateClaims(cs, tctx);

test('the committed claims validate against the census inventory and the registry', () => {
  expect(validateClaims(claims, ctx)).toHaveLength(claims.length);
});

test('X4 pass condition: the census row for maa-framework counts only template stubs', () => {
  const files = read('./fixtures/maa-framework-314750d.files.jsonl');
  const row = rows.find(r => r.repo === 'hyperpolymath/maa-framework');
  // The fixture is the census re-run at the very commit the row names.
  expect(row.commit).toBe('314750d03ec580e2404c70173ac0a0f6f5ea86be');
  expect(files).toHaveLength(row.own_files);
  const audit = stubAudit(files);
  expect(audit.verdict).toBe('TEMPLATE-ONLY');
  expect(audit.substantive).toBe(0);
  expect(audit.stub).toBe(8);
});

test('stub detection', () => {
  expect(isStubPath('aletheia/templates/agda/src/Properties.agda')).toBe(true);
  expect(isStubPath('src/@@MOD_CAMEL@@.agda')).toBe(true);
  const braced = '{'.repeat(2) + 'PROJECT_NAME' + '}'.repeat(2); // built here so the placeholder gate does not flag this file
  expect(isStubPath(`src/${braced}.idr`)).toBe(true);
  expect(isStubPath('archive/proofs/coq/lambda/LambdaCNO.v')).toBe(false);
  expect(stubAudit([{path: 'a/templates/x.agda'}, {path: 'src/Y.agda'}]).verdict).toBe('MIXED');
  expect(stubAudit([{path: 'src/Y.agda'}]).verdict).toBe('SUBSTANTIVE');
  expect(stubAudit([]).verdict).toBe('NONE');
});

test('a formal pointer may not point into a template stub', () => {
  const f = {repository: 'o/a', commit: C, path: 'aletheia/templates/agda/src/Properties.agda', name: 'p',
    system: 'agda', role: 'statement', state: 'INVENTORIED'};
  expect(() => v([{...good, formal: [f]}])).toThrow(/template stub/);
  expect(v([{...good, formal: [{...f, path: 'src/P.agda'}]}])).toHaveLength(1);
});

test('only a mechanised claim names a receipt, and only a registry receipt', () => {
  expect(() => v([{...good, status: 'MECHANISED'}])).toThrow(/needs a receipt/);
  expect(() => v([{...good, status: 'MECHANISED', receipt: 'o/a#N-9'}])).toThrow(/needs a receipt/);
  expect(v([{...good, status: 'MECHANISED', receipt: 'o/a#N-1'}])).toHaveLength(1);
  expect(() => v([{...good, status: 'MECHANISED', receipt: 'o/a#N-2'}])).toThrow(/needs a receipt/);
  // A receipted assumption or demonstration is not a mechanised theorem.
  expect(() => v([{...good, status: 'MECHANISED', receipt: 'o/a#A-1'}])).toThrow(/needs a receipt/);
  expect(() => v([{...good, status: 'MECHANISED', receipt: 'o/a#D-1'}])).toThrow(/needs a receipt/);
  expect(() => v([{...good, receipt: 'o/a#N-1'}])).toThrow(/Only a MECHANISED/);
});

test('dependencies exist, do not cycle, and do not rest an assertion on a conjecture', () => {
  const y = {...good, id: 't/y', status: 'CONJECTURE'};
  expect(() => v([{...good, depends_on: ['t/z']}])).toThrow(/Unknown dependency/);
  expect(() => v([{...good, depends_on: ['t/y']}, y])).toThrow(/rests on t\/y \(CONJECTURE\)/);
  expect(v([{...good, status: 'CONJECTURE', depends_on: ['t/y']}, y])).toHaveLength(2);
  const d = {...good, id: 't/d', status: 'DEFINITION', depends_on: ['t/y']};
  expect(() => v([{...good, depends_on: ['t/d']}, d, y])).toThrow(/rests on t\/y \(CONJECTURE\) via t\/d/);
  const a = {...good, id: 't/a', depends_on: ['t/b']}, b = {...good, id: 't/b', depends_on: ['t/a']};
  expect(() => v([a, b])).toThrow(/cycle/);
});

test('validation fails closed', () => {
  expect(() => v([good, good])).toThrow(/Duplicate/);
  expect(() => v([{...good, pwg: 'PWG-1'}])).toThrow(/Unknown field/);
  expect(() => v([{...good, status: 'PROVEN'}])).toThrow(/Unknown status/);
  expect(() => v([{...good, status: ['MECHANISED']}])).toThrow(/Unknown status/);
  expect(() => v([{...good, id: 'u/x'}])).toThrow(/prefix/);
  expect(() => v([{...good, source: {...good.source, commit: 'abc1234'}}])).toThrow(/full commit/);
  expect(() => v([{...good, source: {...good.source, repository: 'o/p'}}])).toThrow(/not public/);
});

test('the reader states each claim in words before its evidence, and is deterministic', () => {
  const page = renderReader(topics.find(t => t.topic === 'mpr'), claims);
  expect(page).toBe(renderReader(topics.find(t => t.topic === 'mpr'), claims));
  expect(page).toContain('= Maximal Principal Reduction (MPR)');
  expect(page).toContain('No machine has checked it yet.');
  expect(page.indexOf('== Confinement')).toBeLessThan(page.indexOf('== The guarantee survives compilation'));
  expect(page).not.toMatch(/\{\{|@@/);
  const t2 = {topic: 'u', title: 'U', summary: 'S', home_repository: 'o/a'};
  const p2 = renderReader(t2, [{...good, id: 'u/z', topic: 'u', depends_on: ['t/x', 'u/w']}]);
  expect(p2).toContain('xref:t.adoc#t--x[t/x]');
  expect(p2).toContain('<<u--w>>');
});

test('evidence links encode path segments and the overview escapes pipes', () => {
  const t = {topic: 't', title: 'T', summary: 'S', home_repository: 'o/a'};
  const page = renderReader(t, [{...good, title: 'A | B', source: {...good.source, path: 'notes/R#1 x.adoc'}}]);
  expect(page).toContain('/blob/' + C + '/notes/R%231%20x.adoc[');
  expect(page).toContain(String.raw`|<<t--x,A \| B>> |PAPER`);
  expect(page).toContain('== A | B');
});

test('build removes generated pages whose topic is gone, and never a hand-written page', () => {
  const t = {topic: 't', title: 'T', summary: 'S', home_repository: 'o/a'};
  const existing = new Map([
    ['t.adoc', GENERATED_MARK + '\nold\n'],
    ['gone.adoc', '// SPDX-License-Identifier: CC-BY-SA-4.0\n' + GENERATED_MARK + '\n= Gone\n'],
    ['notes.adoc', '= Hand-written notes\n'],
  ]);
  const {write, remove} = readerPlan([t], [good], existing);
  expect([...write.keys()]).toEqual(['t.adoc']);
  expect(remove).toEqual(['gone.adoc']);
});

test('a topic name must be a string, not merely coerce to a valid one', () => {
  expect(() => validateClaims([], {...tctx, topics: [{...top[0], topic: ['t']}]})).toThrow('Bad topic name');
  expect(validateClaims([], tctx)).toEqual([]);
});

test('build refuses a topic whose page name is taken by a hand-written page', () => {
  const t = {topic: 't', title: 'T', summary: 'S', home_repository: 'o/a'};
  expect(() => readerPlan([t], [good], new Map([['t.adoc', '= Hand-written\n']]))).toThrow('t.adoc is hand-written');
  expect(readerPlan([t], [good], new Map()).write.has('t.adoc')).toBe(true);
});
