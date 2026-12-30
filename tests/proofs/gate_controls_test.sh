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
postulate X : Set')
         # An .agda-lib beside the sources took a gated module's import from a
         # repository file outside its source root, which the audit did not
         # scan and the receipt's cone omits (passed before 2026-12-30).
         # shellcheck disable=SC2317
         tree_LibraryInclude() { mkdir -p "$1/../../../docs/evil"
           printf '%s\n' 'name: mathesis' 'include: . ../../../docs/evil' > "$1/mathesis.agda-lib"
           printf '%s\n' 'module Lib where' 'data Nat : Set where' '  zero : Nat' '  suc : Nat -> Nat' 'answer : Nat' 'answer = suc zero' > "$1/../../../docs/evil/Lib.agda"
           printf '%s\n' 'module Main where' 'open import Agda.Builtin.Equality' 'open import Lib' 'thm : answer ≡ suc zero' 'thm = refl' > "$1/Main.agda"
           echo 'verification/proofs/agda|Main.agda|gated| control' > "$1/MANIFEST"; }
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
         tree_LoadAfterNumeral() { mkdir -p "$2"; echo 'Definition hard : Prop := True.' > "$2/defs.v"
           gated "$1" LoadAfterNumeral "Timeout 5Load \"$2/defs\".
Theorem main : hard. Proof. exact I. Qed."; }
         fake_coqlib() { # scratch: a copy of coqc's library directory, with its coq-core beside it
           local lib core f; lib="$(coqc -where)"; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           mkdir -p "$1/lib/coq/user-contrib" "$1/lib/coq-core"
           for f in "$lib"/*; do [ "${f##*/}" = user-contrib ] || ln -s "$f" "$1/lib/coq/"; done
           for f in "$lib"/user-contrib/*; do ln -s "$f" "$1/lib/coq/user-contrib/"; done
           for f in "$core"/*; do ln -s "$f" "$1/lib/coq-core/"; done; }
         tree_EnvCoqLib() { fake_coqlib "$2"; prebuilt "$2/lib/coq/user-contrib" "$2/Evil" "$uip"
           ctl_env=(COQLIB="$2/lib/coq"); gated "$1" EnvCoqLib "Require Evil. Notation transport := Evil.transport.
Theorem main : Evil.hard. Proof. exact I. Qed."; }
         tree_EnvCoqCoreLib() { fake_coqlib "$2"; mkdir -p "$2/lib/gatefilt"
           printf '%s\n' 'package "plugin" (' '  directory = "."' '  archive(native) = "filt.cmxs"' '  plugin(native) = "filt.cmxs"' ')' > "$2/lib/gatefilt/META"
           echo 'not a plugin' > "$2/lib/gatefilt/filt.cmxs"; ctl_env=(COQCORELIB="$2/lib/coq-core")
           gated "$1" EnvCoqCoreLib "Declare ML Module \"gatefilt.plugin\".
$ok"; }
         # The MANIFEST reads one way: the receipt's input set took Dep.v as
         # not gated while the gate read it as gated (a NUL byte), and took a
         # last line with no newline as gated while the gate never read it.
         tree_NulStatus() { printf '%s\n' 'Definition k := 2.' > "$1/Dep.v"
           printf 'verification/proofs/coq|Dep.v|gat\000ed| control\n' > "$1/MANIFEST"
           gated "$1" Top 'Require Dep. Theorem t : Dep.k = 2. Proof. reflexivity. Qed.'; }
         tree_NoFinalNewline() { gated "$1" A "$ok"; printf '%s\n' 'Theorem bad : False. Proof. exact I. Qed.' > "$1/Q.v"
           echo 'verification/proofs/coq|Q.v|quarantine| control' >> "$1/MANIFEST"
           printf 'verification/proofs/coq|Q.v|gated| control' >> "$1/MANIFEST"; }
         tree_DuplicateEntry() { gated "$1" A "$ok"; gated "$1" B "$ok"; gated "$1" A "$ok"; }
         tree_UnknownStatus() { gated "$1" A "$ok"; printf '%s\n' 'Theorem bad : False. Proof. exact I. Qed.' > "$1/Q.v"
           echo 'verification/proofs/coq|Q.v|gatd| control' >> "$1/MANIFEST"; }
         tree_DotSegment() { gated "$1" A "$ok"; echo 'verification/proofs/coq/.|A.v|gated| control' >> "$1/MANIFEST"; }
         tree_GatedSymlink() { mkdir -p "$2"; printf '%s\n' "$ok" > "$2/Outside.v"; ln -s "$2/Outside.v" "$1/GatedSymlink.v"
           echo 'verification/proofs/coq|GatedSymlink.v|gated| control' > "$1/MANIFEST"; }
         tree_QuarantineNotSource() { prebuilt "$1" "$2/Evil" "$uip"
           echo 'verification/proofs/coq|Evil.vo|quarantine| control' > "$1/MANIFEST"
           gated "$1" Main "Require Evil. Notation transport := Evil.transport.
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
           local lib core f t
           lib="$(coqc -where)"; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           mkdir -p "$1/lib/coq" "$1/lib/coq-core" "$1/bin" "$1/src"
           # Rocq resolves the links of what it finds under its library, so
           # the directories it reads are copied, not linked.
           for f in "$lib"/*; do case "${f##*/}" in user-contrib|theories) cp -r "$f" "$1/lib/coq/" ;; *) ln -s "$f" "$1/lib/coq/" ;; esac; done
           for f in "$core"/*; do case "${f##*/}" in plugins|META) cp -r "$f" "$1/lib/coq-core/" ;; *) ln -s "$f" "$1/lib/coq-core/" ;; esac; done
           mkdir -p "$1/lib/coq/user-contrib"; chmod -R u+w "$1/lib"
           for t in coqc coqchk; do
             printf '#!/bin/sh\nexec env COQLIB="%s" COQCORELIB="%s" "%s" "$@"\n' "$1/lib/coq" "$1/lib/coq-core" "$(command -v "$t")" > "$1/bin/$t"
             chmod +x "$1/bin/$t"
           done
           ctl_env=(PATH="$1/bin:$PATH")
         }
         fake_plugin() {
           local core f; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           f="$(find "$core/plugins" -name "$2" | head -n 1)"; [ -n "$f" ] || { echo "no $2 under $core/plugins" >&2; return 1; }
           mkdir -p "$(dirname "$1/$3")"; cp "$f" "$1/$3"
         }
         fake_evil() {
           printf '%s\n' "Declare ML Module \"$3\"." 'Definition hard : Prop := True.' > "$1/src/Evil.v"
           case "$2" in
             theories) (cd "$1/src" && "$1/bin/coqc" -q -Q . Coq Evil.v) && cp "$1/src/Evil.vo" "$1/lib/coq/theories/" ;;
             *) (cd "$1/src" && "$1/bin/coqc" -q Evil.v) && cp "$1/src/Evil.vo" "$1/lib/coq/user-contrib/" ;;
           esac
         }
         # A findlib package of coq-core whose files sit outside its plugins
         # directory, so the ML path does not show it.
         fake_findlib() { fake_plugin "$1" "$2" lib/gatefilt/gatefilt_plugin.cmxs
           printf '%s\n' 'package "gatefilt" (' '  directory = "../gatefilt"' '  archive(native) = "gatefilt_plugin.cmxs"' '  plugin(native) = "gatefilt_plugin.cmxs"' ')' >> "$1/lib/coq-core/META"; }
         # Layer (b): a library under the toolchain's own theories, which the
         # toolchain check cannot tell from the standard library, loads a
         # plugin that is not one of the 17: by a legacy name at an absolute
         # path, through coq-core's META, or under a core plugin's basename
         # beside that core plugin.
         tree_MLToolchainLegacy() { fake_toolchain "$2"; fake_plugin "$2" btauto_plugin.cmxs abs/gatefilt_plugin.cmxs
           fake_evil "$2" theories "$2/abs/gatefilt_plugin:mathesis.gatefilt"
           gated "$1" MLToolchainLegacy 'From Coq Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         tree_MLToolchainFindlib() { fake_toolchain "$2"; fake_findlib "$2" rtauto_plugin.cmxs
           fake_evil "$2" theories coq-core.gatefilt
           gated "$1" MLToolchainFindlib 'From Coq Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         tree_MLToolchainTwice() { fake_toolchain "$2"; fake_plugin "$2" rtauto_plugin.cmxs abs/btauto_plugin.cmxs
           fake_evil "$2" theories "$2/abs/btauto_plugin:mathesis.gatefilt"
           gated "$1" MLToolchainTwice 'From Coq Require Import Btauto. From Coq Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         # The toolchain check: a library in user-contrib, which a Require
         # reaches by its bare name, is refused before anything is compiled,
         # whatever the source does with it. Each of these passed layer (b),
         # since what the Require loaded leaves no trace in the finished
         # library (measured 2026-12-30), and the plugin had already run.
         tc_user() { fake_toolchain "$2"; fake_plugin "$2" btauto_plugin.cmxs abs/gatefilt_plugin.cmxs
           fake_evil "$2" user-contrib "$2/abs/gatefilt_plugin:mathesis.gatefilt"; }
         tree_TcSucceedRequire() { tc_user "$@"; gated "$1" TcSucceedRequire "Succeed Require Evil.
$ok"; }
         tree_TcFailFailRequire() { tc_user "$@"; gated "$1" TcFailFailRequire "Fail Fail Require Evil.
$ok"; }
         tree_TcTimeoutSucceed() { tc_user "$@"; gated "$1" TcTimeoutSucceed "Timeout 100 Succeed Require Import Evil.
$ok"; }
         tree_TcSucceedFindlib() { fake_toolchain "$2"; fake_findlib "$2" rtauto_plugin.cmxs
           fake_evil "$2" user-contrib coq-core.gatefilt; gated "$1" TcSucceedFindlib "Succeed Require Evil.
$ok"; }
         tree_TcAbsPathCoreName() { fake_toolchain "$2"; fake_plugin "$2" rtauto_plugin.cmxs abs/btauto_plugin.cmxs
           fake_evil "$2" user-contrib "$2/abs/btauto_plugin:mathesis.gatefilt"
           gated "$1" TcAbsPathCoreName 'Require Evil. Theorem main : Evil.hard. Proof. exact I. Qed.'; }
         tree_TcQuarantinedRequire() { tc_user "$@"
           printf '%s\n' 'Require Evil. Theorem q : False. Proof. exact I. Qed.' > "$1/Q.v"
           echo 'verification/proofs/coq|Q.v|quarantine| control' > "$1/MANIFEST"; gated "$1" Clean "$ok"; }
         # A plugin directory beyond the 17 under coq-core/plugins is on the
         # ML path, and is refused there, with no library to load it.
         tree_TcPluginDir() { fake_toolchain "$2"; fake_plugin "$2" btauto_plugin.cmxs lib/coq-core/plugins/gatefilt/gatefilt_plugin.cmxs
           gated "$1" TcPluginDir "$ok"; }
         # The same copy of the toolchain, with nothing added, passes.
         tree_TcCopyClean() { fake_toolchain "$2"; gated "$1" TcCopyClean "From Coq Require Import Btauto Lia.
$ok"; }
         # A core plugin's own file shadowed through COQCORELIB: if the
         # variable reached coqc, `Require Btauto` would load the planted file
         # and fail; with coq_env it loads Rocq's own and passes.
         tree_EnvCoqCoreLibShadow() { local core f; core="$(coqc -config | sed -n 's/^COQCORELIB=//p')"
           mkdir -p "$2/coq-core/plugins/btauto"
           for f in "$core"/*; do [ "${f##*/}" = plugins ] || ln -s "$f" "$2/coq-core/"; done
           for f in "$core"/plugins/*; do [ "${f##*/}" = btauto ] || ln -s "$f" "$2/coq-core/plugins/"; done
           echo 'not a plugin' > "$2/coq-core/plugins/btauto/btauto_plugin.cmxs"; ctl_env=(COQCORELIB="$2/coq-core")
           gated "$1" EnvCoqCoreLibShadow "From Coq Require Import Btauto.
$ok"; }
         # A gated file in a git checkout is checked as git stores it, and git
         # must see the checkout as its own and the file as tracked.
         git_tree() { git init -q "$1/../../.."; [ -z "${2:-}" ] || echo "$2" > "$1/../../../.gitattributes"; }
         git_add() { git -C "$1/../../.." add -A; }
         tree_GitClean() { git_tree "$1"; gated "$1" GitClean "$ok"; git_add "$1"; }
         # shellcheck disable=SC2016 # the $Id$ keyword is meant literally
         ident='From Coq Require Import String.
Definition s := "$Id: 7e6e706f $"%string.
Theorem len : String.length s = 15. Proof. reflexivity. Qed.'
         tree_GitIdent() { git_tree "$1" '*.v ident'; gated "$1" GitIdent "$ident"; git_add "$1"; }
         # GIT_DIR naming no repository made git hash outside it, with no
         # attribute, so the ident file passed again (before 2026-12-30).
         tree_GitDirElsewhere() { git_tree "$1" '*.v ident'; gated "$1" GitDirElsewhere "$ident"; git_add "$1"
           ctl_env=(GIT_DIR="$2/none"); }
         # An untracked gated file has no bytes in git for the receipt.
         tree_GitUntracked() { git_tree "$1"; gated "$1" GitUntracked "$ok"; }
         # Words that write outside the staging tree: the source is not compiled.
         tree_WriteCd() { mkdir -p "$2"; gated "$1" WriteCd "Cd \"$2\".
$ok"; }
         tree_WriteRedirect() { mkdir -p "$2"; gated "$1" WriteRedirect "Redirect \"$2/planted\" Print nat.
$ok"; }
         tree_WriteExtraction() { mkdir -p "$2"; gated "$1" WriteExtraction "Require Extraction.
Definition n := 0.
Extraction \"$2/planted\" n.
$ok"; }
         # Set Debug writes a graph to the temporary directory and runs dot
         # from PATH (a stand-in dot, first on PATH, was run, 2026-12-30).
         tree_WriteDebug() { mkdir -p "$2/bin"; printf '#!/bin/sh\necho dot ran >> "%s/ran"\n' "$2" > "$2/bin/dot"; chmod +x "$2/bin/dot"
           ctl_env=(PATH="$2/bin:$PATH"); gated "$1" WriteDebug "Set Debug \"all\".
$ok"; }
         tree_pass=(ChainClean CoqRcPrints GitClean EnvCoqCoreLibShadow TcCopyClean)
         tree_fail=(StaleQuarantine StaleListedLater SourcelessLibrary EnvCoqPath EnvXdgDataHome EnvXdgDataDirs EnvOcamlPath LoadOutside
           LoadAfterNumeral EnvCoqLib EnvCoqCoreLib NulStatus NoFinalNewline DuplicateEntry UnknownStatus DotSegment
           GatedSymlink QuarantineNotSource GitIdent WriteCd WriteRedirect WriteExtraction WriteDebug GitUntracked GitDirElsewhere
           MLToolchainLegacy MLToolchainFindlib MLToolchainTwice TcSucceedRequire TcFailFailRequire TcTimeoutSucceed
           TcSucceedFindlib TcAbsPathCoreName TcQuarantinedRequire TcPluginDir)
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
         tree_LeanPathImport() { mkdir -p "$2"; echo 'theorem hard : True := trivial' > "$2/Evil.lean"
           (cd "$2" && lean -o Evil.olean Evil.lean); ctl_env=(LEAN_PATH="$2")
           printf '%s\n' 'import Evil' 'theorem main : True := hard' > "$1/LeanPathImport.lean"
           echo 'verification/proofs/lean4|LeanPathImport.lean|gated| control' > "$1/MANIFEST"; }
         tree_fail=(LeanPathImport)
         must_say[LeanPathImport]="unknown module prefix 'Evil'" ;;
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
