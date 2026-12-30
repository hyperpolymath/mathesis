#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
#
# check-proofs.sh <prover>            prover in: idris2 | lean4 | agda | coq
#
# The single source of truth for "do the <prover> proofs in this repo compile?".
# build/just/proofs.just calls this (`just proof-check-<prover>`), and CI should
# too, so a green local run and a green CI run mean the same thing.
#
# It replaces four separate "checks that could not fail" that let non-compiling
# proofs sit in estate repos for months while every status file said "proved":
#
#   1. `command -v <prover> || { echo SKIP; exit 0; }` — a MISSING TOOLCHAIN
#      reported success.  A gate that cannot run must never report OK: it
#      manufactures false confidence, which is worse than having no gate.
#   2. `<prover> --check <full/path/To/Mod>` — Idris2 (and friends) derive the
#      expected module name from the path they are handed, so a module checked
#      from the wrong directory fails on a name mismatch rather than its real
#      errors, and verdicts invert.  Every module here is checked from its own
#      SOURCE ROOT (declared in the MANIFEST).
#   3. Path-filtered CI that only looked at one directory — nothing checked the
#      rest.  Here, a proof file present on disk but absent from the MANIFEST is
#      an ERROR, so new proofs are gated by default, not by remembering.
#   4. `idris2 --check X && ok` — `idris2 --check` EXITS 0 ON A MISSING IMPORT
#      (verified against 0.7.0) while printing `Error: ...`.  Testing the exit
#      code alone is unsound; for idris2 we require exit 0 AND no `Error:` line.
#
# They share one shape: a null check that emits reassuring text.  If you extend
# this script, the test to apply is not "does it pass?" but "have I watched it
# fail?".
#
# CONVENTION: proofs live under verification/proofs/<prover>/ ; the MANIFEST for
# a prover is verification/proofs/<prover>/MANIFEST, one entry per line:
#
#   <source-root>|<module-path-relative-to-source-root>|gated|quarantine|<note>
#
#     source-root : directory the prover is invoked from, chosen so the module's
#                   declared name matches its path (getting this wrong is hole #2).
#     gated       : MUST compile.  A failure fails this script and CI.
#     quarantine  : known-broken, tracked in docs/status/ROADMAP.adoc.  Must CONTINUE to fail;
#                   if one starts compiling the script fails and tells you to
#                   promote it, so the list cannot rot into a permanent excuse.
#
# Blank lines and lines starting with # are ignored.
#
# Exit: 0 = every gated module compiles AND every quarantined module still fails
#           AND every proof file on disk is listed; 1 = otherwise; 2 = misuse.

set -euo pipefail

PROVER="${1:-}"
case "$PROVER" in
  idris2|lean4|agda|coq) ;;
  *) echo "usage: $(basename "$0") <idris2|lean4|agda|coq>" >&2; exit 2 ;;
esac

# This script lives in <repo-root>/scripts/ ; run everything from the repo root.
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ROOT="$PWD"
PROOF_DIR="verification/proofs/$PROVER"
MANIFEST_FILE="$PROOF_DIR/MANIFEST"

# --- per-prover configuration -------------------------------------------------
# CMD      : executable that must be on PATH (absent => FAIL, never skip).
# EXT      : file extension, for the "unlisted proof" coverage scan.
# ERROR_RE : if non-empty, output must not match it even when the exit code is 0.
#            Only idris2 needs this (its --check exits 0 on a missing import);
#            for lean4 it is a harmless belt-and-braces guard.
case "$PROVER" in
  idris2) CMD=idris2; EXT=idr;  ERROR_RE='^Error:' ;;
  lean4)  CMD=lean;   EXT=lean; ERROR_RE='error:'  ;;
  agda)   CMD=agda;   EXT=agda; ERROR_RE=''        ;;
  coq)    CMD=coqc;   EXT=v;    ERROR_RE=''        ;;
esac

