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
# constant, passes. Rocq tree controls (tree_<name> below, <name> in snake case) write the proof
# directory themselves. A compiled library already beside the sources (a stale
# one of a quarantined module, one of a module listed later, one with no
# source), a library or plugin reached through COQPATH, XDG_DATA_HOME,
# XDG_DATA_DIRS or OCAMLPATH, and a Load of a file outside the tree each passed
# before 2026-12-30 (the fake plugin only fails in another way) and must fail.
# So must these, which passed the gate at 848122c unless noted: a Load right
# after a numeral (`Timeout 5Load`); a library or plugin reached through
# COQLIB or COQCORELIB (the plugin only failed in another way); a MANIFEST
# with a NUL byte in a status, a last line with no newline, an entry listed
# twice, or a misspelt status, which the gate and the receipt's input set read
# differently or the gate read as quarantine; a root with a "." segment (it
# failed only as a stale entry); a gated symbolic link; a quarantined entry
# that is not a .v file (it failed only as a stale entry); a gated file in a
# git checkout whose bytes git would store otherwise (`*.v ident`); and the
# words Cd, Redirect and Extraction, which write outside the staging tree
# (Cd failed only in another way). A clean chain of two modules, a clean
# module under a coqrc that prints a "Closed" line, and a clean module in a
# git checkout must pass. ML plugins are refused (owner ruling 2026-12-30):
# `Declare ML Module` of a core plugin, plain, Local with comments and line
# breaks between its words, or #[local] with a comment and no blank, must
# fail on the word ML (each passed at 848122c); so do the OCAMLPATH and
# COQCORELIB controls now, before any compile. A library under the
# toolchain's theories that loads a renamed copy of a core plugin, by a legacy
# name at an absolute path or through coq-core's own META, or under a core
# basename beside that core plugin, must fail on Print ML Modules. A library
# in the toolchain's user-contrib, Required under Succeed, Fail Fail or
# Timeout Succeed, through findlib, by an absolute path under a core
# basename, or by a quarantined module, passed Print ML Modules with the
# plugin already run (2026-12-30), and must fail at the toolchain check,
# before any compile; so must a plugin directory beyond the 17, while a copy
# of the toolchain with nothing added passes. Set Debug (it runs dot from
# PATH), an untracked gated file in a git checkout, and GIT_DIR naming no
# repository (the ident file passed again) must fail. A source that Requires
# Lia, Ltac2, ssreflect and ExtrOcamlBasic must pass, and so must Btauto
# while COQCORELIB names a coq-core whose btauto plugin is not one. Lean: an
# axiom or a sorry behind a macro_rules that rewrote the audit's #eval passed
# before 2026-12-30, and must fail, as must an initializer that prints a done
# line and an import found through LEAN_PATH. Agda: an .agda-lib that includes
# a directory outside the source root passed, and must fail. A must-fail
# control may name the text its failure must show (must_say).
# Usage: bash tests/proofs/gate_controls_test.sh agda|coq|lean4
# Needs the prover on PATH; an absent prover fails, as in the gate itself.
set -euo pipefail
prover=${1:?usage: gate_controls_test.sh agda|coq|lean4}
root=$(cd "$(dirname "$0")/../.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# Each list holds "Name|body" entries; a body may span lines.
must_pass=() must_fail=() tree_pass=() tree_fail=() ctl_env=()
declare -A must_say=()
# The tree_<name> functions are called by name, in run_tree (see control_fn).
# shellcheck disable=SC2317
case "$prover" in
  agda)  ext=agda
         must_pass+=('Clean|module Clean where
-- postulate in a comment is not a postulate
data N : Set where
  z : N
  s : N → N')
         must_fail+=('Planted|module Planted where
postulate X : Set')
         # An .agda-lib beside the sources took a gated module's import from a
         # repository file outside its source root, which the audit did not
         # scan and the receipt's cone omits (passed before 2026-12-30).
         # shellcheck disable=SC2317
         tree_library_include() { local pdir="$1"; mkdir -p "$pdir/../../../docs/evil"
           printf '%s\n' 'name: mathesis' 'include: . ../../../docs/evil' > "$pdir/mathesis.agda-lib"
           printf '%s\n' 'module Lib where' 'data Nat : Set where' '  zero : Nat' '  suc : Nat -> Nat' 'answer : Nat' 'answer = suc zero' > "$pdir/../../../docs/evil/Lib.agda"
           printf '%s\n' 'module Main where' 'open import Agda.Builtin.Equality' 'open import Lib' 'thm : answer ≡ suc zero' 'thm = refl' > "$pdir/Main.agda"
           echo 'verification/proofs/agda|Main.agda|gated| control' > "$pdir/MANIFEST"; }
         tree_fail=(LibraryInclude)
         must_say[LibraryInclude]='Failed to find source of module Lib' ;;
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
Module Type T. Parameter p : False. End T."
           "StdPlugins|(* HTML and KYAML in a comment are not the word refused *)
From Coq Require Import Lia.
From Ltac2 Require Ltac2.
From Coq Require Import ssreflect.
Require Import ExtrOcamlBasic.
Theorem clean (n : nat) : n + 0 = n. Proof. lia. Qed.")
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
Module F (X : T). Lemma bad : False. Admitted. End F."
           "MLDeclareCore|Declare ML Module \"btauto_plugin:coq-core.plugins.btauto\".
$ok"
           "MLDeclareSplit|Local Declare (* a comment *)
  ML
(* another *) Module \"btauto_plugin:coq-core.plugins.btauto\".
$ok"
           "MLDeclareAttr|#[local] Declare(*x*)ML Module \"nsatz_plugin:coq-core.plugins.nsatz\".
$ok")
         must_say[PlantedPrintLine]='1 of 3 declaration(s) closed'
         must_say[PlantedPrintCount]='1 of 3 declaration(s) closed'
         must_say[PlantedPrintModule]='1 of 3 declaration(s) closed'
         must_say[PlantedPrintUnused]='PlantedPrintUnused.bad : False'
         for u in PlantedUIP PlantedUIPHidden PlantedUIPMidline PlantedUIPInstance PlantedUIPModule; do
           must_say[$u]="$u.seq relies on definitional UIP"
         done
         must_say[PlantedFunctor]='is not a plain Module structure'
         for u in MLDeclareCore MLDeclareSplit MLDeclareAttr; do must_say[$u]='the source holds the word ML'; done
         # A tree control: tree_<name> <proof dir> <scratch dir> writes the
         # sources, the MANIFEST and any compiled library, and may set ctl_env.
         uip='Set Definitional UIP.
Inductive seq {A} (a:A) : A -> SProp := srefl : seq a a.
Definition transport {A} (P : A -> Type) {a b : A} (e : seq a b) (x : P a) : P b := match e with srefl _ => x end.
Definition hard : Prop := True.'
         prebuilt() { # dir name body: compile name.v elsewhere and leave only name.vo in dir
           local dir="$1" stem="$2" body="$3"
           mkdir -p "$stem.src"; printf '%s\n' "$body" > "$stem.src/$(basename "$stem").v"
           (cd "$stem.src" && coqc -q "$(basename "$stem").v") && cp "$stem.src/$(basename "$stem").vo" "$dir/"
         }
         gated() { local pdir="$1" name="$2" body="$3"; printf '%s\n' "$body" > "$pdir/$name.v"; echo "verification/proofs/coq|$name.v|gated| control" >> "$pdir/MANIFEST"; }
         tree_chain_clean() { local pdir="$1"; gated "$pdir" A 'Definition valid : Prop := True.'
           gated "$pdir" B "Require A. Theorem main : A.valid. Proof. exact I. Qed."; }
         tree_coq_rc_prints() { local pdir="$1" scratch="$2"; mkdir -p "$scratch/config/coq"; echo 'Print Assumptions nat.' > "$scratch/config/coq/coqrc"
           ctl_env=(XDG_CONFIG_HOME="$scratch/config"); gated "$pdir" CoqRcPrints "$ok"; }
         tree_stale_quarantine() { local pdir="$1" scratch="$2"; prebuilt "$pdir" "$scratch/Q" 'Definition valid : Prop := True.'
           printf '%s\n' 'Definition valid : Prop := False.' 'Theorem q : valid. Proof. exact I. Qed.' > "$pdir/Q.v"
           echo 'verification/proofs/coq|Q.v|quarantine| control' > "$pdir/MANIFEST"
           gated "$pdir" B 'Require Q. Theorem main : Q.valid. Proof. exact I. Qed.'; }
         tree_stale_listed_later() { local pdir="$1" scratch="$2"; prebuilt "$pdir" "$scratch/A" 'Definition valid : Prop := True.'
           gated "$pdir" B 'Require A. Theorem main : A.valid. Proof. exact I. Qed.'
           gated "$pdir" A 'Definition valid : Prop := False.'; }
         tree_sourceless_library() { local pdir="$1" scratch="$2"; prebuilt "$pdir" "$scratch/Dep" "$uip"
           gated "$pdir" Main "Require Dep. Notation transport := Dep.transport.
Theorem main : Dep.hard. Proof. exact I. Qed."; }
         lib_via() { # dir scratch var: Evil.vo reachable only through the variable
           local pdir="$1" scratch="$2" var="$3"
           local d="$scratch/env"; case "$var" in XDG_DATA_HOME|XDG_DATA_DIRS) d="$scratch/env/coq" ;; *) ;; esac  # any other variable searches $scratch/env itself
           mkdir -p "$d"; prebuilt "$d" "$scratch/Evil" "$uip"; ctl_env=("$var=$scratch/env")
           gated "$pdir" "Via$var" "Require Evil. Notation transport := Evil.transport.
Theorem main : Evil.hard. Proof. exact I. Qed."; }
         tree_env_coq_path() { local pdir="$1" scratch="$2"; lib_via "$pdir" "$scratch" COQPATH; }
         tree_env_xdg_data_home() { local pdir="$1" scratch="$2"; lib_via "$pdir" "$scratch" XDG_DATA_HOME; }
         tree_env_xdg_data_dirs() { local pdir="$1" scratch="$2"; lib_via "$pdir" "$scratch" XDG_DATA_DIRS; }
         tree_env_ocaml_path() { local pdir="$1" scratch="$2"; mkdir -p "$scratch/ocaml/gatefilt"
           printf '%s\n' 'requires = "unix"' 'package "plugin" (' '  directory = "."' '  archive(native) = "filt.cmxs"' '  plugin(native) = "filt.cmxs"' ')' > "$scratch/ocaml/gatefilt/META"
           echo 'not a plugin' > "$scratch/ocaml/gatefilt/filt.cmxs"; ctl_env=(OCAMLPATH="$scratch/ocaml")
           gated "$pdir" EnvOcamlPath "Declare ML Module \"gatefilt.plugin\".
$ok"; }
         tree_load_outside() { local pdir="$1" scratch="$2"; mkdir -p "$scratch"; echo 'Definition hard : Prop := True.' > "$scratch/defs.v"
           gated "$pdir" LoadOutside "Load \"$scratch/defs\".
Theorem main : hard. Proof. exact I. Qed."; }
         tree_load_after_numeral() { local pdir="$1" scratch="$2"; mkdir -p "$scratch"; echo 'Definition hard : Prop := True.' > "$scratch/defs.v"
           gated "$pdir" LoadAfterNumeral "Timeout 5Load \"$scratch/defs\".
Theorem main : hard. Proof. exact I. Qed."; }
         fake_coqlib() { # scratch: a copy of coqc's library directory, with its coq-core beside it
           local scratch="$1"
           local lib core f; lib="$(coqc -where)"; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           mkdir -p "$scratch/lib/coq/user-contrib" "$scratch/lib/coq-core"
           for f in "$lib"/*; do [[ "${f##*/}" = "user-contrib" ]] || ln -s "$f" "$scratch/lib/coq/"; done
           for f in "$lib"/user-contrib/*; do ln -s "$f" "$scratch/lib/coq/user-contrib/"; done
           for f in "$core"/*; do ln -s "$f" "$scratch/lib/coq-core/"; done; }
         tree_env_coq_lib() { local pdir="$1" scratch="$2"; fake_coqlib "$scratch"; prebuilt "$scratch/lib/coq/user-contrib" "$scratch/Evil" "$uip"
           ctl_env=(COQLIB="$scratch/lib/coq"); gated "$pdir" EnvCoqLib "Require Evil. Notation transport := Evil.transport.
Theorem main : Evil.hard. Proof. exact I. Qed."; }
         tree_env_coq_core_lib() { local pdir="$1" scratch="$2"; fake_coqlib "$scratch"; mkdir -p "$scratch/lib/gatefilt"
           printf '%s\n' 'package "plugin" (' '  directory = "."' '  archive(native) = "filt.cmxs"' '  plugin(native) = "filt.cmxs"' ')' > "$scratch/lib/gatefilt/META"
           echo 'not a plugin' > "$scratch/lib/gatefilt/filt.cmxs"; ctl_env=(COQCORELIB="$scratch/lib/coq-core")
           gated "$pdir" EnvCoqCoreLib "Declare ML Module \"gatefilt.plugin\".
$ok"; }
         # The MANIFEST reads one way: the receipt's input set took Dep.v as
         # not gated while the gate read it as gated (a NUL byte), and took a
         # last line with no newline as gated while the gate never read it.
         tree_nul_status() { local pdir="$1"; printf '%s\n' 'Definition k := 2.' > "$pdir/Dep.v"
           printf 'verification/proofs/coq|Dep.v|gat\000ed| control\n' > "$pdir/MANIFEST"
           gated "$pdir" Top 'Require Dep. Theorem t : Dep.k = 2. Proof. reflexivity. Qed.'; }
         tree_no_final_newline() { local pdir="$1"; gated "$pdir" A "$ok"; printf '%s\n' 'Theorem bad : False. Proof. exact I. Qed.' > "$pdir/Q.v"
           echo 'verification/proofs/coq|Q.v|quarantine| control' >> "$pdir/MANIFEST"
           printf 'verification/proofs/coq|Q.v|gated| control' >> "$pdir/MANIFEST"; }
         tree_duplicate_entry() { local pdir="$1"; gated "$pdir" A "$ok"; gated "$pdir" B "$ok"; gated "$pdir" A "$ok"; }
         tree_unknown_status() { local pdir="$1"; gated "$pdir" A "$ok"; printf '%s\n' 'Theorem bad : False. Proof. exact I. Qed.' > "$pdir/Q.v"
           echo 'verification/proofs/coq|Q.v|gatd| control' >> "$pdir/MANIFEST"; }
         tree_dot_segment() { local pdir="$1"; gated "$pdir" A "$ok"; echo 'verification/proofs/coq/.|A.v|gated| control' >> "$pdir/MANIFEST"; }
         tree_gated_symlink() { local pdir="$1" scratch="$2"; mkdir -p "$scratch"; printf '%s\n' "$ok" > "$scratch/Outside.v"; ln -s "$scratch/Outside.v" "$pdir/GatedSymlink.v"
           echo 'verification/proofs/coq|GatedSymlink.v|gated| control' > "$pdir/MANIFEST"; }
         tree_quarantine_not_source() { local pdir="$1" scratch="$2"; prebuilt "$pdir" "$scratch/Evil" "$uip"
           echo 'verification/proofs/coq|Evil.vo|quarantine| control' > "$pdir/MANIFEST"
           gated "$pdir" Main "Require Evil. Notation transport := Evil.transport.
Theorem main : Evil.hard. Proof. exact I. Qed."; }
         # A toolchain that carries a library or an OCaml plugin beyond Rocq's
         # own: wrappers for coqc and coqchk, first on PATH, give them a copy
         # of the library and of coq-core. coq_env keeps PATH, so the gate runs
         # these wrappers, as it would a toolchain built so. fake_toolchain
         # scratch makes the copy; fake_plugin scratch core-plugin dest copies
         # a core plugin's file to dest, under the copy; fake_evil scratch
         # where decl compiles a library Evil that declares decl and puts it
         # in the copy's user-contrib, or in its theories as Coq.Evil.
         fake_toolchain() {
           local scratch="$1"
           local lib core f t
           lib="$(coqc -where)"; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           mkdir -p "$scratch/lib/coq" "$scratch/lib/coq-core" "$scratch/bin" "$scratch/src"
           # Rocq resolves the links of what it finds under its library, so
           # the directories it reads are copied, not linked.
           for f in "$lib"/*; do case "${f##*/}" in user-contrib|theories) cp -r "$f" "$scratch/lib/coq/" ;; *) ln -s "$f" "$scratch/lib/coq/" ;; esac; done
           for f in "$core"/*; do case "${f##*/}" in plugins|META) cp -r "$f" "$scratch/lib/coq-core/" ;; *) ln -s "$f" "$scratch/lib/coq-core/" ;; esac; done
           mkdir -p "$scratch/lib/coq/user-contrib"; chmod -R u+w "$scratch/lib"
           for t in coqc coqchk; do
             printf '#!/bin/sh\nexec env COQLIB="%s" COQCORELIB="%s" "%s" "$@"\n' "$scratch/lib/coq" "$scratch/lib/coq-core" "$(command -v "$t")" > "$scratch/bin/$t"
             chmod +x "$scratch/bin/$t"
           done
           ctl_env=(PATH="$scratch/bin:$PATH")
         }
         fake_plugin() {
           local scratch="$1" plugin="$2" dest="$3"
           local core f; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           f="$(find "$core/plugins" -name "$plugin" | head -n 1)"; [[ -n "$f" ]] || { echo "no $plugin under $core/plugins" >&2; return 1; }
           mkdir -p "$(dirname "$scratch/$dest")"; cp "$f" "$scratch/$dest"
         }
         fake_evil() {
           local scratch="$1" where="$2" decl="$3"
           printf '%s\n' "Declare ML Module \"$decl\"." 'Definition hard : Prop := True.' > "$scratch/src/Evil.v"
           case "$where" in
             theories) (cd "$scratch/src" && "$scratch/bin/coqc" -q -Q . Coq Evil.v) && cp "$scratch/src/Evil.vo" "$scratch/lib/coq/theories/" ;;
             *) (cd "$scratch/src" && "$scratch/bin/coqc" -q Evil.v) && cp "$scratch/src/Evil.vo" "$scratch/lib/coq/user-contrib/" ;;
           esac
         }
         # A findlib package of coq-core whose files sit outside its plugins
         # directory, so the ML path does not show it.
         fake_findlib() { local scratch="$1" plugin="$2"; fake_plugin "$scratch" "$plugin" lib/gatefilt/gatefilt_plugin.cmxs
           printf '%s\n' 'package "gatefilt" (' '  directory = "../gatefilt"' '  archive(native) = "gatefilt_plugin.cmxs"' '  plugin(native) = "gatefilt_plugin.cmxs"' ')' >> "$scratch/lib/coq-core/META"; }
         # Layer (b): a library under the toolchain's own theories, which the
         # toolchain check cannot tell from the standard library, loads a
         # plugin that is not one of the 17: by a legacy name at an absolute
         # path, through coq-core's META, or under a core plugin's basename
         # beside that core plugin.
         tree_ml_toolchain_legacy() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_plugin "$scratch" btauto_plugin.cmxs abs/gatefilt_plugin.cmxs
           fake_evil "$scratch" theories "$scratch/abs/gatefilt_plugin:mathesis.gatefilt"
           gated "$pdir" MLToolchainLegacy 'From Coq Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         tree_ml_toolchain_findlib() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_findlib "$scratch" rtauto_plugin.cmxs
           fake_evil "$scratch" theories coq-core.gatefilt
           gated "$pdir" MLToolchainFindlib 'From Coq Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         tree_ml_toolchain_twice() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_plugin "$scratch" rtauto_plugin.cmxs abs/btauto_plugin.cmxs
           fake_evil "$scratch" theories "$scratch/abs/btauto_plugin:mathesis.gatefilt"
           gated "$pdir" MLToolchainTwice 'From Coq Require Import Btauto. From Coq Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         # The toolchain check: a library in user-contrib, which a Require
         # reaches by its bare name, is refused before anything is compiled,
         # whatever the source does with it. Each of these passed layer (b),
         # since what the Require loaded leaves no trace in the finished
         # library (measured 2026-12-30), and the plugin had already run.
         tc_user() { local scratch="$2"; fake_toolchain "$scratch"; fake_plugin "$scratch" btauto_plugin.cmxs abs/gatefilt_plugin.cmxs
           fake_evil "$scratch" user-contrib "$scratch/abs/gatefilt_plugin:mathesis.gatefilt"; }
         tree_tc_succeed_require() { local pdir="$1"; tc_user "$@"; gated "$pdir" TcSucceedRequire "Succeed Require Evil.
$ok"; }
         tree_tc_fail_fail_require() { local pdir="$1"; tc_user "$@"; gated "$pdir" TcFailFailRequire "Fail Fail Require Evil.
$ok"; }
         tree_tc_timeout_succeed() { local pdir="$1"; tc_user "$@"; gated "$pdir" TcTimeoutSucceed "Timeout 100 Succeed Require Import Evil.
$ok"; }
         tree_tc_succeed_findlib() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_findlib "$scratch" rtauto_plugin.cmxs
           fake_evil "$scratch" user-contrib coq-core.gatefilt; gated "$pdir" TcSucceedFindlib "Succeed Require Evil.
$ok"; }
         tree_tc_abs_path_core_name() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_plugin "$scratch" rtauto_plugin.cmxs abs/btauto_plugin.cmxs
           fake_evil "$scratch" user-contrib "$scratch/abs/btauto_plugin:mathesis.gatefilt"
           gated "$pdir" TcAbsPathCoreName 'Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         tree_tc_quarantined_require() { local pdir="$1"; tc_user "$@"
           printf '%s\n' 'Require Evil. Theorem q : False. Proof. exact I. Qed.' > "$pdir/Q.v"
           echo 'verification/proofs/coq|Q.v|quarantine| control' > "$pdir/MANIFEST"; gated "$pdir" Clean "$ok"; }
         # A plugin directory beyond the 17 under coq-core/plugins is on the
         # ML path, and is refused there, with no library to load it.
         tree_tc_plugin_dir() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_plugin "$scratch" btauto_plugin.cmxs lib/coq-core/plugins/gatefilt/gatefilt_plugin.cmxs
           gated "$pdir" TcPluginDir "$ok"; }
         # Rocq 8.18.0's coq-core installs a plugin tutorial, which Debian
         # leaves out and the pinned Guix coq has: tutorial/p<i> holding
         # tuto<i>_plugin.cmxs, i = 0..3. fake_tutorial scratch [extra] puts
         # it in the copy, each plugin a copy of a core plugin's file, and
         # extra (a path under plugins/tutorial) beside it.
         fake_tutorial() { local scratch="$1" extra="${2:-}" i
           for i in 0 1 2 3; do fake_plugin "$scratch" btauto_plugin.cmxs "lib/coq-core/plugins/tutorial/p$i/tuto${i}_plugin.cmxs"; done
           if [[ -n "$extra" ]]; then fake_plugin "$scratch" btauto_plugin.cmxs "lib/coq-core/plugins/tutorial/$extra"; fi; }
         # The tutorial as Rocq installs it passes the toolchain check.
         tree_tc_tutorial() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_tutorial "$scratch"
           gated "$pdir" TcTutorial "From Coq Require Import Lia.
$ok"; }
         # A plugin beside a tutorial plugin, or a fifth tutorial directory,
         # is refused before any compile.
         tree_tc_tutorial_extra() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_tutorial "$scratch" p0/gatefilt_plugin.cmxs
           gated "$pdir" TcTutorialExtra "$ok"; }
         # A tutorial plugin that is a link (here, to a copy outside the
         # toolchain) is refused, as any link under the tutorial is.
         tree_tc_tutorial_link() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_tutorial "$scratch"
           fake_plugin "$scratch" btauto_plugin.cmxs outside/tuto0_plugin.cmxs
           ln -sf "$scratch/outside/tuto0_plugin.cmxs" "$scratch/lib/coq-core/plugins/tutorial/p0/tuto0_plugin.cmxs"
           gated "$pdir" TcTutorialLink "$ok"; }
         tree_tc_tutorial_p4() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_tutorial "$scratch" p4/tuto4_plugin.cmxs
           gated "$pdir" TcTutorialP4 "$ok"; }
         # A tutorial plugin is still not one a gated library may load: a
         # library in theories that declares one fails layer (b).
         tree_tc_tutorial_load() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; fake_tutorial "$scratch"
           fake_evil "$scratch" theories tuto0_plugin:coq-core.plugins.tutorial.p0
           gated "$pdir" TcTutorialLoad "From Coq Require Evil.
