// SPDX-License-Identifier: MPL-2.0
// SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
//
// The theorem-level claims registry (docs/decisions/0004-claims-registry.adoc).
//
// docs/atlas/claims/claims.jsonl records only source-anchored facts about each claim:
// its home repository, its id there, the statement as the home repository
// words it, the Agda names, a full 40-character commit, and the path and
// sha256 of the home repository's machine receipt at that commit.  It never
// records a grade.  The grade is DERIVED by the canon reader of
// standards/3-practice/PROOF-POLICY.adoc §8.5.1 (`readProofReceipt` in
// 1-formats/deed/tools/deed_lint.js), from the receipt fetched at the pinned
// commit, and rendered into docs/atlas/generated/registry.adoc.  PROOF-POLICY §8.5:
// "Mathesis may catalogue grades. It derives them from those receipts and does
// not assign them."  This file holds no grading rule of its own.
//
//   bun scripts/registry/claims-registry.mjs build   fetch, derive, render
//   bun scripts/registry/claims-registry.mjs check   the same, and fail if the
//                                                     committed view differs
//
// MATHESIS_STANDARDS names a checkout of metadatastician/standards that holds
// the reader at READER.commit; the reader's sha256 must equal READER.sha256.
// --receipts-dir DIR reads receipts from DIR/<owner>__<repo>@<commit>/<path>
// instead of fetching them (the tests use it; CI fetches).
import {readFile, writeFile, mkdir, mkdtemp, rm} from 'node:fs/promises';
import {existsSync} from 'node:fs';
import {spawnSync} from 'node:child_process';
import {tmpdir} from 'node:os';
import {createHash} from 'node:crypto';
import {fileURLToPath, pathToFileURL} from 'node:url';
import path from 'node:path';
import {readJsonl} from '../atlas/census-atlas.mjs';
import {GITHUB_REPO} from '../repo/github.mjs';
import {validateBridges, renderBridges} from './bridges.mjs';
import {validateAdmissions, renderTheoryIndex, HOME} from './theory.mjs';
import {validateLedger, snapshot, pending, checkAppendOnly, jcs} from './theory-ledger.mjs';
import {readEngineeringReceipt, deriveEngineering} from './engineering-receipt.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const claimsFile = path.join(root, 'docs/atlas/claims/claims.jsonl');
const reposFile = path.join(root, 'docs/atlas/census/repos.jsonl');
const viewFile = path.join(root, 'docs/atlas/generated/registry.adoc');
const bridgesFile = path.join(root, 'docs/atlas/claims/bridges.jsonl');
const bridgesView = path.join(root, 'docs/atlas/generated/bridges.adoc');
const admissionsFile = path.join(root, 'docs/theory/admissions.jsonl');
const theoryView = path.join(root, 'docs/theory/generated/index.adoc');
const ledgerFile = path.join(root, 'docs/theory/ledger.jsonl');

// The theory ledger as it stands on main, for the append-only check, read
// over HTTPS like the receipts (no subprocess, and the local clone is left
// as it is). A 404 means main has no ledger yet, so every entry is new; any
// other failure stops the check: an unchecked ledger is not a passing one.
const LEDGER_ON_MAIN = 'https://raw.githubusercontent.com/hyperpolymath/mathesis/main/docs/theory/ledger.jsonl';
async function ledgerOnMain() {
  const res = await fetch(LEDGER_ON_MAIN);
  if (res.status === 404) return '';
  if (!res.ok) throw new Error(`could not fetch ${LEDGER_ON_MAIN}: HTTP ${res.status}`);
  return res.text();
}

const KINDS = new Set(['theorem', 'engineering', 'demonstration', 'assumption']);
const PWG = new Set(['PWG-1', 'PWG-2ii', 'PWG-2i', 'PWG-3', 'ungraded']);
const SHELVES = new Set(['theory', 'applied']);
// ADR 0004: a record has exactly these fields, and holds no grade, token, leg
// or flag (those are read from the receipt). The set is closed, as in
// bridges.mjs and theory.mjs: any other field is refused, never ignored.
const FIELDS = new Set(['id', 'repo', 'claim', 'kind', 'statement', 'status_doc', 'agda', 'shelf',
  'source_commit', 'receipt']);