# --- Rocq: only the libraries this run compiles, and no search path from the
# environment. Every gated and quarantined Rocq module is copied, in MANIFEST
# order, into a private staging tree (COQ_STAGE, made below) and compiled
# there, so the only first-party libraries a module can Require are those
# compiled earlier in this run from MANIFEST-listed sources. Before
# 2026-12-30 the gate compiled in place and trusted any compiled library
# already beside the sources: a stale .vo of a quarantined module, a stale
# .vo of a module listed later, and a .vo with no source each let a theorem
# pass for a statement its sources do not prove (measured, 8.18). coqc also
# finds libraries and plugins through the environment: findlib's OCAMLPATH and
# OCAMLFIND_CONF (an ML plugin that rewrote the audit output passed
# definitional UIP, measured 2026-12-30), COQPATH, and the coq directory under
# XDG_DATA_HOME (by default ~/.local/share) and each XDG_DATA_DIRS entry (a
# library there was Required, measured 2026-12-30); and it runs the user's
# coqrc unless given -q. So every coqc and coqchk call of the Rocq lane runs
# under coq_env, with -q for coqc. coqc still finds its own plugins: it adds
# the directory that holds its coq-core (measured with an empty findlib
# configuration, Debian 8.18; not yet run on the Guix pin).
COQ_STAGE=""; COQ_EMPTY=""
coq_env() {
  env -u OCAMLPATH -u OCAMLFIND_CONF -u COQPATH \
    XDG_DATA_HOME="$COQ_EMPTY" XDG_DATA_DIRS="$COQ_EMPTY" "$@"
}

check_one() {
  # $1 source-root (rel to ROOT), $2 module (rel to source-root).
  # Sets LAST_OUT to the tool output on failure; returns 0 iff the module compiles.
  local root="$1" rel="$2" out rc
  set +e
  case "$PROVER" in
    idris2) out="$(cd "$ROOT/$root" && idris2 --check "$rel" 2>&1)"; rc=$? ;;
    lean4)  out="$(cd "$ROOT/$root" && lean          "$rel" 2>&1)"; rc=$? ;;
    agda)   out="$(cd "$ROOT/$root" && agda --safe --without-K --cubical-compatible "$rel" 2>&1)"; rc=$? ;;
    coq)    out="$(cd "$COQ_STAGE/$root" && coq_env coqc -q "$rel" 2>&1)"; rc=$? ;;
  esac
  set -e
  if [ "$rc" -eq 0 ] && { [ -z "$ERROR_RE" ] || ! grep -qE "$ERROR_RE" <<<"$out"; }; then
    LAST_OUT=""; return 0
  fi
  LAST_OUT="$out"; return 1
}

