// SPDX-License-Identifier: MPL-2.0
// SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
//
// Claims-first pilot (experiment X4).
//
// A Claim is the primary object: what is claimed, in words, with its status,
// where it was argued, what it rests on, and which formal artefacts bear on
// it. docs/claims/claims.jsonl holds the records and docs/claims/topics.jsonl
// the topics. The census is demoted to a validator over claims: a formal
// pointer must name a public, inventoried repository and must not point into
// generator templates, and stubAudit() says when a census row counts only
// template stubs. docs/reader/<topic>.adoc is generated from the records for
// human readers.
//
// Unlike docs/atlas/claims/claims.jsonl (receipted theorems only), a Claim may
// be argued on paper, a cited standard result, a conjecture or an open
// problem. Only MECHANISED may name a receipt, and it must name a receipted
// claim of the registry.

import {readFileSync, writeFileSync, mkdirSync, readdirSync, unlinkSync} from 'node:fs';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {parseJsonl} from '../atlas/census-atlas.mjs';

export const STATUSES = {
  DEFINITION: 'A definition.',
  STANDARD: 'A known result from the literature, cited, not re-proved here.',
  PAPER: 'Argued in full on paper. No machine has checked it yet.',
  MECHANISED: 'Checked by a proof assistant, with a receipt.',
  CONJECTURE: 'Believed, not proved.',
  OPEN: 'An open problem.',
  'OUT-OF-SCOPE': 'Outside what any language-level argument can reach.',
};
// Statuses that assert something holds. They may not rest on a claim that does not.
const ASSERTING = new Set(['PAPER', 'MECHANISED']);
const UNSETTLED = new Set(['CONJECTURE', 'OPEN', 'OUT-OF-SCOPE']);
const ROLES = new Set(['statement', 'caveat', 'counter-evidence']);
const SYSTEMS = new Set(['agda', 'rocq', 'lean', 'idris2', 'isabelle', 'creusot', 'verus', 'spark', 'tla']);
// PROOF-POLICY §2.2 correspondence states, as in bridges.mjs.
const STATES = new Set(['NOT-INVENTORIED', 'INVENTORIED', 'AGDA-PENDING', 'AGDA-VERIFIED', 'COQ-CHECKED',
  'LEAN-CHECKED', 'BRIDGE-PENDING', 'RECONCILED', 'COUNTEREXAMPLE', 'QUARANTINED']);
const FIELDS = new Set(['id', 'topic', 'title', 'status', 'statement', 'source', 'depends_on', 'formal', 'cites',
  'note', 'receipt', 'proposed_by', 'reviewed_by']);
const SOURCE_FIELDS = new Set(['repository', 'commit', 'path', 'member', 'section']);
const FORMAL_FIELDS = new Set(['repository', 'commit', 'path', 'name', 'system', 'role', 'state']);
const TOPIC_FIELDS = new Set(['topic', 'title', 'summary', 'home_repository']);

const text = v => typeof v === 'string' && v.trim() !== '';
const sha = v => typeof v === 'string' && /^[0-9a-f]{40}$/.test(v);
const need = (ok, message) => {
  if (!ok) throw new Error(message);
};
const closed = (o, allowed, label, where) => {
  for (const k of Object.keys(o)) need(allowed.has(k), `${label} ${k}: ${where}`);
};

// A path is a stub when it lies in a templates directory or its name carries a
// generator placeholder (double-brace NAME, or @@NAME@@). The census already drops RSR
// template blobs; this catches every other generator (aletheia's, for one).
export const isStubPath = p => /(^|\/)templates?\//.test(p) || /@@[A-Z_]+@@|\{\{[A-Z_]+\}\}/.test(p);

// Plain code-unit order: the same on every machine, unlike localeCompare.
const byCodeUnit = (a, b) => Number(a > b) - Number(a < b);

// Audit the files the census counted for one repository (census-repo.sh
// files.jsonl records). TEMPLATE-ONLY means every counted file is a stub, so the
// row's prover counts say nothing about the repository's own proofs.
export function stubAudit(files) {
  const stubs = files.filter(f => isStubPath(f.path));
  const own = files.length, stub = stubs.length, substantive = own - stub;
  const verdict = own === 0 ? 'NONE' : substantive === 0 ? 'TEMPLATE-ONLY' : stub > 0 ? 'MIXED' : 'SUBSTANTIVE';
  return {own, stub, substantive, verdict, stub_paths: stubs.map(f => f.path).sort(byCodeUnit)};
}

export function validateTopics(topics, visibility) {
  const seen = new Set();
  for (const t of topics) {
    const where = `topic ${t.topic}`;
    closed(t, TOPIC_FIELDS, 'Unknown topic field', where);
    need(typeof t.topic === 'string' && /^[a-z][a-z0-9-]*$/.test(t.topic), `Bad topic name: ${where}`);
    need(!seen.has(t.topic), `Duplicate topic: ${where}`);
    seen.add(t.topic);
    need(text(t.title) && text(t.summary), `Missing title or summary: ${where}`);
    need(visibility.get(t.home_repository) === 'public', `Nonpublic or unlisted home repository: ${where}`);
  }
  return topics;
}

