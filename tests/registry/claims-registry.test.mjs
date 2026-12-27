// SPDX-License-Identifier: MPL-2.0
// SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
//
// Hermetic tests of the claims registry. The grades come from the canon reader
// (PROOF-POLICY §8.5.1), so the tests need it: set MATHESIS_STANDARDS to a
// checkout of metadatastician/standards at READER.commit. Without it they fail.
import {test, expect, beforeAll} from 'bun:test';
import {readFileSync, mkdtempSync, mkdirSync, writeFileSync, copyFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {isClaimId, validate, loadReader, derive, deriveAll, withGitCheck, findTool, gitChecker, checkerScript, importedRepositories, render, READER, CHECKER, GENERATOR, CHECKER_IMAGES, PINNED_FILES} from '../../scripts/registry/claims-registry.mjs';
import {parseJsonl} from '../../scripts/atlas/census-atlas.mjs';
import {readerWithList} from './reader-with-list.mjs';

const rows = parseJsonl(readFileSync(new URL('../../docs/atlas/claims/claims.jsonl', import.meta.url), 'utf8'));
const inventory = parseJsonl(readFileSync(new URL('../../docs/atlas/census/repos.jsonl', import.meta.url), 'utf8'));

test('both Proven demonstrations survive regeneration from the claim inventory', () => {
  for (const claim of ['ABI-LC-D1', 'ABI-PATH-D1']) {
    const matches = rows.filter(row => row.id === 'hyperpolymath/proven#' + claim);
    expect(matches).toHaveLength(1);
    expect(matches[0].kind).toBe('demonstration');
    expect(matches[0].agda).toBeNull();
    expect(matches[0].receipt?.path).toMatch(/^verification\/receipts\/.+\/engineering\.json$/);
  }
});

const commit = 'a'.repeat(40);
const theorem = {id: 'o/r#T-1', repo: 'o/r', claim: 'T-1', kind: 'theorem', statement: 'a statement of some length',
  status_doc: 'PROOF-STATUS.adoc', source_commit: commit, agda: {module: 'M', names: ['t']}, receipt: null};
const inv = [{full_name: 'o/r', visibility: 'public'}];

// The pinned reader with the pinned checker-image list, and the same reader with
// the fixture's illustrative images added to its list (§8.2).
let readProofReceipt, readWithFixtureList;
beforeAll(async () => {
  readProofReceipt = await loadReader();
  readWithFixtureList = await readerWithList(['agda', 'rocq', 'lean'].map(p => [p, `example/${p}@sha256:${'d'.repeat(64)}`, p]));
});

// A receipt in the §8.5.1 shape (the proof-receipt profile of praxis-deed).
// `rocq` and `lean` are leg states, or null for no leg; `*At` is the commit of
// that leg's current receipt.
const fixture = ({repo = 'o/r', pwg = 'PWG-3', invocation = 'agda --safe --without-K --cubical-compatible M.agda',
  rocq = null, lean = null, rocqAt = commit, leanAt = commit, image = false} = {}) => {
  // Each current receipt lists its inputs (standards e5a39d7): one manifest line,
  // the digest of that manifest, and an empty axioms clause. With `image`, each
  // receipt also names a digest-pinned image, which PWG-1 needs (§8.2, standards#1625).
  const run = (prover, at, inv) => {
    const line = `${'c'.repeat(64)}  ${prover}/M\n`;
    const digest = createHash('sha256').update(line).digest('hex');
    const img = image ? ` :image "example/${prover}@sha256:${'d'.repeat(64)}"` : '';
    return `      (receipt :run "ci" :commit "${at}" :checker "${prover}"${img} :invocation "${inv}"\n` +
      `               :inputs-sha256 "${digest}" :state current (axioms)\n` +
      `               (inputs-manifest (file :path "${prover}/M" :sha256 "${'c'.repeat(64)}"))))\n`;
  };
  const leg = (prover, state, at) => state === null ? '' :
    `    (leg :prover ${prover} :route re-proved :token proven :state ${state}\n` + run(prover, at, `${prover} M`);
  return ';; SPDX-License-Identifier: CC-BY-SA-4.0\n(praxis-deed\n  :schema-version "1.0.0"\n' +
    `  :canonical-name "fixture-receipt"\n  :profile proof-receipt\n  :repository "${repo}"\n  :source-commit "${commit}"\n` +
    `  (claim :id "T-1" :pwg ${pwg} :foundation-diverse #f\n` +
    '    (leg :prover agda :route source :token proven :state AGDA-VERIFIED\n' + run('agda', commit, invocation) +
    leg('rocq', rocq, rocqAt) + leg('lean', lean, leanAt) + '))\n';
};
// Read a fixture as deriveAll does: {record} or {refusal}. The fixture's images
// are on the test's list; `canon` reads with the pinned list instead.
const read = (text, reader = readWithFixtureList) => {
  try { return {record: reader(text, 'fixture_praxis.deed')}; } catch (e) { return {refusal: String(e)}; }
};
const canon = text => read(text, readProofReceipt);

test('the committed registry validates against the census inventory', () => {
  expect(validate(rows, inventory).length).toBe(rows.length);
  expect(rows.every(r => !('pwg' in r) && !('grade' in r))).toBe(true); // grades are derived, never stored
});

test('validation fails closed', () => {
  expect(() => validate([theorem, theorem], inv)).toThrow(/Duplicate/);
  expect(() => validate([{...theorem, source_commit: 'abc'}], inv)).toThrow(/40 lowercase hex/);
  expect(() => validate([{...theorem, kind: 'machine-verified'}], inv)).toThrow(/Unknown kind/);
  expect(() => validate([{...theorem, agda: null}], inv)).toThrow(/Agda module/);
  expect(() => validate([{...theorem, id: 'o/r#X'}], inv)).toThrow(/repo#claim/);
  // A claim must survive the view, where its id is a link's text in a table row.
  for (const claim of ['A]B', 'A|B', 'A#B', 'A B', ''])
    expect(() => validate([{...theorem, id: `o/r#${claim}`, claim}], inv)).toThrow(/invalid claim id/);
  for (const claim of ['N-7.1', 'THY-1-A', 'C-4a'])
    expect(validate([{...theorem, id: `o/r#${claim}`, claim}], inv)).toHaveLength(1);
  expect(() => validate([theorem], [{full_name: 'o/r', visibility: 'private'}])).toThrow(/Nonpublic/);
  expect(() => validate([{...theorem, receipt: {path: 'x', sha256: 'nope'}}], inv)).toThrow(/sha256/);
  const home = {...theorem, id: 'hyperpolymath/mathesis#T-1', repo: 'hyperpolymath/mathesis', shelf: 'theory'};
  const homeInv = [{full_name: 'hyperpolymath/mathesis', visibility: 'public'}];
  expect(validate([home], homeInv)).toHaveLength(1);
  expect(validate([{...home, shelf: 'applied'}], homeInv)).toHaveLength(1);
  expect(() => validate([{...home, shelf: undefined}], homeInv)).toThrow(/theory or the applied shelf/);
  expect(() => validate([{...home, shelf: 'lab'}], homeInv)).toThrow(/theory or the applied shelf/);
  expect(() => validate([{...theorem, shelf: 'theory'}], inv)).toThrow(/Only a home theorem names a shelf/);
});

// ADR 0004: a record has exactly the listed fields and holds no grade, token,
// leg or flag. Each of these rows was accepted before validate() was closed.
test('validation is closed over the ADR 0004 field set', () => {
  for (const extra of [{pwg: 'PWG-1'}, {grade: 'PWG-1'}, {token: 'proven'}, {legs: []}, {leg: 'rocq'},
    {flags: ['--safe']}, {foundation_diverse: true}, {nonsense: 42}]) {
    expect(() => validate([{...theorem, ...extra}], inv)).toThrow(/Unknown field/);
  }
  expect(() => validate([{...theorem, agda: {module: 'M', names: ['t'], pwg: 'PWG-1'}}], inv)).toThrow(/Unknown agda field/);
  const receipt = {path: 'verification/receipts/x_praxis.deed', sha256: 'b'.repeat(64)};
  expect(validate([{...theorem, receipt}], inv)).toHaveLength(1);
  expect(() => validate([{...theorem, receipt: {...receipt, pwg: 'PWG-1'}}], inv)).toThrow(/Unknown receipt field/);
  const {status_doc: _, ...missing} = theorem;
  expect(() => validate([missing], inv)).toThrow(/Missing or invalid status_doc/);
  // The view puts the path in a link's target, so it holds only what survives there.
  for (const status_doc of ['', 'docs/P[old].adoc', 'docs/a b.adoc', 'docs/x|y.adoc', 'a#b.adoc', '../x.adoc', '/abs.adoc', 'a//b.adoc', './x.adoc'])
    expect(() => validate([{...theorem, status_doc}], inv)).toThrow(/Missing or invalid status_doc/);
  for (const status_doc of ['PROOF-STATUS.adoc', 'docs/status/PROOF-STATUS.adoc', 'v1.2/notes_x.adoc'])
    expect(validate([{...theorem, status_doc}], inv)).toHaveLength(1);
});

test('only the pinned reader is loaded', async () => {
  const dir = mkdtempSync(path.join(tmpdir(), 'reader-'));
  mkdirSync(path.join(dir, path.dirname(READER.path)), {recursive: true});
  copyFileSync(path.join(process.env.MATHESIS_STANDARDS, READER.path), path.join(dir, READER.path));
  // The reader reads the checker-image list beside it, so a layout without it is refused.
  await expect(loadReader(dir)).rejects.toThrow(/proof-checker-images\.json/);
  mkdirSync(path.join(dir, path.dirname(CHECKER_IMAGES.path)), {recursive: true});
  copyFileSync(path.join(process.env.MATHESIS_STANDARDS, CHECKER_IMAGES.path), path.join(dir, CHECKER_IMAGES.path));
  expect(typeof await loadReader(dir)).toBe('function');
  writeFileSync(path.join(dir, READER.path), readFileSync(path.join(dir, READER.path), 'utf8') + '\n// changed\n');
  await expect(loadReader(dir)).rejects.toThrow(/not the pinned canon reader/);
  await expect(loadReader('')).rejects.toThrow(/set MATHESIS_STANDARDS/);
});

test('the grade is the one the reader derives (§8.2)', () => {
  expect(derive(theorem, read(fixture())).pwg).toBe('PWG-3');
  expect(derive(theorem, read(fixture({pwg: 'PWG-2i', rocq: 'RECONCILED'}))).pwg).toBe('PWG-2i');
  // Both legs current, but one receipt names another commit: not PWG-1.
  const two = derive(theorem, read(fixture({pwg: 'PWG-2ii', rocq: 'RECONCILED', lean: 'RECONCILED', leanAt: 'b'.repeat(40)})));
  expect(two.pwg).toBe('PWG-2ii');
  expect(two.reasons.join()).toContain('the reader derives PWG-2ii');
  const one = derive(theorem, read(fixture({pwg: 'PWG-1', rocq: 'RECONCILED', lean: 'RECONCILED', image: true})));
  expect(one).toEqual({pwg: 'PWG-1', reasons: [], evidence: commit});
  // The same witnesses with no checker image give PWG-2ii, so a recorded PWG-1 is refused.
  expect(derive(theorem, read(fixture({pwg: 'PWG-2ii', rocq: 'RECONCILED', lean: 'RECONCILED'}))).pwg).toBe('PWG-2ii');
  const noImage = derive(theorem, read(fixture({pwg: 'PWG-1', rocq: 'RECONCILED', lean: 'RECONCILED'})));
  expect(noImage.pwg).toBe('ungraded');
  expect(noImage.reasons.join()).toMatch(/records :pwg PWG-1, but its legs and receipts support PWG-2ii/);
  // Under the pinned list the fixture's images are not listed (§8.2): the same
  // receipt supports PWG-2ii, so its recorded PWG-1 is refused.
  const unlisted = derive(theorem, canon(fixture({pwg: 'PWG-1', rocq: 'RECONCILED', lean: 'RECONCILED', image: true})));
  expect(unlisted.pwg).toBe('ungraded');
  expect(unlisted.reasons.join()).toMatch(/records :pwg PWG-1, but its legs and receipts support PWG-2ii/);
  expect(derive(theorem, canon(fixture({pwg: 'PWG-2ii', rocq: 'RECONCILED', lean: 'RECONCILED', image: true}))).pwg).toBe('PWG-2ii');
});

test('a receipt the reader refuses is ungraded, with the reader\'s reason', () => {
  // A recorded grade the legs do not support (§8.4 drift).
  const drift = derive(theorem, read(fixture({pwg: 'PWG-2i'})));
  expect(drift.pwg).toBe('ungraded');
  expect(drift.reasons.join()).toMatch(/^the canon reader refuses the receipt: .*records :pwg PWG-2i, but its legs and receipts support PWG-3/);
  // The pre-§8 shape is not a proof receipt.
  const legacy = derive(theorem, read(';; SPDX-License-Identifier: CC-BY-SA-4.0\n(praxis-deed\n  :schema-version "1.0.0"\n  (claim :id "T-1" :token "proven" :grade "grade-3"))\n'));
  expect(legacy.pwg).toBe('ungraded');
  expect(legacy.reasons.join()).toContain('the canon reader refuses the receipt');
  // Without the canonical invocation the Agda leg does not count.
  const noFlag = derive(theorem, read(fixture({pwg: 'ungraded', invocation: 'agda --safe --without-K M.agda'})));
  expect(noFlag.pwg).toBe('ungraded');
});

test('each other reason a grade is withheld', () => {
  expect(derive(theorem, null).reasons.join()).toContain('no machine receipt');
  expect(derive({...theorem, claim: 'T-9'}, read(fixture())).reasons.join()).toContain('absent');
  expect(derive({...theorem, kind: 'demonstration'}, read(fixture())).pwg).toBe('ungraded');
  expect(derive(theorem, read(fixture({repo: 'o/other'}))).reasons.join()).toContain('for o/other, not o/r');
});

test('deriveAll reads each receipt once, and refuses a receipt that does not match its pinned digest', async () => {
  const dir = mkdtempSync(path.join(tmpdir(), 'registry-'));
  const text = fixture();
  mkdirSync(path.join(dir, `o__r@${commit}`), {recursive: true});
  writeFileSync(path.join(dir, `o__r@${commit}`, 'r_praxis.deed'), text);
  const good = {...theorem, receipt: {path: 'r_praxis.deed', sha256: createHash('sha256').update(text).digest('hex')}};
  expect((await deriveAll([good], dir, readProofReceipt))[0].pwg).toBe('PWG-3');
  await expect(deriveAll([{...good, receipt: {path: 'r_praxis.deed', sha256: 'b'.repeat(64)}}], dir, readProofReceipt)).rejects.toThrow(/digest mismatch/);
  // Each row is checked against its own pin: a second row with a wrong digest for
  // the same receipt is not hidden behind the first.
  await expect(deriveAll([good, {...good, id: 'o/r#T-1b', receipt: {path: 'r_praxis.deed', sha256: 'b'.repeat(64)}}], dir, readProofReceipt)).rejects.toThrow(/digest mismatch/);
});

test('the view is a census with its denominator, never a percentage, and is deterministic', () => {
  const ds = [{row: theorem, pwg: 'PWG-3', reasons: []},
              {row: {...theorem, id: 'o/r#T-2', claim: 'T-2'}, pwg: 'ungraded', reasons: ['x']}];
  const v = render(ds);
  expect(v).toContain('1 at `PWG-3`');
  expect(v).toContain('1 `ungraded`, of 2 theorems');
  expect(v).not.toMatch(/\d+(\.\d+)?\s*%/);
  expect(render([...ds].reverse())).toEqual(v);
});

test('a row names the commit that its receipt describes when it differs from the pin', () => {
  const at = 'c'.repeat(40);
  const v = render([{row: {...theorem, source_commit: at}, pwg: 'PWG-1', reasons: [], evidence: commit}]);
  expect(v).toContain(`at \`${at.slice(0, 12)}\`; the receipt describes \`${commit.slice(0, 12)}\``);
  expect(render([{row: theorem, pwg: 'PWG-1', reasons: [], evidence: commit}])).not.toContain('the receipt describes');
});

test('a PWG-1 is catalogued only when the git checks of §8.5.3 hold', async () => {
  const one = derive(theorem, read(fixture({pwg: 'PWG-1', rocq: 'RECONCILED', lean: 'RECONCILED', image: true})));
  expect(withGitCheck(one, {ok: true})).toEqual(one);
  const capped = withGitCheck(one, {ok: false, reason: 'the source commit is not on origin/main'});
  expect(capped.pwg).toBe('PWG-2ii');
  expect(capped.reasons.join()).toContain('§8.5.3 git checks: the source commit is not on origin/main; catalogued without PWG-1');
  const three = derive(theorem, read(fixture()));
  expect(withGitCheck(three, {ok: false, reason: 'x'})).toEqual(three);
  // deriveAll runs the check once per receipt, and with no check it catalogues no PWG-1.
  const dir = mkdtempSync(path.join(tmpdir(), 'registry-'));
  const text = fixture({pwg: 'PWG-1', rocq: 'RECONCILED', lean: 'RECONCILED', image: true});
  mkdirSync(path.join(dir, `o__r@${commit}`), {recursive: true});
  writeFileSync(path.join(dir, `o__r@${commit}`, 'r_praxis.deed'), text);
  const row = {...theorem, receipt: {path: 'r_praxis.deed', sha256: createHash('sha256').update(text).digest('hex')}};
  let calls = 0;
  const ok = async () => { calls += 1; return {ok: true}; };
  const both = await deriveAll([row, {...row, id: 'o/r#T-1b'}], dir, readWithFixtureList, ok);
  expect(both.map(d => d.pwg)).toEqual(['PWG-1', 'PWG-1']);
  expect(calls).toBe(1);
  expect((await deriveAll([row], dir, readWithFixtureList))[0].pwg).toBe('PWG-2ii');
});

test('git and bash run only from an absolute directory of PATH', () => {
  expect(path.isAbsolute(findTool('bash'))).toBe(true);
  expect(() => findTool('bash', {PATH: 'relative/bin'})).toThrow(/not found in an absolute directory/);
});

test('a git check that cannot run gives a failed result, not a crash', async () => {
  const check = await gitChecker();
  const saved = process.env.PATH;
  process.env.PATH = '';
  try {
    const r = await check({...theorem, receipt: {path: 'r_praxis.deed', sha256: 'a'.repeat(64)}}, fixture());
    expect(r.ok).toBe(false);
    expect(r.reason).toMatch(/could not clone o\/r: git not found in an absolute directory of PATH/);
  } finally {
    process.env.PATH = saved;
    await check.cleanup();
  }
});

test('the checker runs only beside the pinned canon reader and generator', async () => {
  const std = mkdtempSync(path.join(tmpdir(), 'mathesis-std-'));
  for (const [rel] of PINNED_FILES) {
    mkdirSync(path.dirname(path.join(std, rel)), {recursive: true});
    copyFileSync(path.join(process.env.MATHESIS_STANDARDS, rel), path.join(std, rel));
  }
  expect(await checkerScript(std)).toBe(path.resolve(std, CHECKER.path));
  // scripts/grade-receipt.sh sources the generator, so a changed one is refused too.
  writeFileSync(path.join(std, GENERATOR.path), '# changed\n', {flag: 'a'});
  await expect(checkerScript(std)).rejects.toThrow(/proof-receipt\.sh is not the pinned file/);
  copyFileSync(path.join(process.env.MATHESIS_STANDARDS, GENERATOR.path), path.join(std, GENERATOR.path));
  expect(await checkerScript(std)).toBe(path.resolve(std, CHECKER.path));
  // The reader reads the checker-image list beside it (§8.2), so a changed list is refused.
  writeFileSync(path.join(std, CHECKER_IMAGES.path), '\n', {flag: 'a'});
  await expect(checkerScript(std)).rejects.toThrow(/proof-checker-images\.json is not the pinned file/);
  await expect(loadReader(std)).rejects.toThrow(/is not the pinned checker-image list/);
  copyFileSync(path.join(process.env.MATHESIS_STANDARDS, CHECKER_IMAGES.path), path.join(std, CHECKER_IMAGES.path));
  expect(await checkerScript(std)).toBe(path.resolve(std, CHECKER.path));
  writeFileSync(path.join(std, READER.path), '// changed\n', {flag: 'a'});
  await expect(checkerScript(std)).rejects.toThrow(/is not the pinned file/);
});

// A claim's repository is named by GitHub's own rule: the registry makes a
// github.com link and a clone URL from it.
test('a claim id names a GitHub repository by GitHub\'s own rule', () => {
  expect(isClaimId('hyperpolymath/resource-algebra#C-1')).toBe(true);
  for (const id of ['../..#C-1', 'o/..#C-1', 'o_x/r#C-1', 'o#C-1', '#C-1', 'o/r#']) expect(isClaimId(id)).toBe(false);
});

test('the git check gets a clone of every repository a receipt imports', () => {
  const record = {claims: [
    {legs: [{receipts: [{imports: [{repository: 'b/two'}, {repository: 'a/one'}]}]}]},
    {legs: [{receipts: [{imports: [{repository: 'a/one'}]}, {imports: []}]}]},
  ]};
  expect(importedRepositories(record)).toEqual(['a/one', 'b/two']);
  expect(importedRepositories(null)).toEqual([]);
  expect(importedRepositories({claims: [{legs: [{receipts: [{imports: [{repository: 7}]}]}]}]})).toEqual([]);
});

test('an imported repository that is not OWNER/REPO is refused before any clone', async () => {
  const check = await gitChecker();
  try {
    for (const repository of ['a/../../x', '../x', 'a/b/c', 'a']) {
      const r = await check({...theorem, receipt: {path: 'r_praxis.deed', sha256: 'a'.repeat(64)}}, fixture(),
        {imports: [{repository}]});
      expect(r.ok).toBe(false);
      expect(r.reason).toBe(`import ${JSON.stringify(repository)} is not OWNER/REPO`);
    }
  } finally {
    await check.cleanup();
  }
});

// ADR 0004, amendment 2026-12-07 (owner ruling): an engineering proof is its
// own kind. It validates without Agda names, and with them (an Agda statement
// about the home repository's own functions); it is never graded, whatever its
// receipt derives; and the census counts it apart from the theorems.
test('an engineering proof is listed, never graded, and kept out of the theorem census', () => {
  const eng = {...theorem, id: 'o/r#E-1', claim: 'E-1', kind: 'engineering'};
  expect(validate([eng, {...eng, id: 'o/r#E-2', claim: 'E-2', agda: null}], inv)).toHaveLength(2);
  expect(() => validate([{...eng, shelf: 'theory'}], inv)).toThrow(/Only a home theorem names a shelf/);
  const accepted = derive({...eng, claim: 'T-1'}, read(fixture({pwg: 'PWG-3'})));
  expect(accepted.pwg).toBe('ungraded');
  expect(accepted.reasons).toEqual(['engineering proof: §5 tokens only, never graded (§8.1)']);
  const refused = derive(eng, read(fixture({pwg: 'PWG-1'})));
  expect(refused.pwg).toBe('ungraded');
  expect(refused.reasons[1]).toContain('the canon reader refuses the receipt');
  const view = render([{row: theorem, pwg: 'PWG-3', reasons: []}, {row: eng, ...accepted}]);
  expect(view).toContain('0 `ungraded`, of 1 theorems. 1 engineering proof, 0 demonstrations and 0 assumptions are listed and not graded (§8.1).');
  expect(view).toContain('|engineering |`ungraded` |');
});