const AGDA_FIELDS = new Set(['module', 'names']);
const RECEIPT_FIELDS = new Set(['path', 'sha256']);

// Throw unless every key of `object` is in `allowed`.
const closed = (object, allowed, label, where) => {
  for (const k of Object.keys(object)) if (!allowed.has(k)) throw new Error(`${label} ${k}: ${where}`);
};

// The canon reader, pinned by commit and by the digest of its file. A reader
// that is not this file is refused, so a grade never comes from an unpinned rule.
export const READER = {
  repository: 'metadatastician/standards',
  commit: 'b8b20d66756b3532914d291c04b7ee13d043e0f1',
  path: '1-formats/deed/tools/deed_lint.js',
  sha256: 'c4bb7b7f529f46e5963f2e366944b59290e0c44dee09ec37685cb3659ea2d462',
};

// The git checks of PROOF-POLICY §8.5.3, from the same standards commit as the
// reader. A PWG-1 is catalogued only when the checker passes against a clone of
// the home repository; the checker calls the digest script, so both are pinned.
export const CHECKER = {
  path: 'scripts/check-proof-receipt.sh',
  sha256: 'f18d798a32bfb0ab65d0935752c000b4464776c459a4ec05bf0284d28475107a',
  digest: 'scripts/proof-inputs-sha256.sh',
  digestSha256: 'dfc6dde01a3a79df638eebe4cad0eae584d8f17280077e149174c0667e9508f4',
};

// The shared receipt generator (PROOF-POLICY §8.5.1), from the same standards
// commit: scripts/grade-receipt.sh sources it to write and check the receipt
// of Mathesis. One commit pins all five files, as the generator requires.
export const GENERATOR = {
  path: 'scripts/proof-receipt.sh',
  sha256: 'b5b34b9d322024f0eeec92d6392908348c62efa30e832b3066d62787715590dc',
};

// The checker-image list of PROOF-POLICY §8.2, from the same standards commit.
// The reader loads it from beside itself (deed_lint.js CHECKER_IMAGES_URL), and
// a run counts toward PWG-1 only when its (prover, image, checker) triple is on
// it, so the list is a rule and is pinned like the reader.
export const CHECKER_IMAGES = {
  path: '3-practice/proof-checker-images.json',
  sha256: '7ed480d915b8c135bd4cfbed048e546d83e6d93ff2275c4a2c0580e555d6ff7f',
};

// The standards files of one checkout, each checked against its pinned digest.
export const PINNED_FILES = [
  [READER.path, READER.sha256],
  [CHECKER.digest, CHECKER.digestSha256],
  [GENERATOR.path, GENERATOR.sha256],
  [CHECKER_IMAGES.path, CHECKER_IMAGES.sha256],
  [CHECKER.path, CHECKER.sha256],
];

// ── Validation of the registry rows ──────────────────────────────────────────

// A claim id is OWNER/REPO#CLAIM. The claim uses the characters of a repository
// name, so every id survives the registry view, where it is a link's text inside
// a table row: "]", "|", "#" and white space cannot occur in it. The registry's
// rows obey this rule, and readers that cite a claim (the ultraplan) use it too.
// A claim's repository is named by GitHub's own rule (scripts/repo/github.mjs).
export const CLAIM_REPO = GITHUB_REPO;
export const CLAIM_NAME = /^[-\w.]+$/;
// A status document is named by a relative path in its repository. The view puts
// it in a link's target, so it uses the same characters, with "/" between its
// parts, and no part is "." or "..": "[", "]", "|", "#" and white space cannot occur.
export const isDocPath = p => p.split('/').every(s => CLAIM_NAME.test(s) && s !== '.' && s !== '..');
export function isClaimId(id) {
  if (typeof id !== 'string') return false;
  const i = id.indexOf('#');
  return i > 0 && CLAIM_REPO.test(id.slice(0, i)) && CLAIM_NAME.test(id.slice(i + 1));
}