# --- axiom audit: a gated module must also be free of axioms -------------------
# Compiling is not enough (re-anchoring plan WO 1.3): coqc accepts `Admitted`
# and lean accepts `sorry`; both name the gap only in their axiom reports. So a
# gated module that compiles is audited as well, and fails if its axiom report
# names an axiom. PROOF-POLICY §8.4: axioms travel with the grade.
#   agda : the first-party modules of the import cone that Agda itself reports
#          go through scan-postulates.sh (the reference gate of januskey).
#   coq  : two checks, both required.
#          (1) coqchk -o, Rocq's independent kernel checker, re-checks the
#          compiled library and its whole import cone (the standard library
#          included) and lists every assumption in it: axioms (an Admitted
#          proof is one), type-in-type, unsafe (co)fixpoints and assumed
#          positivity. Each list must be <none>, and Set predicative. This
#          reads the compiled library, not the source text, so no spelling
#          escapes it: Local, #[local], Program, Instance, a nested Module,
#          an unused Axiom and a guard bypass were each caught (measured
#          2026-11-17; the text matcher alone passed an unused
#          `Local Definition planted : False. Admitted.`).
#          coqchk does not report definitional UIP: for a library that
#          declares an SProp inductive under `Set Definitional UIP` and uses
#          it, its summary lists no assumption (measured 2026-12-30, 8.18).
#          Nor does it report an Admitted inside a functor body that is never
#          applied (measured 2026-12-30, 8.18: "Axioms: <none>"); check (2)
#          refuses functors for that reason.
#          (2) `Print Assumptions` for every field of the compiled library
#          must print "Closed under the global context": every constant
#          (definitions, opaque proofs, axioms), every inductive (whose report
#          names definitional UIP) and the schemes Rocq generates, in every
#          nested Module. Rocq lists them, not a reading of the source:
#          `Print Module` under `Set Short Module Printing`, one round per
#          level of nesting, and every token of that listing must parse. A
#          functor and a declared, sealed or aliased module fail, since their
#          fields cannot be named; a Module Type holds no constant and is
#          skipped. It names what the receipt covers, and it refuses a library
#          with no field. Until 2026-12-30 the names came from a text matcher
#          on the source, which missed a declaration that did not start its
#          line, a one-line Module and a Unicode name, and never named an
#          inductive: four sources that rely on definitional UIP passed.
#          The source is compiled unmodified, and the commands are issued
#          from separate generated files that only Require the compiled
#          library and name each field by its qualified name (the library's
#          logical path, then any enclosing Module). Only their output is
#          read, and the audit file's must be exactly one "Closed" line per
#          field and nothing else. Before 2026-12-30 the commands
#          were appended to a copy of the source and every "Closed" line of
#          the compile was counted, so output that the source printed itself
#          was counted too: a source with its own `Print Assumptions` lines
#          failed ("62 of 47", kyq KyqSpine.v), and a source that printed one
#          for a closed lemma made the count match for a theorem that uses an
#          Axiom (measured 2026-12-30: 2 of 2; only check (1) caught it).
#          No line of the source is removed or rewritten, so nothing it
#          declares is hidden from coqc or coqchk. A source that holds the word
#          Load anywhere, a comment included, is refused: Load reads another
#          file into the library, and the receipt's digest covers only this
#          one (an absolute path reached a file outside the staging tree,
#          measured 2026-12-30).
#   lean4: every theorem and every definition that carries a source range
#          must depend on no axiom (Lean.collectAxioms, the function behind
#          #print axioms), and the source may declare no axiom of its own,
#          used or not. That covers each declaration of the source, and
#          the definitions Lean generates for an inductive with its range
#          (casesOn, recOn, below, brecOn, ...), which are counted too. The
#          lemmas Lean generates (injEq, inj, sizeOf_spec) carry no range.
#          (Measured 2026-11-17: before the axiom rule, a module holding a
#          clean theorem and an unused `axiom planted : False` passed.)
# Definitions are audited as well as theorems because a development can
# carry its results as definitions: THY-1's Lean leg is Type-valued, so every
# result there is a `def`, and an audit of theorems alone inspected none of
# them (proof audit 2026-11-16, finding 31). Measured before this fix: a Lean
# module whose only declaration was `def planted : 2 + 2 = 5 := sorry`, or a
# Rocq file whose only declaration was an Admitted Definition, PASSED.
# Each audit fails closed: if it cannot show that it ran, or if it inspected
# no declaration at all, the module fails. An empty audit is not a clean one.
# Both axiom reports are transitive: a theorem's report covers every Fixpoint,
# Definition or def it uses. In Lean a declaration that no audited theorem uses
# is not reported; Lean still warns on its sorry. In Rocq every field of the
# library is audited, so an unused Admitted fails both checks.
# On success the gate prints the receipt fields of PWG-1 (PROOF-POLICY 8.2) for
# each gated module: the SHA-256 of the file and the axioms reported.
#   idris2: no audit is defined here, so a gated module that compiles passes
#   with no axiom report (AUDIT_SUMMARY empty). Its run writes no receipt
#   report: "axioms: none" is a finding of an audit, never its absence.
audit_one() {
  # $1 source-root, $2 module; sets LAST_OUT on failure; returns 0 iff clean.
  # On success AUDIT_NOTE holds the axiom report that a receipt records (PWG-1),
  # and AUDIT_SUMMARY the same report without the list of names it covers.
  AUDIT_NOTE=""; AUDIT_SUMMARY=""
  local root="$1" rel="$2" dir out rc names expect got lib audit src_out src_rc aud_rc other
  local level rounds lst lst_rc fields fields_rc chk chk_rc summary kernel_ok h nl
  dir="$(mktemp -d)"
  case "$PROVER" in
    agda)
      set +e
      out="$(cd "$ROOT/$root" && agda --safe --without-K --cubical-compatible \
              --dependency-graph="$dir/cone.dot" "$rel" 2>&1)"; rc=$?
      set -e
      if [ "$rc" -ne 0 ] || [ ! -s "$dir/cone.dot" ]; then
        LAST_OUT="axiom audit: no import cone from agda --dependency-graph"$'\n'"$out"; rm -rf "$dir"; return 1
      fi
      : >"$dir/own"
      sed -n 's/.*label="\([^"]*\)".*/\1/p' "$dir/cone.dot" | LC_ALL=C sort -u |
        while IFS= read -r name; do
          f="$ROOT/$root/${name//.//}.agda"
          [ -f "$f" ] && echo "$f" >>"$dir/own"
        done
      [ -s "$dir/own" ] || { LAST_OUT="axiom audit: no first-party module in the import cone"; rm -rf "$dir"; return 1; }
      set +e; mapfile -t own <"$dir/own"; out="$(bash "$ROOT/scripts/scan-postulates.sh" "${own[@]}" 2>&1)"; rc=$?; set -e
      AUDIT_SUMMARY="postulates: none in the ${#own[@]} first-party module(s) of the import cone"
      AUDIT_NOTE="$AUDIT_SUMMARY: $(sed -n 's/.*label="\([^"]*\)".*/\1/p' "$dir/cone.dot" | LC_ALL=C sort -u | tr '\n' ' ')"
      ;;
    coq)
      if ! command -v coqchk >/dev/null 2>&1; then
        rm -rf "$dir"; LAST_OUT="axiom audit: coqchk not on PATH (the kernel audit cannot run, so the module fails)"; return 1
      fi
      # Gated modules sit directly in their source root. check_one and this
      # audit run `coqc Sub/Mod.v` from the root with no -Q, and coqc names
      # that library Mod, not Sub.Mod, so its fields could not be named; such a
      # module is refused here instead of failing on a misnamed Require.
      lib="${rel%.v}"
      case "$rel" in */*)
        rm -rf "$dir"; LAST_OUT="axiom audit: gated Rocq modules must sit directly in their source root: coqc names $rel the library ${lib##*/}, so its declarations cannot be named"; return 1 ;;
      esac
      if ! grep -qxE "[A-Za-z_][A-Za-z0-9_']*" <<<"$lib" || [ "${lib#MathesisGate}" != "$lib" ]; then
        rm -rf "$dir"; LAST_OUT="axiom audit: '$rel' has no Rocq library name this audit can use, so its declarations cannot be named"; return 1
      fi
      # Load would read another file into the library, outside the digest the
      # receipt records (see the header), so its word refuses the source.
      if LC_ALL=C grep -qE "(^|[^A-Za-z0-9_'])Load([^A-Za-z0-9_']|\$)" "$COQ_STAGE/$root/$rel"; then
        rm -rf "$dir"; LAST_OUT="axiom audit: the source holds the word Load (a comment included): Load reads a file the receipt digest does not cover, so a gated Rocq source may not use it"; return 1
      fi
      # The source is compiled as it is: no line of it is removed, rewritten
      # or added, and what it prints is not read.
      set +e; src_out="$(cd "$COQ_STAGE/$root" && coq_env coqc -q "$rel" 2>&1)"; src_rc=$?; set -e
      if [ "$src_rc" -ne 0 ]; then
        rm -rf "$dir"; LAST_OUT="axiom audit: the source does not compile unmodified (exit $src_rc)"$'\n'"$src_out"; return 1
      fi
      # The names come from Rocq, not from the source text: generated files in
      # the private directory Require the library and print each module with
      # `Set Short Module Printing`, which lists every field of the module's
      # kernel structure (definitions, opaque proofs and axioms, both printed
      # as Parameter, inductives, and the schemes Rocq generates for them),
      # one round per level of nested Modules. Every token of that output
      # must parse; a functor, a declared, sealed or aliased module, or a field
      # kind not listed here fails the audit, and a Module Type is skipped,
      # since it holds no constant.
      names=""; level=("$lib"); rounds=0
      while [ "${#level[@]}" -gt 0 ]; do
        rounds=$((rounds + 1))
        if [ "$rounds" -gt 64 ]; then rm -rf "$dir"; LAST_OUT="axiom audit: Modules nested more than 64 deep"; return 1; fi
        printf '%s\n' "${level[@]}" >"$dir/want"
        { echo "Require $lib."; echo "Set Short Module Printing."; printf 'Print Module %s.\n' "${level[@]}"; } >"$dir/MathesisGateList.v"
        set +e
        lst="$(cd "$dir" && coq_env coqc -q -Q "$COQ_STAGE/$root" "" MathesisGateList.v 2>&1)"; lst_rc=$?
        fields="$(printf '%s\n' "$lst" | awk '
          FNR == NR { want[++nw] = $0; next }
          { for (i = 1; i <= NF; i++) tok[++nt] = $i }
          END {
            k = 1
            for (w = 1; w <= nw; w++) {
              p = want[w]
              if (tok[k] != "Module" || tok[k + 1] != p || tok[k + 2] != ":=" || tok[k + 3] != "Struct") {
                print "module " p " is not a plain Module structure (a functor, a declared, sealed or aliased module), so its fields cannot be named"; exit 1 }
              k += 4
              while (k <= nt && tok[k] != "End") {
                if (tok[k] == "Module" && tok[k + 1] == "Type") {
                  if (k + 2 > nt || tok[k + 2] == "End") { print "a Module Type of " p " has no name"; exit 1 }
                  k += 3; continue }
                if (tok[k] == "Module") m = "M"
                else if (tok[k] ~ /^(Definition|Parameter|Inductive|CoInductive|Variant|Record|Structure|Class)$/) m = "C"
                else { print "field kind \"" tok[k] "\" in module " p " is not one this audit reads"; exit 1 }
                if (k + 1 > nt || tok[k + 1] == "End") { print "a field of " p " has no name"; exit 1 }
                print m " " p "." tok[k + 1]; k += 2 }
              if (k > nt) { print "the listing of " p " does not end"; exit 1 }
              k++ }
            if (k != nt + 1) { print "the listing holds more than the modules asked for"; exit 1 } }' "$dir/want" -)"
        fields_rc=$?; set -e
        if [ "$lst_rc" -ne 0 ] || [ "$fields_rc" -ne 0 ]; then
          rm -rf "$dir"; LAST_OUT="axiom audit: Rocq's list of the library's fields does not read (exit $lst_rc): $(tail -n 1 <<<"$fields")"$'\n'"$lst"; return 1
        fi
        names+="$(sed -n 's/^C //p' <<<"$fields")"$'\n'
        mapfile -t level < <(sed -n 's/^M //p' <<<"$fields")
      done
      names="$(grep . <<<"$names" || true)"
      if [ -z "$names" ]; then rm -rf "$dir"; LAST_OUT="axiom audit: the library has no constant or inductive, so nothing was audited"; return 1; fi
      # The audit file holds only the Require and one command per field, so
      # the library it reads is the one the source compiled to.
      audit="MathesisGateAudit"
      { echo "Require $lib."; while IFS= read -r n; do echo "Print Assumptions $n."; done <<<"$names"; } >"$dir/$audit.v"
      set +e
      out="$(cd "$dir" && coq_env coqc -q -Q "$COQ_STAGE/$root" "" "$audit.v" 2>&1)"; rc=$?
      aud_rc=$rc
      # The kernel audit reads the library that coqc has just written.
      chk=""; chk_rc=1
      [ "$rc" -eq 0 ] && { chk="$(cd "$COQ_STAGE/$root" && coq_env coqchk -silent -o -Q . "" "$lib" 2>&1)"; chk_rc=$?; }
      set -e
      expect="$(grep -c . <<<"$names")"
      got="$(grep -cxF 'Closed under the global context' <<<"$out" || true)"
      # Each command prints one line, so any other non-blank line of the audit
      # file's output (an Axioms list, a warning, anything else) fails it.
      other="$(grep -v '^[[:space:]]*$' <<<"$out" | grep -cvxF 'Closed under the global context' || true)"
      # coqchk exits 0 when it finds an assumption; only its summary tells.
      # A list that is not empty prints its header with no value and the
      # names on the lines below, so every "* " line must be one of these.
      summary="$(sed -n '/^CONTEXT SUMMARY/,$p' <<<"$chk" | sed 's/[[:space:]]*$//')"
      kernel_ok=0
      if [ "$chk_rc" -eq 0 ] && [ -n "$summary" ] &&
         ! grep -E '^\* ' <<<"$summary" | grep -qvxE '\* (Theory: Set is predicative|[^:]+: <none>)'; then
        kernel_ok=1
        for h in "Axioms" "Constants/Inductives relying on type-in-type" \
                 "Constants/Inductives relying on unsafe (co)fixpoints" "Inductives whose positivity is assumed"; do
          grep -qxF "* $h: <none>" <<<"$summary" || kernel_ok=0
        done
        grep -qxF "* Theory: Set is predicative" <<<"$summary" || kernel_ok=0
      fi
      if [ "$rc" -eq 0 ] && [ "$got" -eq "$expect" ] && [ "$other" -eq 0 ] && [ "$kernel_ok" -eq 1 ]; then rc=0
        AUDIT_SUMMARY="coqchk -o: no axiom, type-in-type, unsafe (co)fixpoint or assumed positivity in the library or its import cone; Print Assumptions: closed under the global context for $expect declaration(s)"
        mapfile -t nl <<<"$names"; AUDIT_NOTE="$AUDIT_SUMMARY: $(printf '%s ' "${nl[@]#"$lib".}")"
      elif [ "$rc" -eq 0 ] && [ "$got" -eq "$expect" ] && [ "$other" -eq 0 ]; then rc=1
        out="axiom audit: the kernel checker (coqchk -o) reports an assumption, or did not run (exit $chk_rc)"$'\n'"${summary:-$chk}"
      else rc=1
        out="axiom audit: $got of $expect declaration(s) closed under the global context, $other other line(s) in the audit output (exit $aud_rc)"$'\n'"$out"
      fi
      ;;
    lean4)
      { echo "import Lean"; cat "$ROOT/$root/$rel"; cat <<'LEAN'

open Lean Elab Command in
#eval show CommandElabM Unit from do
  let env ← getEnv
  let mut n := 0
  let mut m := 0
  for (name, ci) in env.constants.map₂.toList do
    -- An axiom the source declares fails the module even if nothing uses it.
    if let .axiomInfo _ := ci then
      if (← liftCoreM (findDeclarationRanges? name)).isSome then
        logInfo m!"GATE-AXIOMS {name}: declared by the source"
      continue
    -- Theorems and definitions the source declares: the declarations Lean
    -- generates (injEq, inj, sizeOf_spec, match_1, …) carry no range.
    let isThm := match ci with | .thmInfo _ => true | _ => false
    let isDef := match ci with | .defnInfo _ => true | .opaqueInfo _ => true | _ => false
    unless isThm || isDef do continue
    if (← liftCoreM (findDeclarationRanges? name)).isNone then continue
    if isThm then n := n + 1 else m := m + 1
    let axs ← Lean.collectAxioms name
    unless axs.isEmpty do
      logInfo m!"GATE-AXIOMS {name}: {axs.toList}"
  logInfo m!"GATE-AUDIT-DONE {n} {m}"
LEAN
      } >"$dir/Audit.lean"
      set +e; out="$(cd "$ROOT/$root" && lean "$dir/Audit.lean" 2>&1)"; rc=$?; set -e
      thms="$(sed -n 's/.*GATE-AUDIT-DONE \([0-9]*\) \([0-9]*\).*/\1/p' <<<"$out")"
      defs="$(sed -n 's/.*GATE-AUDIT-DONE \([0-9]*\) \([0-9]*\).*/\2/p' <<<"$out")"
      if [ "$rc" -ne 0 ] || [ -z "$thms" ] || grep -q 'GATE-AXIOMS' <<<"$out"; then
        rc=1; out="axiom audit: a declaration depends on an axiom, or the audit did not run"$'\n'"$(grep -E 'GATE-|error' <<<"$out" || printf '%s' "$out")"
      elif [ $((thms + defs)) -eq 0 ]; then
        rc=1; out="axiom audit: no theorem or definition declared, so nothing was audited"
      fi
      [ "$rc" -eq 0 ] && AUDIT_NOTE="axioms: none for $thms theorem(s) and $defs definition(s) with a source range" && AUDIT_SUMMARY="$AUDIT_NOTE"
      ;;
    *) rc=0; out="" ;;
  esac
  rm -rf "$dir"
  if [ "$rc" -eq 0 ]; then LAST_OUT=""; return 0; fi
  LAST_OUT="$out"; return 1
}

