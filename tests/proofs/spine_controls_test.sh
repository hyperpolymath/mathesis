#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# The negative controls of the canonical-form spine (D13), moved from
# metadatastician/kyq with their theorems (its run_controls): each file under
# tests/proofs/controls/<prover>/ must be refused by the prover, and its output
# must hold the named text, so that it is not refused for some other reason.
# The Agda lane also plants a module that imports CodecPrelude beside
# Agda.Builtin.Nat, or beside Agda.Builtin.Equality: CodecPrelude binds those
# BUILTINs itself, so the two must not be imported together. A module that
# imports the whole spine must pass, so that a broken spine or a broken command
# does not read as a refusal.
# The sources are copied into a scratch tree first, so no compiled file is
# left in the repository.
# Usage: bash tests/proofs/spine_controls_test.sh agda|coq
# Needs the prover on PATH; an absent prover fails.
set -euo pipefail
export LC_ALL=C.UTF-8
prover=${1:?usage: spine_controls_test.sh agda|coq}
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
proofs=verification/proofs controls=tests/proofs/controls
fail=0

die() {
  local message=$1
  echo "FAIL: $message" >&2
  exit 1
}

# file<TAB>expected substring of the checker's refusal
agda_table=$'CanonRespNoWF.agda\t⊤ !=< (WF v)
IsortUniqueNoDistinct.agda\t⊤ !=< (DistinctKeys xs)
UnsortedIsNF.agda\tfalse != true of type Bool'
coq_table=$'UnsortedIsFixed.v\tUnable to unify'

# coqc runs as the gate runs it (coq_env of scripts/check-proofs.sh): from an
# empty environment, so that no search path of the runner reaches it.
coq_env() {
  env -i PATH="$PATH" HOME="$t/empty" XDG_CONFIG_HOME="$t/empty" \
    XDG_DATA_HOME="$t/empty" XDG_DATA_DIRS="$t/empty" "$@"
}

# check_agda and check_coq are called as "check_$prover".
# shellcheck disable=SC2317
check_agda() {
  local file=$1
  (cd "$t" && agda --safe --without-K --cubical-compatible --no-libraries \
    -i "$proofs/agda" -i "$controls/agda" "$controls/agda/$file" 2>&1)
}

# shellcheck disable=SC2317
check_coq() {
  local file=$1
  (cd "$t" && coq_env coqc -q -Q "$proofs/coq" "" "$controls/coq/$file" 2>&1)
}

must_refuse() {
  local file=$1 want=$2 out
  if out=$("check_$prover" "$file"); then
    echo "FAIL: $prover spine control $file was accepted (it must be refused)"; fail=1
  elif ! grep -qF -- "$want" <<<"$out"; then
    echo "FAIL: $prover spine control $file is refused, but not with '$want'"; printf '%s\n' "$out"; fail=1
  else
    echo "PASS: $prover spine control $file is refused ($want)"
  fi
}

must_accept() {
  local file=$1 out
  if out=$("check_$prover" "$file"); then
    echo "PASS: $prover spine control $file is accepted"
  else
    echo "FAIL: $prover spine control $file should be accepted"; printf '%s\n' "$out"; fail=1
  fi
}

# The controls on disk must be exactly those of the table.
same_files() {
  local table=$1 ext=$2 listed on_disk
  listed=$(cut -f1 <<<"$table" | sort)
  on_disk=$(cd "$root/$controls/$prover" && printf '%s\n' *."$ext" | sort)
  [[ "$listed" == "$on_disk" ]] || die "the controls in $controls/$prover differ from the table in this script"
}

plant_clash() {
  local name=$1 builtin=$2
  printf '%s\n' "module $name where" 'open import CodecPrelude' "open import Agda.Builtin.$builtin" \
    > "$t/$controls/agda/$name.agda"
}

# Agda keeps the interfaces of its own primitive modules in <data dir>/lib/prim/_build.
# A packaged Agda whose store path is read-only and ships without them (the
# pinned Guix agda 2.7.0.1) cannot check any module, so this gives it a writable
# copy of its data directory, as scripts/check-proofs.sh does. The copy holds
# Agda's own library unchanged; only the interfaces are written there.
writable_agda_data() {
  local agda_data
  [[ -z "${Agda_datadir:-}" ]] || return 0
  agda_data="$(agda --print-agda-data-dir 2>/dev/null || true)"
  if [[ -n "$agda_data" && ! -d "$agda_data/lib/prim/_build" && ! -w "$agda_data/lib/prim" ]]; then
    Agda_datadir="$t/agda-data"
    mkdir -p "$Agda_datadir"
    cp -r "$agda_data/." "$Agda_datadir/" || die "could not copy Agda's data directory $agda_data"
    chmod -R u+w "$Agda_datadir"
    export Agda_datadir
    echo "Agda data directory is read-only without interfaces; using a writable copy"
  fi
}

run_agda() {
  local file want
  command -v agda >/dev/null || die "agda not found on PATH"
  writable_agda_data
  same_files "$agda_table" agda
  mkdir -p "$t/$proofs/agda" "$t/$controls/agda"
  cp "$root/$proofs"/agda/Codec*.agda "$t/$proofs/agda/"
  cp "$root/$controls"/agda/*.agda "$t/$controls/agda/"
  printf '%s\n' 'module SpineSanity (Num : Set) where' 'open import CodecPrelude' 'open import CodecOrder' \
    'open import CodecValue Num' 'open import CodecUnique Num' 'open import CodecRecursive Num' \
    > "$t/$controls/agda/SpineSanity.agda"
  must_accept SpineSanity.agda
  while IFS=$'\t' read -r file want; do must_refuse "$file" "$want"; done <<<"$agda_table"
  plant_clash NatClash Nat
  must_refuse NatClash.agda 'Duplicate binding for built-in thing NATURAL'
  plant_clash EqualityClash Equality
  must_refuse EqualityClash.agda 'Duplicate binding for built-in thing EQUALITY'
}

run_coq() {
  local file want out
  command -v coqc >/dev/null || die "coqc not found on PATH"
  same_files "$coq_table" v
  mkdir -p "$t/$proofs/coq" "$t/$controls/coq" "$t/empty"
  cp "$root/$proofs/coq/CodecSpine.v" "$t/$proofs/coq/"
  cp "$root/$controls"/coq/*.v "$t/$controls/coq/"
  out=$(cd "$t/$proofs/coq" && coq_env coqc -q CodecSpine.v 2>&1) || die "CodecSpine.v does not compile: $out"
  printf '%s\n' 'Require Import CodecSpine.' 'Check nf_unique.' > "$t/$controls/coq/SpineSanity.v"
  must_accept SpineSanity.v
  while IFS=$'\t' read -r file want; do must_refuse "$file" "$want"; done <<<"$coq_table"
}

case "$prover" in
  agda) run_agda ;;
  coq) run_coq ;;
  *) echo "unknown prover: $prover" >&2; exit 2 ;;
esac
exit "$fail"