// Throw unless every row is well formed and its repository is public in the
// census inventory (the registry never names a private repository).
export function validate(rows, inventory) {
  if (!Array.isArray(rows)) throw new Error('docs/atlas/claims/claims.jsonl must hold one claim record on each line');
  const visibility = new Map(inventory.map(r => [r.full_name, r.visibility]));
  const seen = new Set();
  for (const r of rows) {
    const where = r && r.id ? r.id : JSON.stringify(r);
    if (r === null || typeof r !== 'object' || Array.isArray(r)) throw new Error(`A claim record is an object: ${where}`);
    closed(r, FIELDS, 'Unknown field (a record holds no grade, token, leg or flag):', where);
    if (typeof r.repo !== 'string' || !CLAIM_REPO.test(r.repo)) throw new Error(`Invalid repo: ${where}`);
    if (typeof r.claim !== 'string' || !CLAIM_NAME.test(r.claim)) throw new Error(`Missing or invalid claim id (letters, digits, "-", "_" and "." only): ${where}`);
    if (r.id !== `${r.repo}#${r.claim}`) throw new Error(`id must be repo#claim: ${where}`);
    if (seen.has(r.id)) throw new Error(`Duplicate id: ${r.id}`);
    seen.add(r.id);
    if (!KINDS.has(r.kind)) throw new Error(`Unknown kind ${r.kind}: ${r.id}`);
    if (typeof r.statement !== 'string' || r.statement.length < 10) throw new Error(`Missing statement: ${r.id}`);
    if (typeof r.status_doc !== 'string' || !isDocPath(r.status_doc)) throw new Error(`Missing or invalid status_doc (a relative path of letters, digits, "-", "_", "." and "/"): ${r.id}`);
    if (typeof r.source_commit !== 'string' || !/^[0-9a-f]{40}$/.test(r.source_commit)) throw new Error(`source_commit must be 40 lowercase hex: ${r.id}`);
    if (r.kind === 'theorem') {
      if (!r.agda || typeof r.agda.module !== 'string' || !Array.isArray(r.agda.names) || r.agda.names.length === 0)
        throw new Error(`A theorem names its Agda module and names: ${r.id}`);
    }
    if (r.agda !== null && r.agda !== undefined) closed(r.agda, AGDA_FIELDS, 'Unknown agda field', r.id);
    if (r.repo === HOME && r.kind === 'theorem') {
      if (!SHELVES.has(r.shelf)) throw new Error(`A home theorem is on the theory or the applied shelf: ${r.id}`);
    } else if ('shelf' in r) throw new Error(`Only a home theorem names a shelf: ${r.id}`);
    if (r.receipt !== null) {
      if (!r.receipt || typeof r.receipt.path !== 'string' || !/^[0-9a-f]{64}$/.test(r.receipt.sha256 ?? ''))
        throw new Error(`receipt is null or {path, sha256}: ${r.id}`);
      closed(r.receipt, RECEIPT_FIELDS, 'Unknown receipt field', r.id);
    }
    if (visibility.get(r.repo) !== 'public') throw new Error(`Nonpublic or unlisted repository: ${r.id}`);
  }
  return rows;
}

// ── The canon reader ─────────────────────────────────────────────────────────

