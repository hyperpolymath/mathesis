#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# Controls for the golden path (re-anchoring plan WO 2.5): `just test` fails on
# a stale view; `just check-proofs` (a dependency of `just check`, which
# `just test` runs first) fails on a proof that does not check; and it fails
# when a worked cohort example reads a missing value as zero (WO 4.2).
#
# Each control runs in a copy of the working tree, so the repository is never
# changed. The proof control needs agda on PATH (CI runs it in the pinned Guix).
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0

copy() { # a fresh copy of the tracked files
  local d=$t/$1
  mkdir -p "$d"
  (cd "$root" && git ls-files -z | xargs -0 cp --parents -t "$d")
  echo "$d"
}

expect_fail() { # name dir recipe want
  local name=$1 dir=$2 recipe=$3 want=$4 out
  if out=$(cd "$dir" && just "$recipe" 2>&1); then
    echo "FAIL: $name: just $recipe passed"; fail=1
  elif [[ "$out" != *"$want"* ]]; then
    printf 'FAIL: %s: just %s failed for another reason:\n%s\n' "$name" "$recipe" "$(tail -5 <<<"$out")"; fail=1
  else
    echo "PASS: $name: just $recipe fails"
  fi
}

# A stale view: the committed catalogue no longer matches the census rows.
d=$(copy stale)
echo '* a row that no census wrote' >> "$d/docs/atlas/generated/catalogue.adoc"
expect_fail "stale catalogue" "$d" test "a row that no census wrote"

# A proof that does not check: a gated Agda module gains a type error.
d=$(copy proof)
printf '\nbroken : Set\nbroken = Set\n' >> "$d/verification/proofs/agda/FeatureReachability.agda"
expect_fail "failing proof" "$d" check-proofs "FeatureReachability.agda"

# A missing value read as zero (re-anchoring plan WO 4.2): the worked example
# says that the closing cash of P4, which depends on a missing input, is 0.
# The generated Agda check then fails, because the model keeps it missing.
d=$(copy missing)
f="$d/applied-systems/finance/cohort-economics/examples/approximate.jsonl"
grep -qF '{"evidence_status":"missing","id":"closing","kind":"expected","period":"P4","value":null}' "$f"
sed -i 's/{"evidence_status":"missing","id":"closing","kind":"expected","period":"P4","value":null}/{"evidence_status":"illustrative","id":"closing","kind":"expected","period":"P4","value":0}/' "$f"
(cd "$d" && just --quiet applied-build >/dev/null)
expect_fail "missing read as zero" "$d" check-proofs "Applied/Example/Approximate.agda FAIL"

# A receipt report outlives no failed run: a report left by an earlier passing
# run is removed when a later run fails, even when it fails at once because its
# prover is not on PATH. The PATH holds only the tools the script needs before
# its toolchain check, so no prover is on it.
bin=$t/report-bin; reports=$t/reports
mkdir -p "$bin" "$reports"
for tool in bash dirname mkdir rm; do ln -s "$(type -P "$tool")" "$bin/$tool"; done
for prover in agda coq lean4 idris2; do
  printf 'an earlier PASS report\n' >"$reports/$prover"
  if PATH=$bin PROOF_REPORT_DIR=$reports "$bin/bash" "$root/scripts/check-proofs.sh" "$prover" >/dev/null 2>&1; then
    echo "FAIL: stale report: check-proofs.sh $prover passed with no prover on PATH"; fail=1
  elif [ -e "$reports/$prover" ]; then
    echo "FAIL: stale report: a failed $prover run left the earlier report"; fail=1
  else
    echo "PASS: stale report: a failed $prover run removes the earlier report"
  fi
done

