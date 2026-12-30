#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# The proof gate must fail on a planted escape and pass the same module
# without it (re-anchoring plan WO 1.3): an Agda `postulate`, a Rocq
# `Admitted`, a Lean `sorry`. Each of these compiled, or would have, before
# the axiom audit. A decoy in a comment must not fail the gate.
# For Rocq and Lean the escape is also planted in a DEFINITION, and a module
# with nothing to audit is planted too. Before the audit covered definitions
# and refused an empty domain, all four of those passed (measured 2026-11-17).
# Rocq also gets the escapes that a reading of the source misses, each beside a
# clean theorem: a Local Definition, a #[local] attribute, a Program
# obligation, an Instance, an unused Axiom, a guard bypass and an Admitted in
# a nested Module (coqchk -o catches them; before it, an unused
# `Local Definition planted : False. Admitted.` passed). Lean gets an unused
# axiom beside a clean theorem, which also passed before 2026-11-17. A
# definition-only module must pass, so that the audit is not refusing a whole
# kind of declaration, and so must a declaration that sits in a comment.
# Rocq sources may print their own `Print Assumptions` output (kyq's
# KyqSpine.v does); the audit must not count it (2026-12-30). An axiom-free
# source with such lines must pass, in a Section and in a Module Import with a
# Local definition. A source whose own line says "Closed" for a clean lemma
# beside a theorem that uses an Axiom must fail, and must fail in the Print
# Assumptions leg as well as in coqchk -o: before the fix that leg counted
# 2 of 2 for it. So must `Print Assumptions clean. Axiom bad : False.` on one
# line, with and without a theorem that uses the Axiom: a filter on the copy that
# dropped every line starting `Print Assumptions` would delete the Axiom too,
# and then the unused one passed coqchk -o on the copy. The Axiom is now named
# by the Print Assumptions leg itself, since that leg audits every field Rocq
# lists for the library. Definitional UIP gets five controls: coqchk -o does
# not report it. An SProp inductive under `Set Definitional UIP`, alone, after
# a declaration on the same line, in an Instance or in a one-line Module passed
# main (a fifth, behind a `Print Assumptions`, failed there only through the
# miscount); a functor holding an Admitted passed too (measured 2026-12-30). A
# functor, whose fields cannot be named, fails; a Module Type, which holds no
# constant, passes. Rocq tree controls (tree_<Name> below) write the proof
# directory themselves. A compiled library already beside the sources (a stale
# one of a quarantined module, one of a module listed later, one with no
# source), a library or plugin reached through COQPATH, XDG_DATA_HOME,
# XDG_DATA_DIRS or OCAMLPATH, and a Load of a file outside the tree each passed
# before 2026-12-30 (the fake plugin only fails in another way) and must fail;
# a clean chain of two modules, and a clean module under a coqrc that prints a
# "Closed" line, must pass. A must-fail control may name the text its failure
# must show (must_say).
# Usage: bash tests/proofs/gate_controls_test.sh agda|coq|lean4
# Needs the prover on PATH; an absent prover fails, as in the gate itself.
set -euo pipefail
prover=${1:?usage: gate_controls_test.sh agda|coq|lean4}
root=$(cd "$(dirname "$0")/../.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# Each list holds "Name|body" entries; a body may span lines.
must_pass=() must_fail=() tree_pass=() tree_fail=() ctl_env=()
declare -A must_say=()
# The tree_<Name> functions are called by name, in run_tree.
# shellcheck disable=SC2317
case "$prover" in
  agda)  ext=agda
         must_pass+=('Clean|module Clean where
-- postulate in a comment is not a postulate
data N : Set where
  z : N
  s : N → N')
         must_fail+=('Planted|module Planted where
postulate X : Set') ;;
  coq)   ext=v
         ok='Theorem clean : 1 + 1 = 2. Proof. reflexivity. Qed.'
         must_pass+=("Clean|(* Admitted. in a comment *)
$ok"
           'CleanDef|Definition clean : nat := 0.'
           "Commented|(*
Definition documentation_example := 0.
(* nested *) Lemma also_not_real : False.
*)
$ok"
           "SourcePrints|Section Spine.
Theorem clean : 1 + 1 = 2. Proof. reflexivity. Qed.
Lemma clean2 : 2 + 2 = 4. Proof. reflexivity. Qed.
End Spine.
Print Assumptions clean.
Print Assumptions clean2.
Print Assumptions clean.
Print Assumptions plus_n_O."
           "SourcePrintsModule|Module Import Inner.
Local Definition hidden : nat := 0.
Module Deep.
Lemma deep : True. Proof. exact I. Qed.
End Deep.
End Inner.
$ok
Print Assumptions clean.
Print Assumptions Inner.hidden."
           "CleanModuleType|$ok
Module Type T. Parameter p : False. End T.")
         must_fail+=('Planted|Theorem planted : 2 + 2 = 5. Admitted.'
           'PlantedDef|Definition planted : 2 + 2 = 5.
Admitted.'
           'Empty|(* nothing to audit *)'
           "PlantedLocal|Definition clean_def : nat := 0.
$ok
Local Definition planted : False.
Admitted."
           "PlantedAttr|$ok
#[local] Definition planted : nat.
Admitted."
           "PlantedProgram|From Coq Require Import Program.Tactics.
$ok
Program Definition planted : False := _.
Next Obligation. Admitted."
           "PlantedInstance|$ok
Class K := { k : False }.
Instance planted : K.
Admitted."
           "PlantedAxiom|$ok
Axiom planted : False."
           "PlantedGuard|$ok
#[bypass_check(guard)] Fixpoint loop (n : nat) : nat := loop n."
           "PlantedModule|$ok
Module Inner.
Definition hidden : False.
Admitted.
End Inner."
           "PlantedPrintLine|$ok
Print Assumptions clean. Axiom bad : False.
Theorem uses_bad : 0 = 1. Proof. destruct bad. Qed."
           "PlantedPrintCount|$ok
Axiom bad : False.
Print Assumptions clean.
Theorem uses_bad : 0 = 1. Proof. destruct bad. Qed."
           "PlantedPrintModule|$ok
Axiom bad : False.
Print Assumptions clean.
Module Import Inner.
Definition hidden : 0 = 1 := match bad with end.
End Inner."
           "PlantedPrintUnused|$ok
Print Assumptions clean. Axiom bad : False."
           "PlantedUIP|$ok
Set Definitional UIP.
Inductive seq {A} (a:A) : A -> SProp := srefl : seq a a."
           "PlantedUIPHidden|$ok
Set Definitional UIP.
Inductive seq {A} (a:A) : A -> SProp := srefl : seq a a.
Print Assumptions clean. Definition transport {A} (P : A -> Type) {a b : A} (e : seq a b) (x : P a) : P b := match e with srefl _ => x end."
           "PlantedUIPMidline|$ok
Set Definitional UIP.
Inductive seq {A} (a:A) : A -> SProp := srefl : seq a a.
Definition z := 0. Definition transport {A} (P : A -> Type) {a b : A} (e : seq a b) (x : P a) : P b := match e with srefl _ => x end."
           "PlantedUIPInstance|$ok
Set Definitional UIP.
Inductive seq {A} (a:A) : A -> SProp := srefl : seq a a.
Class Tr := { tr : forall {A} (P : A -> Type) {a b : A}, seq a b -> P a -> P b }.
Instance transport : Tr := {| tr := fun A P a b e x => match e with srefl _ => x end |}."
           "PlantedUIPModule|$ok
Set Definitional UIP.
Inductive seq {A} (a:A) : A -> SProp := srefl : seq a a.
Module M. Definition transport {A} (P : A -> Type) {a b : A} (e : seq a b) (x : P a) : P b := match e with srefl _ => x end. End M."
           "PlantedFunctor|$ok
Module Type T. End T.
Module F (X : T). Lemma bad : False. Admitted. End F.")
         must_say[PlantedPrintLine]='1 of 3 declaration(s) closed'
         must_say[PlantedPrintCount]='1 of 3 declaration(s) closed'
         must_say[PlantedPrintModule]='1 of 3 declaration(s) closed'
         must_say[PlantedPrintUnused]='PlantedPrintUnused.bad : False'
         for u in PlantedUIP PlantedUIPHidden PlantedUIPMidline PlantedUIPInstance PlantedUIPModule; do
           must_say[$u]="$u.seq relies on definitional UIP"
         done
         must_say[PlantedFunctor]='is not a plain Module structure'
         # A tree control: tree_<Name> <proof dir> <scratch dir> writes the
         # sources, the MANIFEST and any compiled library, and may set ctl_env.
         uip='Set Definitional UIP.
Inductive seq {A} (a:A) : A -> SProp := srefl : seq a a.
Definition transport {A} (P : A -> Type) {a b : A} (e : seq a b) (x : P a) : P b := match e with srefl _ => x end.
Definition hard : Prop := True.'
         prebuilt() { # dir name body: compile name.v elsewhere and leave only name.vo in dir
           mkdir -p "$2.src"; printf '%s\n' "$3" > "$2.src/$(basename "$2").v"
           (cd "$2.src" && coqc -q "$(basename "$2").v") && cp "$2.src/$(basename "$2").vo" "$1/"
         }
         gated() { printf '%s\n' "$3" > "$1/$2.v"; echo "verification/proofs/coq|$2.v|gated| control" >> "$1/MANIFEST"; }
         tree_ChainClean() { gated "$1" A 'Definition valid : Prop := True.'
           gated "$1" B "Require A. Theorem main : A.valid. Proof. exact I. Qed."; }
         tree_CoqRcPrints() { mkdir -p "$2/config/coq"; echo 'Print Assumptions nat.' > "$2/config/coq/coqrc"
           ctl_env=(XDG_CONFIG_HOME="$2/config"); gated "$1" CoqRcPrints "$ok"; }
         tree_StaleQuarantine() { prebuilt "$1" "$2/Q" 'Definition valid : Prop := True.'
           printf '%s\n' 'Definition valid : Prop := False.' 'Theorem q : valid. Proof. exact I. Qed.' > "$1/Q.v"
           echo 'verification/proofs/coq|Q.v|quarantine| control' > "$1/MANIFEST"
           gated "$1" B 'Require Q. Theorem main : Q.valid. Proof. exact I. Qed.'; }
         tree_StaleListedLater() { prebuilt "$1" "$2/A" 'Definition valid : Prop := True.'
           gated "$1" B 'Require A. Theorem main : A.valid. Proof. exact I. Qed.'
           gated "$1" A 'Definition valid : Prop := False.'; }
         tree_SourcelessLibrary() { prebuilt "$1" "$2/Dep" "$uip"
           gated "$1" Main "Require Dep. Notation transport := Dep.transport.
Theorem main : Dep.hard. Proof. exact I. Qed."; }
         lib_via() { # dir scratch var: Evil.vo reachable only through the variable
           local d="$2/env"; case "$3" in XDG_DATA_HOME|XDG_DATA_DIRS) d="$2/env/coq" ;; esac
           mkdir -p "$d"; prebuilt "$d" "$2/Evil" "$uip"; ctl_env=("$3=$2/env")
           gated "$1" "Via$3" "Require Evil. Notation transport := Evil.transport.
Theorem main : Evil.hard. Proof. exact I. Qed."; }
         tree_EnvCoqPath() { lib_via "$1" "$2" COQPATH; }
         tree_EnvXdgDataHome() { lib_via "$1" "$2" XDG_DATA_HOME; }
         tree_EnvXdgDataDirs() { lib_via "$1" "$2" XDG_DATA_DIRS; }
         tree_EnvOcamlPath() { mkdir -p "$2/ocaml/gatefilt"
           printf '%s\n' 'requires = "unix"' 'package "plugin" (' '  directory = "."' '  archive(native) = "filt.cmxs"' '  plugin(native) = "filt.cmxs"' ')' > "$2/ocaml/gatefilt/META"
           echo 'not a plugin' > "$2/ocaml/gatefilt/filt.cmxs"; ctl_env=(OCAMLPATH="$2/ocaml")
           gated "$1" EnvOcamlPath "Declare ML Module \"gatefilt.plugin\".
$ok"; }
         tree_LoadOutside() { mkdir -p "$2"; echo 'Definition hard : Prop := True.' > "$2/defs.v"
           gated "$1" LoadOutside "Load \"$2/defs\".
Theorem main : hard. Proof. exact I. Qed."; }
         tree_pass=(ChainClean CoqRcPrints)
         tree_fail=(StaleQuarantine StaleListedLater SourcelessLibrary EnvCoqPath EnvXdgDataHome EnvXdgDataDirs EnvOcamlPath LoadOutside)
         must_say[StaleQuarantine]='logical path Q.'
         must_say[StaleListedLater]='logical path A.'
         must_say[SourcelessLibrary]='logical path Dep.'
         for v in EnvCoqPath EnvXdgDataHome EnvXdgDataDirs; do must_say[$v]='logical path Evil.'; done
         must_say[EnvOcamlPath]='gatefilt.plugin not found'
         must_say[LoadOutside]='the source holds the word Load' ;;
  lean4) ext=lean
         ok='theorem clean : 1 + 1 = 2 := rfl'
         must_pass+=("Clean|-- sorry in a comment
$ok"
           'CleanDef|def clean : Nat := 0')
         must_fail+=('Planted|theorem planted : 2 + 2 = 5 := by sorry'
           'PlantedDef|def planted : 2 + 2 = 5 := sorry'
           'Empty|-- nothing to audit'
           "PlantedAxiom|$ok
axiom planted : False") ;;
  *) echo "unknown prover: $prover" >&2; exit 2 ;;
esac
run() { # name body -> exit status of the gate on a tree holding that module
  local name=$1 body=$2 d=$t/$1
  mkdir -p "$d/scripts" "$d/verification/proofs/$prover"
  cp "$root/scripts/check-proofs.sh" "$root/scripts/scan-postulates.sh" "$d/scripts/"
  printf '%s\n' "$body" > "$d/verification/proofs/$prover/$name.$ext"
  echo "verification/proofs/$prover|$name.$ext|gated| control" > "$d/verification/proofs/$prover/MANIFEST"
  bash "$d/scripts/check-proofs.sh" "$prover" > "$d.log" 2>&1
}
run_tree() { # name -> exit status of the gate on the tree that tree_<name> writes
  local name=$1 d=$t/$1
  mkdir -p "$d/scripts" "$d/verification/proofs/$prover"
  cp "$root/scripts/check-proofs.sh" "$root/scripts/scan-postulates.sh" "$d/scripts/"
  ctl_env=(); "tree_$name" "$d/verification/proofs/$prover" "$t/$name.scratch"
  env ${ctl_env[@]+"${ctl_env[@]}"} bash "$d/scripts/check-proofs.sh" "$prover" > "$d.log" 2>&1
}
fail=0
for e in "${must_pass[@]}"; do
  name=${e%%|*}
  if run "$name" "${e#*|}"; then echo "PASS: $prover control $name passes the gate"
  else echo "FAIL: $prover control $name should pass the gate"; cat "$t/$name.log"; fail=1; fi
done
for name in ${tree_pass[@]+"${tree_pass[@]}"}; do
  if run_tree "$name"; then echo "PASS: $prover tree control $name passes the gate"
  else echo "FAIL: $prover tree control $name should pass the gate"; cat "$t/$name.log"; fail=1; fi
done
for e in "${must_fail[@]}"; do
  name=${e%%|*}
  if run "$name" "${e#*|}"; then echo "FAIL: $prover control $name passed the gate"; cat "$t/$name.log"; fail=1
  elif [ -n "${must_say[$name]:-}" ] && ! grep -qF -- "${must_say[$name]}" "$t/$name.log"; then
    echo "FAIL: $prover control $name fails the gate, but not with '${must_say[$name]}'"; cat "$t/$name.log"; fail=1
  else echo "PASS: $prover control $name fails the gate${must_say[$name]:+ (${must_say[$name]})}"; fi
done
for name in ${tree_fail[@]+"${tree_fail[@]}"}; do
  if run_tree "$name"; then echo "FAIL: $prover tree control $name passed the gate"; cat "$t/$name.log"; fail=1
  elif ! grep -qF -- "${must_say[$name]}" "$t/$name.log"; then
    echo "FAIL: $prover tree control $name fails the gate, but not with '${must_say[$name]}'"; cat "$t/$name.log"; fail=1
  else echo "PASS: $prover tree control $name fails the gate (${must_say[$name]})"; fi
done
echo "$prover: $((${#must_pass[@]} + ${#tree_pass[@]})) control(s) must pass, $((${#must_fail[@]} + ${#tree_fail[@]})) must fail"
exit "$fail"