// Load readProofReceipt from a standards checkout, after its digest check.
export async function loadReader(standardsDir = process.env.MATHESIS_STANDARDS) {
  if (!standardsDir) {
    throw new Error(`set MATHESIS_STANDARDS to a checkout of ${READER.repository} at ${READER.commit}`);
  }
  const file = path.resolve(standardsDir, READER.path);
  const digest = createHash('sha256').update(await readFile(file)).digest('hex');
  if (digest !== READER.sha256) {
    throw new Error(`${file} is not the pinned canon reader (sha256 ${digest}, pinned ${READER.sha256} at ${READER.commit})`);
  }
  // The reader reads the checker-image list beside it, so that list is checked too.
  const list = path.resolve(standardsDir, CHECKER_IMAGES.path);
  const listDigest = createHash('sha256').update(await readFile(list)).digest('hex');
  if (listDigest !== CHECKER_IMAGES.sha256) {
    throw new Error(`${list} is not the pinned checker-image list (sha256 ${listDigest}, pinned ${CHECKER_IMAGES.sha256} at ${READER.commit})`);
  }
  const {readProofReceipt} = await import(pathToFileURL(file).href);
  if (typeof readProofReceipt !== 'function') throw new Error(`${file} exports no readProofReceipt`);
  return readProofReceipt;
}

// ── The derivation: the canon reader, PROOF-POLICY §8.1, §8.2, §8.5.1 ────────

// Why a row that is not a theorem has no grade (PROOF-POLICY §8.1). An
// engineering proof is a machine-checked statement about an implementation
// (Creusot, Verus, SPARK, Idris 2, or Agda about the home repository's own
// functions and types): it carries a §5 token in its home status file, never a
// grade (ADR 0004, amendment 2026-12-07).
const notGraded = row => row.kind === 'engineering'
  ? 'engineering proof: §5 tokens only, never graded (§8.1)'
  : `${row.kind}, not a theorem (§8.1)`;

// Derive one row's grade from the reader's record of its receipt. `read` is
// {record} when the reader accepted the receipt, {refusal} when it refused it,
// or null when the row pins no receipt. Returns {pwg, reasons, evidence}: `reasons` say
// why the grade is not higher, and `evidence` is the commit that the receipt
// describes (its :source-commit), which can differ from the commit that holds it.
export function derive(row, read) {
  if (read?.engineering) return deriveEngineering(row, read.engineering);
  if (row.kind !== 'theorem' && read?.refusal)
    return {pwg: 'ungraded', reasons: [notGraded(row),
      `the canon reader refuses the receipt: ${read.refusal}`]};
  if (row.kind !== 'theorem') return {pwg: 'ungraded', reasons: [notGraded(row)]};
  if (read === null) return {pwg: 'ungraded', reasons: ['no machine receipt in the home repository']};
  if (read.refusal) return {pwg: 'ungraded', reasons: [`the canon reader refuses the receipt: ${read.refusal}`]};
  const {record} = read;
  if (record.repository !== row.repo) {
    return {pwg: 'ungraded', reasons: [`the receipt is for ${record.repository}, not ${row.repo}`]};
  }
  const claim = record.claims.find(c => c.id === row.claim);
  if (!claim) return {pwg: 'ungraded', reasons: ['claim absent from the receipt']};
  if (!PWG.has(claim.pwg)) throw new Error(`the reader returned an unknown grade ${claim.pwg}: ${row.id}`);
  const reasons = [];
  if (claim.pwg !== 'PWG-1') reasons.push(`the reader derives ${claim.pwg} from the legs and receipts at \`${record.source_commit.slice(0, 12)}\``);
  return {pwg: claim.pwg, reasons, evidence: record.source_commit};
}

// ── Fetching receipts at their pinned commits ────────────────────────────────

// Hash the original bytes: replacement UTF-8 decoding is not injective.
async function loadReceiptBytes(row, receiptsDir) {
  let bytes;
  if (receiptsDir) {
    bytes = await readFile(path.join(receiptsDir, `${row.repo.replace('/', '__')}@${row.source_commit}`, row.receipt.path));
  } else {
    const url = `https://raw.githubusercontent.com/${row.repo}/${row.source_commit}/${row.receipt.path}`;
    const res = await fetch(url);
    if (!res.ok) throw new Error(`could not fetch ${url}: HTTP ${res.status}`);
    bytes = new Uint8Array(await res.arrayBuffer());
  }
  const digest = createHash('sha256').update(bytes).digest('hex');
  if (digest !== row.receipt.sha256) throw new Error(`receipt digest mismatch for ${row.id}: pinned ${row.receipt.sha256}, got ${digest}`);
  return bytes;
}