// Validate every claim; return the claims in file order. Fails closed.
export function validateClaims(claims, {topics, inventory, registry = []}) {
  const visibility = new Map(inventory.map(r => [r.full_name, r.visibility]));
  validateTopics(topics, visibility);
  const topicNames = new Set(topics.map(t => t.topic));
  // Only a receipted theorem counts. A theorem with a null receipt, an assumption
  // or a demonstration (receipted or not) is not mechanised evidence.
  const receipted = new Set(registry.filter(r => r.kind === 'theorem' && r.receipt != null).map(r => r.id));
  const byId = new Map();
  for (const c of claims) {
    const where = c.id ?? JSON.stringify(c).slice(0, 60);
    closed(c, FIELDS, 'Unknown field', where);
    need(/^[a-z][a-z0-9-]*\/[A-Za-z0-9][A-Za-z0-9-]*$/.test(c.id ?? ''), `Bad id (topic/slug): ${where}`);
    need(!byId.has(c.id), `Duplicate id: ${where}`);
    need(c.id.split('/')[0] === c.topic, `Id prefix is not the topic: ${where}`);
    need(topicNames.has(c.topic), `Unknown topic ${c.topic}: ${where}`);
    need(text(c.title) && text(c.statement), `Missing title or statement: ${where}`);
    need(typeof c.status === 'string' && Object.hasOwn(STATUSES, c.status), `Unknown status ${c.status}: ${where}`);
    need(c.proposed_by === 'agent' || c.proposed_by === 'person', `proposed_by is agent or person: ${where}`);
    need(c.reviewed_by === null || text(c.reviewed_by), `reviewed_by is null or a name: ${where}`);
    for (const k of ['depends_on', 'formal', 'cites']) need(Array.isArray(c[k]), `${k} must be a list: ${where}`);
    // The source must be a fixed git address: repository, full commit, path.
    need(c.source && typeof c.source === 'object', `Missing source: ${where}`);
    closed(c.source, SOURCE_FIELDS, 'Unknown source field', where);
    need(visibility.get(c.source.repository) === 'public', `Source repository not public or unlisted: ${where}`);
    need(sha(c.source.commit) && text(c.source.path), `Source needs a full commit and a path: ${where}`);
    // Only a mechanised claim names a receipt, and only a receipted registry claim.
    if (c.status === 'MECHANISED') need(receipted.has(c.receipt), `MECHANISED needs a receipt from the registry: ${where}`);
    else need(c.receipt === undefined, `Only a MECHANISED claim names a receipt: ${where}`);
    for (const f of c.formal) {
      closed(f, FORMAL_FIELDS, 'Unknown formal field', where);
      need(visibility.get(f.repository) === 'public', `Formal pointer repository not public or unlisted: ${where}`);
      need(sha(f.commit) && text(f.path) && text(f.name), `Formal pointer needs commit, path and name: ${where}`);
      need(!isStubPath(f.path), `Formal pointer into a template stub ${f.path}: ${where}`);
      need(SYSTEMS.has(f.system), `Unknown system ${f.system}: ${where}`);
      need(ROLES.has(f.role), `Unknown role ${f.role}: ${where}`);
      need(STATES.has(f.state), `State ${f.state} is not a §2.2 state: ${where}`);
    }
    byId.set(c.id, c);
  }
  // Dependencies exist, do not cycle, and an asserting claim rests on no unsettled one.
  for (const c of claims) for (const d of c.depends_on) need(byId.has(d), `Unknown dependency ${d}: ${c.id}`);
  const state = new Map();
  const visit = (id, path) => {
    if (state.get(id) === 'done') return;
    need(state.get(id) !== 'open', `Dependency cycle: ${[...path, id].join(' -> ')}`);
    state.set(id, 'open');
    for (const d of byId.get(id).depends_on) visit(d, [...path, id]);
    state.set(id, 'done');
  };
  for (const c of claims) visit(c.id, []);
  // An asserting claim rests on no unsettled claim, directly or through others
  // (a DEFINITION or STANDARD in between does not launder an OPEN premise).
  for (const c of claims) {
    if (!ASSERTING.has(c.status)) continue;
    const seen = new Set();
    const walk = (id, via) => {
      for (const d of byId.get(id).depends_on) {
        if (seen.has(d)) continue;
        seen.add(d);
        const st = byId.get(d).status;
        need(!UNSETTLED.has(st), `${c.id} is ${c.status} but rests on ${d} (${st})${via.length ? ` via ${via.join(' -> ')}` : ''}`);
        walk(d, [...via, d]);
      }
    };
    walk(c.id, []);
  }
  return claims;
}

