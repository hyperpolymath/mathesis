// SPDX-License-Identifier: MPL-2.0
// SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
//
// scripts/receipt-reported.sh turns a gate's report into one ledger field. The
// receipt writes that field on one deed line, which the canon reader holds to
// 998 octets, so the field must not grow with the number of gated modules, and
// an audit it cannot read must stop it.
import {test, expect} from 'bun:test';
import {mkdtempSync, writeFileSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';

const script = new URL('../../scripts/receipt-reported.sh', import.meta.url).pathname;
const run = (text) => {
  const dir = mkdtempSync(path.join(tmpdir(), 'reported-'));
  try {
    writeFileSync(path.join(dir, 'r'), text);
    const p = Bun.spawnSync(['bash', script, path.join(dir, 'r')]);
    return {code: p.exitCode, out: p.stdout.toString(), err: p.stderr.toString()};
  } finally { rmSync(dir, {recursive: true}); }
};
// The summaries check-proofs.sh writes (AUDIT_SUMMARY).
const COQ = 'coqchk -o: no axiom, type-in-type, unsafe (co)fixpoint or assumed positivity in the library or its import cone; Print Assumptions: closed under the global context for';
const summary = {
  agda: n => `postulates: none in the ${n} first-party module(s) of the import cone`,
  coq: n => `${COQ} ${n} declaration(s)`,
  lean4: n => `axioms: none for ${n} theorem(s) and ${2 * n} definition(s) with a source range`,
};
const report = (gate, ns, axioms = 'none') =>
  `${gate} 1.2.3\n${axioms}\ncheck-proofs.sh ${gate}: RESULT: PASS${ns.map((n, i) => `; Dir/M${i}.x: ${summary[gate](n)}`).join('')}\n`;

test('each gate: the totals of every module, on one line', () => {
  expect(run(report('agda', [1, 3, 6])).out).toBe('check-proofs.sh agda: RESULT: PASS; postulates: none in the first-party import cone of any of the 3 gated module(s)\n');
  expect(run(report('coq', [11, 172])).out).toBe(`check-proofs.sh coq: RESULT: PASS; ${COQ} 183 declaration(s) in 2 gated module(s)\n`);
  expect(run(report('lean4', [8, 137])).out).toBe('check-proofs.sh lean4: RESULT: PASS; axioms: none for 145 theorem(s) and 290 definition(s) with a source range in 2 gated module(s)\n');
});

test('a shelf of 60 modules still fits one deed line', () => {
  for (const gate of ['agda', 'coq', 'lean4']) {
    const text = report(gate, Array(60).fill(999));
    expect(text.length).toBeGreaterThan(998);
    const {code, out} = run(text);
    expect(code).toBe(0);
    expect(Buffer.byteLength(out)).toBeLessThan(400);
  }
});

test('refused: an unknown summary, wherever it stands, reported axioms, no module, no pass', () => {
  const good = report('lean4', [8, 137]);
  const cases = [
    [good.replace('axioms: none for 8', 'axioms: propext for 8'), /does not know/],
    [good.replace('axioms: none for 137', 'axioms: propext for 137'), /does not know/],
    [good.replace(/\n$/, '; and more\n'), /does not know/],
    [report('agda', [1]).replace('postulates: none', 'postulates: 1'), /does not know/],
    [report('lean4', [8], 'propext'), /reports axioms: propext/],
    [report('lean4', []), /not the report of a passing/],
    [good.replace('PASS', 'FAIL'), /not the report of a passing/],
    [good + 'a fourth line\n', /not a three-line report/],
  ];
  for (const [text, why] of cases) {
    const {code, out, err} = run(text);
    expect(code).toBe(1);
    expect(out).toBe('');
    expect(err).toMatch(why);
  }
});