// Only receipts require text; evidence may contain arbitrary binary bytes.
async function loadReceipt(row, receiptsDir) {
  const bytes = await loadReceiptBytes(row, receiptsDir);
  return new TextDecoder('utf-8', {fatal: true, ignoreBOM: true}).decode(bytes);
}

// ── The git checks of PROOF-POLICY §8.5.3 ────────────────────────────────────

// A consumer catalogues a PWG-1 only when the git checks hold against the home
// repository; otherwise it catalogues the grade without PWG-1 (PWG-2ii, §8.5.2)
// and records why. `check` is {ok, reason}.
export function withGitCheck(d, check) {
  if (d.pwg !== 'PWG-1' || check.ok) return d;
  return {...d, pwg: 'PWG-2ii', reasons: [...d.reasons, `§8.5.3 git checks: ${check.reason}; catalogued without PWG-1`]};
}

// A program in an absolute directory of PATH, run by its absolute path, so that no
// relative PATH entry can pick the program.
export function findTool(name, env = process.env) {
  for (const d of (env.PATH || '').split(path.delimiter)) {
    if (path.isAbsolute(d) && existsSync(path.join(d, name))) return path.join(d, name);
  }
  throw new Error(`${name} not found in an absolute directory of PATH`);
}

// A program that cannot be found or launched gives a failed result (status null),
// so the git check reports it instead of stopping the derivation.
const run = (cmd, args) => {
  try {
    const r = spawnSync(findTool(cmd), args, {encoding: 'utf8'});
    return r.error ? {status: null, stdout: '', stderr: String(r.error.message)} : r;
  } catch (e) {
    return {status: null, stdout: '', stderr: e.message};
  }
};

// The path of the pinned checker, after the digest checks of both pinned
// scripts and of the canon reader that the checker runs, in the standards
// checkout. scripts/grade-receipt.sh (through the `standards` command) checks them
// before it sources the generator, which runs the checker itself.
export async function checkerScript(standardsDir = process.env.MATHESIS_STANDARDS) {
  const pinned = async (rel, sha) => {
    const file = path.resolve(standardsDir, rel);
    const digest = createHash('sha256').update(await readFile(file)).digest('hex');
    if (digest !== sha) throw new Error(`${file} is not the pinned file (sha256 ${digest}, pinned ${sha} at ${READER.commit})`);
    return file;
  };
  let last;
  for (const [rel, sha] of PINNED_FILES) last = await pinned(rel, sha);
  return last;
}

// The repositories that a receipt's (import …) forms name, read from the
// reader's record: every `imports` list it holds, at any depth, sorted.
export function importedRepositories(record) {
  const repos = new Set();
  const walk = v => {
    if (Array.isArray(v)) return v.forEach(walk);
    if (!v || typeof v !== 'object') return;
    if (Array.isArray(v.imports)) for (const i of v.imports) if (typeof i?.repository === 'string') repos.add(i.repository);
    Object.values(v).forEach(walk);
  };
  walk(record);
  return [...repos].sort((a, b) => Number(a > b) - Number(a < b));
}