# "axioms: none" is a finding of an audit, never its absence. Idris2 has no axiom
# audit here, so a passing idris2 run writes no receipt report and fails when
# one is asked for: here a gated module that uses believe_me, and an idris2 on
# PATH that passes it. Without PROOF_REPORT_DIR the same run passes, so the
# refusal comes from the report alone.
d=$(copy unaudited)
mkdir -p "$d/verification/proofs/idris2" "$t/idris-bin" "$t/idris-reports"
printf 'module Planted\nplanted : Nat\nplanted = believe_me ()\n' >"$d/verification/proofs/idris2/Planted.idr"
printf 'verification/proofs/idris2|Planted.idr|gated| control\n' >"$d/verification/proofs/idris2/MANIFEST"
printf '#!/bin/sh\n[ "$1" = --version ] && echo "Idris 2, version 0.7.0"\nexit 0\n' >"$t/idris-bin/idris2"
chmod +x "$t/idris-bin/idris2"
if ! PATH="$t/idris-bin:$PATH" bash "$d/scripts/check-proofs.sh" idris2 >/dev/null 2>&1; then
  echo "FAIL: unaudited report: the control idris2 run fails without a report directory"; fail=1
elif out=$(PATH="$t/idris-bin:$PATH" PROOF_REPORT_DIR="$t/idris-reports" bash "$d/scripts/check-proofs.sh" idris2 2>&1); then
  echo "FAIL: unaudited report: an idris2 run with no axiom audit passed with a report"; fail=1
elif [ -e "$t/idris-reports/idris2" ] || [[ "$out" != *"no axiom audit inspected Planted.idr"* ]]; then
  printf 'FAIL: unaudited report: wrote a report, or failed for another reason:\n%s\n' "$(tail -3 <<<"$out")"; fail=1
else
  echo "PASS: unaudited report: an idris2 run writes no 'axioms: none' report"
fi

# A report is written whole or not at all. A lean on PATH passes 60 gated
# modules and their audits, so the report runs past 4 KiB while every other file
# the run writes stays under it. Capped at 4 KiB, with SIGXFSZ ignored so that
# the write fails rather than kills, the run must fail and leave no report under
# any name. Uncapped, the same run must write the whole report.
d=$(copy partial)
lean_dir="$d/verification/proofs/lean4"
rm -f "$lean_dir"/*.lean
{ echo '# control: 60 gated modules'
  for i in $(seq -w 1 60); do echo "verification/proofs/lean4|M$i.lean|gated| control"; touch "$lean_dir/M$i.lean"; done
} >"$lean_dir/MANIFEST"
mkdir -p "$t/lean-bin" "$t/lean-capped" "$t/lean-whole"
# The control lean follows the gate's two-step audit: `lean -o FILE src`
# writes the .olean, and `lean --run MathesisGateAudit.lean M` prints the one
# GATE-AUDIT-DONE line (theorems, definitions, bad) that the audit reads.
printf '#!/bin/sh\n[ "$1" = --version ] && { echo "Lean (version 4.29.0, control)"; exit 0; }\n[ "$1" = -o ] && { echo control >"$2"; exit 0; }\n[ "$1" = --run ] && { echo "GATE-AUDIT-DONE 1 0 0"; exit 0; }\nexit 0\n' >"$t/lean-bin/lean"
chmod +x "$t/lean-bin/lean"
if out=$( (trap '' XFSZ; ulimit -f 4; PATH="$t/lean-bin:$PATH" PROOF_REPORT_DIR="$t/lean-capped" bash "$d/scripts/check-proofs.sh" lean4) 2>&1); then
  echo "FAIL: partial report: a run whose report write failed passed"; fail=1
elif [ -n "$(ls -A "$t/lean-capped")" ] || [[ "$out" != *"could not be written whole"* ]]; then
  printf 'FAIL: partial report: left %s, or failed for another reason:\n%s\n' "$(ls -A "$t/lean-capped" | tr '\n' ' ')" "$(tail -3 <<<"$out")"; fail=1
elif ! PATH="$t/lean-bin:$PATH" PROOF_REPORT_DIR="$t/lean-whole" bash "$d/scripts/check-proofs.sh" lean4 >/dev/null 2>&1 ||
     [ "$(wc -c <"$t/lean-whole/lean4")" -le 4096 ] || ! grep -q '; M60.lean: axioms: none' "$t/lean-whole/lean4"; then
  echo "FAIL: partial report: the uncapped control run did not write a whole report over 4 KiB"; fail=1
else
  echo "PASS: partial report: a report whose write fails is never left under any name"
fi

exit "$fail"