echo "=== $PROVER proof check ==="

# --- the receipt report: what a ledger row of this run records -----------------
# With PROOF_REPORT_DIR set, a run that passes writes $PROOF_REPORT_DIR/$PROVER,
# three lines that scripts/grade-receipt.sh --run-row takes as they are (the
# Proof Policy Gate does, on main; PROOF-POLICY §8.5.1):
#   1. the checker, "<command> <version>", from the version line printed below;
#   2. the axioms the run reported: "none", since a run passes only when every
#      gated module's audit found none. A gated module that no audit inspected
#      (an idris2 module) cannot support it, so then no report is written and
#      the run fails;
#   3. what the run reported: the result, then each gated module and the
#      summary of its audit (AUDIT_SUMMARY), in MANIFEST order.
# The file is removed here, before anything can fail (the toolchain check
# included), so a run that fails leaves none behind: a report exists only for
# a run that passed. Nothing is read back from the log.
if [ -n "${PROOF_REPORT_DIR:-}" ]; then
  mkdir -p "$PROOF_REPORT_DIR"
  rm -f -- "${PROOF_REPORT_DIR:?}/${PROVER:?}"
fi

# --- toolchain: absent means FAIL, never skip ---------------------------------
if ! command -v "$CMD" >/dev/null 2>&1; then
  {
    echo "FAIL: '$CMD' not found on PATH."
    echo
    echo "This is deliberately fatal.  The previous recipe did 'exit 0' here with"
    echo "\"SKIP: $CMD not installed\", so every $PROVER proof reported green on any"
    echo "machine that could not check it.  Install the $PROVER toolchain, or run"
    echo "this in CI where the workflow installs it."
  } >&2
  exit 1