// The shared checker of the standards checkout, after the digest checks of both
// pinned scripts. It returns (row, text, record) => {ok, reason}, cloning each
// repository once, with the pull-request heads that a squashed echo source needs:
// the home repository, and each repository the receipt imports, which the
// checker takes as `--import OWNER/REPO=DIR` (PROOF-POLICY §8.5.3).
export async function gitChecker(standardsDir = process.env.MATHESIS_STANDARDS) {
  const script = await checkerScript(standardsDir);
  const work = await mkdtemp(path.join(tmpdir(), 'mathesis-git-'));
  const clones = new Map();
  const clone = repo => {
    if (!clones.has(repo)) {
      const dir = path.join(work, repo.replace('/', '__'));
      const steps = [
        ['git', ['clone', '-q', '--filter=blob:none', '--no-checkout', `https://github.com/${repo}`, dir]],
        ['git', ['-C', dir, 'fetch', '-q', 'origin', '+refs/pull/*/head:refs/pull/*/head']],
      ];
      const failed = steps.map(([c, a]) => run(c, a)).find(r => r.status !== 0);
      const head = failed ? null : run('git', ['-C', dir, 'symbolic-ref', '--short', 'refs/remotes/origin/HEAD']);
      clones.set(repo, failed || head.status !== 0
        ? {reason: `could not clone ${repo}: ${(failed || head).stderr.trim().split('\n').pop()}`}
        : {dir, branch: head.stdout.trim()});
    }
    return clones.get(repo);
  };
  const check = async (row, text, record = null) => {
    // An imported repository names a clone directory and a URL, so it must be
    // OWNER/REPO by GitHub's rule before anything is cloned (fail closed).
    const imported = importedRepositories(record);
    const bad = imported.find(repo => !GITHUB_REPO.test(repo));
    if (bad !== undefined) return {ok: false, reason: `import ${JSON.stringify(bad)} is not OWNER/REPO`};
    const c = clone(row.repo);
    if (!c.dir) return {ok: false, reason: c.reason};
    const imports = [];
    for (const repo of imported) {
      const i = clone(repo);
      if (!i.dir) return {ok: false, reason: i.reason};
      imports.push('--import', `${repo}=${i.dir}`);
    }
    const file = path.join(await mkdtemp(path.join(work, 'r-')), path.basename(row.receipt.path));
    await writeFile(file, text);
    const r = run('bash', [script, '--branch', c.branch, ...imports, file, c.dir]);
    if (r.status === 0) return {ok: true};
    const why = `${r.stdout}${r.stderr}`.trim().split('\n').filter(l => !l.startsWith('ok ')).slice(-2).join('; ');
    return {ok: false, reason: `check-proof-receipt.sh exit ${r.status}: ${why}`};
  };
  // The clones and receipt copies live in `work` only; remove it when done.
  check.cleanup = () => rm(work, {recursive: true, force: true});
  return check;
}

// The reader's record of one receipt text: {record, text} or {refusal}.
async function readReceipt(text, row, readProofReceipt, receiptsDir) {
  if (row.receipt.path.endsWith('.json')) {
    // ADR 0006 is engineering-only; the theorem JSON prototype of ADR 0005
    // remains unwired. Invalid engineering receipts fail the build outright.
    const engineering = await readEngineeringReceipt(text,
      ref => loadReceiptBytes({...row, receipt: ref}, receiptsDir));
    return {engineering, text};
  }
  try {
    return {record: readProofReceipt(text, path.basename(row.receipt.path)), text};
  } catch (e) {
    if (!['LintError', 'ProofReceiptError'].includes(e?.name)) throw e;
    return {refusal: String(e)};
  }
}

// The pinned digest is part of the key, so each row is checked against its own pin.
const receiptKey = row =>
  row.receipt === null ? null : `${row.repo}@${row.source_commit}/${row.receipt.path}#${row.receipt.sha256}`;