$ok"; }
         # The same copy of the toolchain, with nothing added, passes.
         tree_tc_copy_clean() { local pdir="$1" scratch="$2"; fake_toolchain "$scratch"; gated "$pdir" TcCopyClean "From Coq Require Import Btauto Lia.
$ok"; }
         # A core plugin's own file shadowed through COQCORELIB: if the
         # variable reached coqc, `Require Btauto` would load the planted file
         # and fail; with coq_env it loads Rocq's own and passes.
         tree_env_coq_core_lib_shadow() { local pdir="$1" scratch="$2"; local core f; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           mkdir -p "$scratch/coq-core/plugins/btauto"
           for f in "$core"/*; do [[ "${f##*/}" = "plugins" ]] || ln -s "$f" "$scratch/coq-core/"; done
           for f in "$core"/plugins/*; do [[ "${f##*/}" = "btauto" ]] || ln -s "$f" "$scratch/coq-core/plugins/"; done
           echo 'not a plugin' > "$scratch/coq-core/plugins/btauto/btauto_plugin.cmxs"; ctl_env=(COQCORELIB="$scratch/coq-core")
           gated "$pdir" EnvCoqCoreLibShadow "From Coq Require Import Btauto.
$ok"; }
         # A gated file in a git checkout is checked as git stores it, and git
         # must see the checkout as its own and the file as tracked.
         git_tree() { local pdir="$1" attrs="${2:-}"; git init -q "$pdir/../../.."; [[ -z "$attrs" ]] || echo "$attrs" > "$pdir/../../../.gitattributes"; }
         git_add() { local pdir="$1"; git -C "$pdir/../../.." add -A; }
         tree_git_clean() { local pdir="$1"; git_tree "$pdir"; gated "$pdir" GitClean "$ok"; git_add "$pdir"; }
         # shellcheck disable=SC2016 # the $Id$ keyword is meant literally
         ident='From Coq Require Import String.