fi
TOOL_VERSION="$("$CMD" --version 2>/dev/null | head -1 || true)"
printf '%s\n' "$TOOL_VERSION"

# --- Agda: a data directory it can write ---------------------------------------
# Agda keeps the interfaces of its own primitive modules (Agda.Primitive and the
# Agda.Builtin modules) in <data dir>/lib/prim/_build. A packaged Agda whose
# store path is read-only and ships without them (Guix agda 2.7.0.1, found
# 2026-11-10: "lib/prim/_build: createDirectory: permission denied") cannot
# check any module. Then the gate gives Agda a writable copy of its data
# directory through Agda_datadir, the variable Agda reads for it. The copy holds
# Agda's own library unchanged; only the interfaces are written there.
if [ "$PROVER" = agda ] && [ -z "${Agda_datadir:-}" ]; then
  agda_data="$(agda --print-agda-data-dir 2>/dev/null || true)"
  if [ -n "$agda_data" ] && [ ! -d "$agda_data/lib/prim/_build" ] && [ ! -w "$agda_data/lib/prim" ]; then
    Agda_datadir="$(mktemp -d)"
    cp -r "$agda_data/." "$Agda_datadir/"
    chmod -R u+w "$Agda_datadir"
    export Agda_datadir
    echo "Agda data directory is read-only without interfaces; using a writable copy"
  fi