// Derive every row, reading each distinct receipt once. A receipt that the
// reader refuses gives `ungraded` with the reader's reason; a receipt that
// cannot be fetched or fails its digest stops the run. Each receipt that gives
// a PWG-1 goes once through `gitCheck` (§8.5.3); with none, no PWG-1 is
// catalogued.
export async function deriveAll(rows, receiptsDir, readProofReceipt, gitCheck = null) {
  const once = list => [...new Map(list.map(row => [receiptKey(row), row]))];
  const reads = new Map(await Promise.all(once(rows.filter(receiptKey)).map(async ([key, row]) =>
    [key, await readReceipt(await loadReceipt(row, receiptsDir), row, readProofReceipt, receiptsDir)])));
  const derived = rows.map(row => ({row, ...derive(row, reads.get(receiptKey(row)) ?? null)}));
  const graded = derived.filter(d => d.pwg === 'PWG-1').map(d => d.row);
  const checks = new Map(await Promise.all(once(graded).map(async ([key, row]) =>
    [key, gitCheck ? await gitCheck(row, reads.get(key).text, reads.get(key).record) : {ok: false, reason: 'no git check ran'}])));
  return derived.map(d => (d.pwg === 'PWG-1' ? withGitCheck(d, checks.get(receiptKey(d.row))) : d));
}

// ── Rendering ────────────────────────────────────────────────────────────────

const cell = s => String(s).replaceAll('|', String.raw`\|`).replaceAll('\n', ' ');
const label = p => `\`${p}\``;

// The rows that are not theorems, counted by kind, for the census line.
const ungradedKinds = derived => {
  const n = (k, one, many) => { const c = derived.filter(d => d.row.kind === k).length; return `${c} ${c === 1 ? one : many}`; };
  return `${n('engineering', 'engineering proof', 'engineering proofs')}, ${n('demonstration', 'demonstration', 'demonstrations')} and ${n('assumption', 'assumption', 'assumptions')}`;
};

// Render the derived registry as AsciiDoc: a census line (§8.4.7: counts per
// grade with the denominator, never a percentage), then one row per claim.
export function render(derived) {
  for (const d of derived) if (!PWG.has(d.pwg)) throw new Error(`internal: bad pwg ${d.pwg}`);
  const theorems = derived.filter(d => d.row.kind === 'theorem');
  const count = p => theorems.filter(d => d.pwg === p).length;
  const census = ['PWG-1', 'PWG-2ii', 'PWG-2i', 'PWG-3'].map(p => `${count(p)} at \`${p}\``).join(', ') + `, ${count('ungraded')} \`ungraded\`, of ${theorems.length} theorems`;
  const ordered = [...derived].sort((a, b) => (a.row.repo + '#' + a.row.claim).localeCompare(b.row.repo + '#' + b.row.claim, 'en', {numeric: true}));
  const out = [
    '// SPDX-License-Identifier: CC-BY-SA-4.0',
    '// GENERATED by scripts/registry/claims-registry.mjs from docs/atlas/claims/claims.jsonl and',
    '// the receipts it pins; do not hand-edit.',
    '= Claims registry (pilot slice)',
    '',
    'Each row is a claim in its home repository at a pinned commit. The grade is',
    '*derived* here from that repository\'s receipt by the canon reader of',
    `PROOF-POLICY §8.5.1 (\`${READER.repository}\` at \`${READER.commit.slice(0, 12)}\`), never`,
    'assigned (§8.5). A grade is not a discharge (§8.4): `PWG-3` theorems still',
    'owe their Rocq and Lean legs. Status of this slice: accepted in',
    'link:../../decisions/0004-claims-registry.adoc[ADR 0004], ratified by the owner.',
    '',
    `Census: ${census}. ${ungradedKinds(derived)} are listed and not graded (§8.1).`,
    '',
    '[cols="2,1,1,4,3",options="header"]',
    '|===',
    '|Claim |Kind |PWG |Statement (home repository\'s wording) |Why not higher',
    '',
  ];
  for (const d of ordered) {
    const r = d.row;
    const link = `https://github.com/${r.repo}/blob/${r.source_commit}/${r.status_doc}[${r.repo}#${r.claim}]`;
    const at = `at \`${r.source_commit.slice(0, 12)}\`` + (d.evidence && d.evidence !== r.source_commit ? `; the receipt describes \`${d.evidence.slice(0, 12)}\`` : '');
    const names = r.agda ? ` (\`${cell(r.agda.module)}\`: ${r.agda.names.map(n => '`' + cell(n) + '`').join(', ')})` : '';
    const notes = d.reasons.map(cell).join('; ') || '—';
    out.push(`|${link} ${at} |${r.kind} |${label(d.pwg)} |${cell(r.statement)}${names} |${notes}`, '');
  }
  out.push('|===', '');
  return out.join('\n');
}