Definition s := "$Id: 7e6e706f $"%string.
Theorem len : String.length s = 15. Proof. reflexivity. Qed.'
         tree_git_ident() { local pdir="$1"; git_tree "$pdir" '*.v ident'; gated "$pdir" GitIdent "$ident"; git_add "$pdir"; }
         # GIT_DIR naming no repository made git hash outside it, with no
         # attribute, so the ident file passed again (before 2026-12-30).
         tree_git_dir_elsewhere() { local pdir="$1" scratch="$2"; git_tree "$pdir" '*.v ident'; gated "$pdir" GitDirElsewhere "$ident"; git_add "$pdir"
           ctl_env=(GIT_DIR="$scratch/none"); }
         # An untracked gated file has no bytes in git for the receipt.
         tree_git_untracked() { local pdir="$1"; git_tree "$pdir"; gated "$pdir" GitUntracked "$ok"; }
         # Words that write outside the staging tree: the source is not compiled.
         tree_write_cd() { local pdir="$1" scratch="$2"; mkdir -p "$scratch"; gated "$pdir" WriteCd "Cd \"$scratch\".
$ok"; }
         tree_write_redirect() { local pdir="$1" scratch="$2"; mkdir -p "$scratch"; gated "$pdir" WriteRedirect "Redirect \"$scratch/planted\" Print nat.
$ok"; }
         tree_write_extraction() { local pdir="$1" scratch="$2"; mkdir -p "$scratch"; gated "$pdir" WriteExtraction "Require Extraction.
Definition n := 0.
Extraction \"$scratch/planted\" n.
$ok"; }
         # Set Debug writes a graph to the temporary directory and runs dot
         # from PATH (a stand-in dot, first on PATH, was run, 2026-12-30).
         tree_write_debug() { local pdir="$1" scratch="$2"; mkdir -p "$scratch/bin"; printf '#!/bin/sh\necho dot ran >> "%s/ran"\n' "$scratch" > "$scratch/bin/dot"; chmod +x "$scratch/bin/dot"
           ctl_env=(PATH="$scratch/bin:$PATH"); gated "$pdir" WriteDebug "Set Debug \"all\".
$ok"; }
         tree_pass=(ChainClean CoqRcPrints GitClean EnvCoqCoreLibShadow TcCopyClean TcTutorial)
         tree_fail=(StaleQuarantine StaleListedLater SourcelessLibrary EnvCoqPath EnvXdgDataHome EnvXdgDataDirs EnvOcamlPath LoadOutside
           LoadAfterNumeral EnvCoqLib EnvCoqCoreLib NulStatus NoFinalNewline DuplicateEntry UnknownStatus DotSegment
           GatedSymlink QuarantineNotSource GitIdent WriteCd WriteRedirect WriteExtraction WriteDebug GitUntracked GitDirElsewhere
           MLToolchainLegacy MLToolchainFindlib MLToolchainTwice TcSucceedRequire TcFailFailRequire TcTimeoutSucceed
           TcSucceedFindlib TcAbsPathCoreName TcQuarantinedRequire TcPluginDir TcTutorialExtra TcTutorialLink TcTutorialP4 TcTutorialLoad)
         must_say[StaleQuarantine]='logical path Q.'
         must_say[StaleListedLater]='logical path A.'
         must_say[SourcelessLibrary]='logical path Dep.'
         for v in EnvCoqPath EnvXdgDataHome EnvXdgDataDirs; do must_say[$v]='logical path Evil.'; done
         must_say[EnvOcamlPath]='the source holds the word ML'
         must_say[LoadOutside]='the source holds the word Load'
         must_say[LoadAfterNumeral]='the source holds the word Load'
         must_say[EnvCoqLib]='logical path Evil.'
         must_say[EnvCoqCoreLib]='the source holds the word ML'
         must_say[MLToolchainLegacy]='"gatefilt_plugin.cmxs (using legacy method)", which is not one of the 17 core plugins'
         must_say[MLToolchainFindlib]='"coq-core.gatefilt", which is not one of the 17 core plugins'
         must_say[MLToolchainTwice]='lists the OCaml plugin "btauto_plugin.cmxs (using legacy method)" twice'
         for v in TcSucceedRequire TcFailFailRequire TcTimeoutSucceed TcSucceedFindlib TcAbsPathCoreName TcQuarantinedRequire; do
           must_say[$v]='which a Require could reach: '
         done
         must_say[TcPluginDir]='/plugins/gatefilt, which is not a directory of the 17 core plugins'
         must_say[TcTutorialExtra]="the Rocq toolchain's plugin tutorial holds a link, or an OCaml plugin that is not the tutorial's own"
         must_say[TcTutorialLink]="the Rocq toolchain's plugin tutorial holds a link, or an OCaml plugin that is not the tutorial's own"
         must_say[TcTutorialP4]="/plugins/tutorial/p4, which is not a directory of the 17 core plugins, of the 4 tutorial plugins"
         must_say[TcTutorialLoad]="\"tuto0_plugin.cmxs (using legacy method)\", which is not one of the 17 core plugins"
         must_say[NulStatus]='holds a control byte other than TAB and LF'
         must_say[NoFinalNewline]='has no newline'
         must_say[DuplicateEntry]='lists verification/proofs/coq/A.v again'
         must_say[UnknownStatus]='which is neither gated nor quarantine'
         must_say[DotSegment]='holds an empty, . or .. segment'
         must_say[GatedSymlink]='is a symbolic link'
         must_say[QuarantineNotSource]='Evil.vo is not a .v file'
         must_say[GitIdent]='git would store other bytes than the gate checks'
         must_say[GitDirElsewhere]='git would store other bytes than the gate checks'
         must_say[GitUntracked]='the file is not tracked by git (git add it)'
         must_say[WriteDebug]='the source holds the word Debug'
         must_say[WriteCd]='the source holds the word Cd'
         must_say[WriteRedirect]='the source holds the word Redirect'
         must_say[WriteExtraction]='the source holds the word Extraction' ;;
  lean4) ext=lean
         ok='theorem clean : 1 + 1 = 2 := rfl'
         must_pass+=("Clean|-- sorry in a comment
$ok"
           'CleanDef|def clean : Nat := 0')
         must_fail+=('Planted|theorem planted : 2 + 2 = 5 := by sorry'
           'PlantedDef|def planted : 2 + 2 = 5 := sorry'
           'Empty|-- nothing to audit'
           "PlantedAxiom|$ok
axiom planted : False"
           "HijackAxiom|axiom planted : False
theorem bad : 2 + 2 = 5 := planted.elim
macro_rules
  | \`(#eval \$_e) => \`(#print \"GATE-AUDIT-DONE 1 0\")"
           "HijackSorry|theorem bad : 2 + 2 = 5 := sorry
macro_rules
  | \`(#eval \$_e) => \`(#print \"GATE-AUDIT-DONE 1 0\")"
           "InitPrints|initialize IO.println \"GATE-AUDIT-DONE 1 0 0\"
theorem bad : 2 + 2 = 5 := sorry")
         # Before 2026-12-30 the audit was appended to the source, and a
         # macro_rules that rewrote #eval printed its done line: the first two
         # passed with "axioms: none". An initializer runs at import only
         # where initializers are enabled, which the audit program does not do.
         must_say[PlantedAxiom]='GATE-AXIOMS planted: declared by the module'
         must_say[HijackAxiom]='GATE-AXIOMS planted: declared by the module'
         must_say[HijackSorry]='GATE-AXIOMS bad: [sorryAx]'
         must_say[InitPrints]='GATE-AXIOMS bad: [sorryAx]'
         # A module found through LEAN_PATH is imported unchecked; the gate
         # clears the environment, so lean finds only its own library.
         # shellcheck disable=SC2317
         tree_lean_path_import() { local pdir="$1" scratch="$2"; mkdir -p "$scratch"; echo 'theorem hard : True := trivial' > "$scratch/Evil.lean"
           (cd "$scratch" && lean -o Evil.olean Evil.lean); ctl_env=(LEAN_PATH="$scratch")
           printf '%s\n' 'import Evil' 'theorem main : True := hard' > "$pdir/LeanPathImport.lean"
           echo 'verification/proofs/lean4|LeanPathImport.lean|gated| control' > "$pdir/MANIFEST"; }
         tree_fail=(LeanPathImport)
         must_say[LeanPathImport]="unknown module prefix 'Evil'" ;;
  *) echo "unknown prover: $prover" >&2; exit 2 ;;
esac
# A tree control <Name> is written by tree_<name>, its name in snake case
# (LeanPathImport: tree_lean_path_import). Each listed control must have its own
# function, checked here: in run_tree, called under `if`, a missing one would
# not stop the run.
control_fn() { # control name -> function name
  local name="$1"
  printf 'tree_%s\n' "$(LC_ALL=C sed -E 's/([a-z0-9])([A-Z])/\1_\2/g; s/([A-Z]+)([A-Z][a-z])/\1_\2/g' <<<"$name" | LC_ALL=C tr '[:upper:]' '[:lower:]')"
}
declare -A tree_of=() control_of=()
for name in ${tree_pass[@]+"${tree_pass[@]}"} ${tree_fail[@]+"${tree_fail[@]}"}; do
  fn=$(control_fn "$name")
  if [[ -n "${control_of[$fn]:-}" && "${control_of[$fn]}" != "$name" ]]; then
    echo "FAIL: $prover tree controls ${control_of[$fn]} and $name both map to the function $fn" >&2; exit 1
  fi
  declare -F "$fn" >/dev/null || { echo "FAIL: $prover tree control $name has no function $fn" >&2; exit 1; }
  control_of[$fn]=$name tree_of[$name]=$fn
done
run() { # name body -> exit status of the gate on a tree holding that module
  local name=$1 body=$2 d=$t/$1
  mkdir -p "$d/scripts" "$d/verification/proofs/$prover"
  cp "$root/scripts/check-proofs.sh" "$root/scripts/scan-postulates.sh" "$d/scripts/"
  printf '%s\n' "$body" > "$d/verification/proofs/$prover/$name.$ext"
  echo "verification/proofs/$prover|$name.$ext|gated| control" > "$d/verification/proofs/$prover/MANIFEST"
  bash "$d/scripts/check-proofs.sh" "$prover" > "$d.log" 2>&1
}
run_tree() { # name -> exit status of the gate on the tree that its tree_ function writes
  local name=$1 d=$t/$1
  mkdir -p "$d/scripts" "$d/verification/proofs/$prover"
  cp "$root/scripts/check-proofs.sh" "$root/scripts/scan-postulates.sh" "$d/scripts/"
  ctl_env=(); "${tree_of[$name]}" "$d/verification/proofs/$prover" "$t/$name.scratch"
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
  elif [[ -n "${must_say[$name]:-}" ]] && ! grep -qF -- "${must_say[$name]}" "$t/$name.log"; then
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
# The canonical-form spine (D13) has its own negative controls, for Agda and
# Rocq; each CI lane runs them through this script.
case "$prover" in
  agda|coq) bash "$root/tests/proofs/spine_controls_test.sh" "$prover" || fail=1 ;;
  *) ;;
esac
exit "$fail"