fi
echo

# --- a repo with proofs but no MANIFEST is itself a failure -------------------
if [ ! -f "$MANIFEST_FILE" ]; then
  if [ -d "$PROOF_DIR" ] && [ -n "$(find "$PROOF_DIR" -name "*.$EXT" 2>/dev/null)" ]; then
    echo "FAIL: $PROOF_DIR contains .$EXT proofs but has no MANIFEST." >&2
    echo "      Create $MANIFEST_FILE listing each as 'gated' or 'quarantine'." >&2
    exit 1
  fi
  echo "no $PROOF_DIR/*.$EXT proofs and no MANIFEST — nothing to check."
  exit 0
fi

fails=0
reported=""
unaudited=""
unexpected_pass=0
listed_tmp="$(mktemp)"
trap 'rm -f "$listed_tmp"; [ -z "$COQ_STAGE" ] || rm -rf "$COQ_STAGE" "$COQ_EMPTY"' EXIT
if [ "$PROVER" = coq ]; then
  COQ_STAGE="$(mktemp -d)"; COQ_EMPTY="$(mktemp -d)"
fi

while IFS='|' read -r root rel status note; do
  # skip blank lines and comments
  [ -z "${root// }" ] && continue
  case "${root#"${root%%[![:space:]]*}"}" in \#*) continue ;; esac
  printf '  %-30s %-24s ' "$root" "$rel"
  echo "$root/$rel" >>"$listed_tmp"
  src="$ROOT/$root/$rel"
  if [ "$PROVER" = coq ]; then
    # Rocq compiles a copy in the staging tree (see coq_env above), and the
    # digest is of that copy, the bytes coqc read.
    case "/$root/$rel/" in
      *"/../"*|*//*)
        echo "FAIL"; echo "        a Rocq source root or module path may not be absolute or hold a .. segment: it must stay inside the staging tree"
        fails=$((fails + 1)); continue ;;
    esac
    mkdir -p "$(dirname "$COQ_STAGE/$root/$rel")"
    [ ! -f "$src" ] || cp -- "$src" "$COQ_STAGE/$root/$rel"
    src="$COQ_STAGE/$root/$rel"
  fi
  if check_one "$root" "$rel"; then
    if [ "$status" = gated ] && ! audit_one "$root" "$rel"; then
      echo "FAIL (compiles, but the axiom audit fails)"
      printf '%s\n' "${LAST_OUT//$'\n'/$'\n        '}" | sed '1s/^/        /'
      fails=$((fails + 1))
    elif [ "$status" = gated ]; then
      echo "PASS"
      # The receipt fields of PWG-1: a digest of the input and the axioms reported.
      echo "        sha256 $(sha256sum "$src" | cut -d' ' -f1)"
      if [ -n "$AUDIT_SUMMARY" ]; then
        echo "        $AUDIT_NOTE"
        reported+="; $rel: $AUDIT_SUMMARY"
      else
        echo "        axioms: not audited ($PROVER has no axiom audit here)"
        unaudited+=" $rel"
      fi
    else
      echo "PASS -- UNEXPECTED (quarantined module now compiles)"
      echo "        Promote '$rel' to 'gated' in $MANIFEST_FILE and update docs/status/ROADMAP.adoc."
      unexpected_pass=$((unexpected_pass + 1))
    fi
  else
    if [ "$status" = gated ]; then
      echo "FAIL"
      printf '%s\n' "${LAST_OUT//$'\n'/$'\n        '}" | sed '1s/^/        /'
      fails=$((fails + 1))
    else
      echo "fail (quarantined, expected)"
      [ -n "${note// }" ] && echo "        reason:$note"
    fi
  fi