// ── Entry point ──────────────────────────────────────────────────────────────

async function main() {
  const [cmd, ...args] = process.argv.slice(2);
  if (cmd === 'standards') {
    // For scripts/grade-receipt.sh: check the four pinned files of the
    // standards checkout, then print its path (the generator's RECEIPT_STD).
    await checkerScript();
    console.log(path.resolve(process.env.MATHESIS_STANDARDS));
    return;
  }
  if (!['build', 'check', 'ledger'].includes(cmd)) {
    console.error('usage: claims-registry.mjs build|check|ledger|standards [--receipts-dir DIR] [--note TEXT]');
    process.exit(2);
  }
  const i = args.indexOf('--receipts-dir');
  const receiptsDir = i >= 0 ? path.resolve(args[i + 1]) : null;
  const inventory = await readJsonl(reposFile);
  const rows = validate(await readJsonl(claimsFile), inventory);
  const bridges = validateBridges(await readJsonl(bridgesFile), inventory);
  const admissions = validateAdmissions(await readJsonl(admissionsFile), rows, inventory);
  const gitCheck = receiptsDir ? null : await gitChecker();
  let derived;
  try {
    derived = await deriveAll(rows, receiptsDir, await loadReader(), gitCheck);
  } finally {
    await gitCheck?.cleanup();
  }
  const ledger = validateLedger(await readJsonl(ledgerFile));
  const current = snapshot(rows, admissions, new Map(derived.map(d => [d.row.id, d.pwg])));
  if (cmd === 'ledger') {
    const n = args.indexOf('--note');
    const note = n >= 0 ? args[n + 1] : undefined;
    const add = pending(ledger, current, new Date().toISOString().slice(0, 10), note);
    if (add.length) await writeFile(ledgerFile, [...ledger, ...add].map(e => jcs(e) + '\n').join(''));
    console.log(`theory ledger: ${add.length} new entries, ${ledger.length + add.length} in all`);
    return;
  }
  const views = [[viewFile, render(derived)], [bridgesView, renderBridges(bridges)], [theoryView, renderTheoryIndex(derived, admissions)]];
  if (cmd === 'build') {
    await Promise.all(views.map(([file]) => mkdir(path.dirname(file), {recursive: true})));
    await Promise.all(views.map(([file, body]) => writeFile(file, body)));
    console.log(`WROTE ${path.relative(root, viewFile)} (${rows.length} claims) and ${path.relative(root, bridgesView)} (${bridges.length} bridges) and ${path.relative(root, theoryView)} (${admissions.length} admissions)`);
  } else {
    const committed = await Promise.all(views.map(([file]) => readFile(file, 'utf8').catch(() => '')));
    const stale = views.filter(([, body], i) => committed[i] !== body).map(([file]) => path.relative(root, file));
    if (stale.length) throw new Error(`${stale.join(', ')} stale; run: bun scripts/registry/claims-registry.mjs build`);
    const due = pending(ledger, current, '0000-00-00');
    if (due.length) throw new Error(`docs/theory/ledger.jsonl is behind by ${due.length} entries; run: just theory-ledger`);
    checkAppendOnly(await ledgerOnMain(), await readFile(ledgerFile, 'utf8'));
    console.log(`PASS: claims registry derived from ${new Set(rows.map(r => r.repo + '@' + r.source_commit)).size} pinned source(s); views match (${rows.length} claims, ${bridges.length} bridges, ${admissions.length} admissions); the theory ledger is current and append-only (${ledger.length} entries)`);
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(e => { console.error('ERROR: ' + e.message); process.exit(1); });
}