// Each path segment is percent-encoded, so a '#' or '?' in a file name stays part of the path.
const gh = (repo, commit, path) => `https://github.com/${repo}/blob/${commit}/${path.split('/').map(encodeURIComponent).join('/')}`;
// A '|' would end the table cell, so the overview table escapes it.
const cell = s => s.replaceAll('|', String.raw`\|`);
const short = s => s.slice(0, 7);
// A dependency on another topic links to that topic's Reader page.
const depLink = (d, here) => d.split('/')[0] === here ? `<<${d.replace('/', '--')}>>` : `xref:${d.split('/')[0]}.adoc#${d.replace('/', '--')}[${d}]`;

export const GENERATED_MARK = '// GENERATED by scripts/claims/claims.mjs from docs/claims/. Do not edit.';

// Render one topic's Reader page: plain words first, evidence after.
export function renderReader(topic, claims) {
  const mine = claims.filter(c => c.topic === topic.topic);
  const out = [
    '// SPDX-License-Identifier: CC-BY-SA-4.0',
    GENERATED_MARK,
    `= ${topic.title}`,
    ':toc: preamble',
    '',
    topic.summary,
    '',
    `Home repository: https://github.com/${topic.home_repository}[${topic.home_repository}].`,
    '',
    '== At a glance',
    '',
    '[cols="3,2",options="header"]',
    '|===',
    '|Claim |Status',
    ...mine.map(c => `|<<${c.id.replace('/', '--')},${cell(c.title)}>> |${c.status}`),
    '|===',
    '',
  ];
  for (const c of mine) {
    out.push(`[[${c.id.replace('/', '--')}]]`, `== ${c.title}`, '', c.statement, '',
      `*Status:* ${c.status}. ${STATUSES[c.status]}`, '');
    if (c.depends_on.length) out.push(`*Rests on:* ${c.depends_on.map(d => depLink(d, topic.topic)).join(', ')}`, '');
    if (c.cites.length) out.push(`*Cites:* ${c.cites.join('; ')}`, '');
    const s = c.source;
    out.push(`*Argued in:* ${gh(s.repository, s.commit, s.path)}[${s.repository}@${short(s.commit)}: ${s.path}${s.member ? ` → ${s.member}` : ''}]${s.section ? `, ${s.section}` : ''}`, '');
    for (const f of c.formal) out.push(`* _${f.role}_: ${gh(f.repository, f.commit, f.path)}[${f.repository}: ${f.path}], \`${f.name}\` (${f.system}, ${f.state})`);
    if (c.formal.length) out.push('');
    if (c.note) out.push(`NOTE: ${c.note}`, '');
    out.push(`_Claim id_ \`${c.id}\`; proposed by ${c.proposed_by}; ${c.reviewed_by ? `reviewed by ${c.reviewed_by}` : 'not yet reviewed by a person'}.`, '');
  }
  return out.join('\n');
}


const isGenerated = page => page.split('\n', 3).includes(GENERATED_MARK);

// What build writes and removes in docs/reader/: one page per topic, and every
// generated page whose topic is gone. A hand-written page is never touched: a
// topic whose page name is already taken by one is refused before anything is written.
export function readerPlan(topics, claims, existing) {
  const write = new Map(topics.map(t => [`${t.topic}.adoc`, renderReader(t, claims) + '\n']));
  for (const name of write.keys()) {
    need(!existing.has(name) || isGenerated(existing.get(name)),
      `docs/reader/${name} is hand-written; rename it or choose another topic name`);
  }
  const remove = [...existing.entries()]
    .filter(([name, page]) => !write.has(name) && isGenerated(page))
    .map(([name]) => name).sort(byCodeUnit);
  return {write, remove};
}

function load(root) {
  const read = p => parseJsonl(readFileSync(new URL(p, root), 'utf8'), p);
  const topics = read('docs/claims/topics.jsonl');
  const claims = validateClaims(read('docs/claims/claims.jsonl'), {
    topics, inventory: read('docs/atlas/census/repos.jsonl'), registry: read('docs/atlas/claims/claims.jsonl'),
  });
  return {topics, claims};
}

if (import.meta.main) {
  const root = new URL('../../', import.meta.url);
  const dir = fileURLToPath(new URL('docs/reader/', root));
  const mode = process.argv[2];
  if (mode !== 'build' && mode !== 'check') {
    console.error('usage: claims.mjs build|check');
    process.exit(2);
  }
  const {topics, claims} = load(root);
  mkdirSync(dir, {recursive: true});
  const existing = new Map(readdirSync(dir).filter(n => n.endsWith('.adoc')).map(n => [n, readFileSync(join(dir, n), 'utf8')]));
  const {write, remove} = readerPlan(topics, claims, existing);
  let stale = 0;
  for (const [name, page] of write) {
    if (mode === 'build') writeFileSync(join(dir, name), page);
    else if (existing.get(name) !== page) { console.error(`stale: docs/reader/${name} (run just claims)`); stale++; }
  }
  for (const name of remove) {
    if (mode === 'build') unlinkSync(join(dir, name));
    else { console.error(`obsolete: docs/reader/${name} has no topic (run just claims)`); stale++; }
  }
  console.log(`${claims.length} claims in ${topics.length} topics: ${mode === 'check' ? (stale ? 'STALE' : 'views current') : 'written'}`);
  process.exit(stale ? 1 : 0);
}