done < "$MANIFEST_FILE"

# --- coverage: every proof on disk must be listed -----------------------------
# The anti-recurrence rule: proofs went unchecked for months because nothing
# forced them onto anyone's list.  A file absent from the MANIFEST is an error.
echo
echo "=== manifest coverage ($PROOF_DIR) ==="
listed="$(sort -u "$listed_tmp")"
found="$(cd "$ROOT" && find "$PROOF_DIR" -name "*.$EXT" -not -path '*/build/*' 2>/dev/null | sort)"
unlisted="$(comm -13 <(printf '%s\n' "$listed") <(printf '%s\n' "$found") || true)"
missing="$(comm -23 <(printf '%s\n' "$listed") <(printf '%s\n' "$found") || true)"

if [ -n "${unlisted//[[:space:]]/}" ]; then
  echo "FAIL: .$EXT proofs on disk but absent from $MANIFEST_FILE:"
  printf '  %s\n' $unlisted
  echo "      List each as 'gated' or 'quarantine'; new proofs are gated by default."
  fails=$((fails + 1))
fi
if [ -n "${missing//[[:space:]]/}" ]; then
  echo "FAIL: MANIFEST lists modules that do not exist (stale entries):"
  printf '  %s\n' $missing
  fails=$((fails + 1))
fi
[ -z "${unlisted//[[:space:]]/}${missing//[[:space:]]/}" ] && \
  echo "  all $(printf '%s\n' "$found" | grep -c .) .$EXT file(s) accounted for"

echo
if [ "$fails" -gt 0 ] || [ "$unexpected_pass" -gt 0 ]; then
  echo "RESULT: FAIL ($fails failure(s), $unexpected_pass unexpected pass(es))"
  exit 1
fi
echo "RESULT: PASS -- gated modules compile; quarantined modules still fail as recorded"
if [ -n "${PROOF_REPORT_DIR:-}" ]; then
  version="$(grep -oE '[0-9]+(\.[0-9]+)+' <<<"$TOOL_VERSION" | head -1 || true)"
  [ -n "$version" ] || { echo "FAIL: no version in '$TOOL_VERSION', so the receipt report cannot name the checker" >&2; exit 1; }
  [ -z "$unaudited" ] || { echo "FAIL: no axiom audit inspected$unaudited ($PROVER has none here), so no receipt report can record 'axioms: none'" >&2; exit 1; }
  [ -n "$reported" ] || { echo "FAIL: no gated module passed, so there is nothing for a receipt to record" >&2; exit 1; }
  # Written whole or not at all: the report takes its name only once every byte
  # is written, so a write that fails part way (a full disk) leaves no report.
  report_tmp="$(mktemp "$PROOF_REPORT_DIR/.$PROVER.XXXXXX")"
  if ! { printf '%s %s\nnone\ncheck-proofs.sh %s: RESULT: PASS%s\n' "$CMD" "$version" "$PROVER" "$reported" >"$report_tmp" &&
         mv -f -- "$report_tmp" "$PROOF_REPORT_DIR/$PROVER"; }; then
    rm -f -- "$report_tmp"
    echo "FAIL: the receipt report could not be written whole to $PROOF_REPORT_DIR/$PROVER" >&2
    exit 1
  fi
  echo "receipt report: $PROOF_REPORT_DIR/$PROVER"
fi
