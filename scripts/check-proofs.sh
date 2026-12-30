#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
#
# check-proofs.sh <prover>            prover in: idris2 | lean4 | agda | coq
# check-proofs.sh <prover> --entries  print the MANIFEST entries the gate reads
#                                     (see manifest_entries) and check nothing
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
# Blank lines and lines whose first non-blank character is # are ignored.
# Anything else must be an entry; manifest_entries below says what it refuses.
#
# Exit: 0 = every gated module compiles AND every quarantined module still fails
#           AND every proof file on disk is listed; 1 = otherwise; 2 = misuse.

set -euo pipefail

PROVER="${1:-}" MODE="${2:-}"
case "$PROVER" in idris2|lean4|agda|coq) ;; *) PROVER="" ;; esac
case "$#:$MODE" in 1:|2:--entries) ;; *) PROVER="" ;; esac
[[ -n "$PROVER" ]] || { echo "usage: $(basename "$0") <idris2|lean4|agda|coq> [--entries]" >&2; exit 2; }

# This script lives in <repo-root>/scripts/ ; run everything from the repo root.
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ROOT="$PWD"
PROOF_DIR="verification/proofs/$PROVER"
MANIFEST_FILE="$PROOF_DIR/MANIFEST"

# --- the MANIFEST has one reader ------------------------------------------------
# manifest_entries prints each entry of the MANIFEST as it is written
# (root|module|status|note), one a line, or fails; a caller takes its output
# only when it succeeds. The gate below checks what it prints, and
# scripts/grade-receipt.sh takes the gated entries of `check-proofs.sh <prover>
# --entries` as the receipt's input set, so the two cannot read different
# modules as gated. Until 2026-12-30 each read the file itself, the gate with
# bash's read and the receipt with awk. bash's read drops a NUL byte, so a
# status written gat<NUL>ed made a module gated here and absent from the input
# set, and a theorem that relied on it was receipted without its bytes; and it
# skips a last line with no newline, so a module listed again there as gated
# was in the input set and never audited (both measured 2026-12-30). Refused:
#   - a control byte other than TAB and LF (NUL and CR among them);
#   - a file that is not empty and does not end in LF;
#   - an entry with fewer than three fields, or with a status other than
#     gated or quarantine (a misspelt status used to read as quarantine);
#   - a root or module that is empty or absolute, or that holds an empty, "."
#     or ".." segment, so that each file has one spelling;
#   - a root/module listed twice (it was compiled twice and counted twice in
#     the receipt's totals).
manifest_entries() {
  local f="$MANIFEST_FILE"
  [[ -f "$f" ]] || { echo "FAIL: no $f" >&2; return 1; }
  if [[ "$(LC_ALL=C tr -d '\000-\010\013-\037\177' <"$f" | wc -c)" -ne "$(wc -c <"$f")" ]]; then
    echo "FAIL: $f holds a control byte other than TAB and LF, so its readers could read different entries" >&2; return 1
  fi
  if [[ -s "$f" ]] && [[ "$(tail -c 1 "$f" | od -An -tx1 | tr -d ' \n')" != "0a" ]]; then
    echo "FAIL: the last line of $f has no newline, so its readers could read different entries" >&2; return 1
  fi
  LC_ALL=C awk -F'|' -v f="$f" '
    function bad(why) { printf "FAIL: line %d of %s %s\n", NR, f, why > "/dev/stderr"; failed = 1; exit 1 }
    function canonical(p,   n, s, i) {
      n = split(p, s, "/")
      for (i = 1; i <= n; i++) if (s[i] == "" || s[i] == "." || s[i] == "..") return 0
      return n > 0
    }
    /^[[:space:]]*$/ || /^[[:space:]]*#/ { next }
    NF < 3 { bad("is not root|module|gated or quarantine|note") }
    $3 != "gated" && $3 != "quarantine" { bad("has the status \"" $3 "\", which is neither gated nor quarantine") }
    !canonical($1) || !canonical($2) { bad("has a root or module that is empty or absolute, or holds an empty, . or .. segment") }
    seen[$1 "/" $2]++ { bad("lists " $1 "/" $2 " again") }
    { print }
    END { if (failed) exit 1 }' "$f"
}
if [[ "$MODE" = "--entries" ]]; then manifest_entries; exit 0; fi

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
# library there was Required, measured 2026-12-30); COQLIB names the standard
# library and its user-contrib, and COQCORELIB the coq-core directory whose
# parent findlib searches (a library in a copied COQLIB's user-contrib was
# Required, and a plugin beside a copied coq-core passed definitional UIP,
# both measured 2026-12-30); and it runs the user's coqrc unless given -q.
# A list of variables to remove was therefore not enough: every coqc and
# coqchk call of the Rocq lane runs under coq_env, which starts from an empty
# environment and sets only PATH, and HOME and the XDG directories to an empty
# directory, with -q for coqc. coqc still finds its standard library and its
# own plugins with no variable set: it was built knowing where they are and
# adds the directory that holds its coq-core (measured, Debian 8.18; not yet
# run on the Guix pin, where a coqc that needed a variable would fail every
# gated module, never pass one). The runner's own environment stays trusted:
# a library preloaded into env itself (LD_PRELOAD) runs before env clears it.
COQ_STAGE=""; COQ_EMPTY=""
coq_env() {
  env -i PATH="$PATH" HOME="$COQ_EMPTY" XDG_CONFIG_HOME="$COQ_EMPTY" \
    XDG_DATA_HOME="$COQ_EMPTY" XDG_DATA_DIRS="$COQ_EMPTY" "$@"
}
# --- Lean: no search path from the environment either. lean finds imports
# through LEAN_PATH, and Lean does not check an imported .olean again, so a
# module found there is trusted as it was written. Every lean call of the Lean
# lane runs under lean_env, which starts from an empty environment and sets
# only PATH, and HOME to an empty directory; the axiom audit adds LEAN_PATH
# for its own private directory alone. lean finds its own library with no
# variable set, relative to its binary (measured, Lean 4.29.0 release build;
# not yet run on the Guix pin, where a lean that needed a variable would fail
# every gated module, never pass one).
LEAN_EMPTY=""
lean_env() { env -i PATH="$PATH" HOME="$LEAN_EMPTY" "$@"; }
# Load reads a file the receipt digest does not cover, Cd, Redirect and
# Extraction write outside the staging tree, Debug (Set Debug) writes a graph
# to the temporary directory and runs the dot program found on PATH, and ML
# (Declare ML Module) loads OCaml code into coqc (see the axiom audit below),
# so a Rocq source that holds one of these words is not compiled at all: a
# gated one fails, and a quarantined one counts as failing. This prints the
# first word found and succeeds, or fails if there is none. -a reads a source
# that holds a NUL byte as text.
coq_refused_word() {
  local src="$1" h
  for h in Load Cd Redirect Extraction Debug; do
    if LC_ALL=C grep -qaE "$h([^A-Za-z0-9_']|\$)" "$src"; then printf '%s\n' "$h"; return 0; fi
  done
  if LC_ALL=C grep -qaE "(^|[^A-Za-z_])ML([^A-Za-z0-9_']|\$)" "$src"; then printf '%s\n' ML; return 0; fi
  return 1
}
# The OCaml plugins a gated Rocq library may load: Rocq 8.18's own core
# plugins, the 17 that its standard library and Ltac2 declare, each as
# "<name>_plugin:coq-core.plugins.<name>". 8.18 loads a name of that form by
# its file, and `Print ML Modules` shows it as "<name>_plugin.cmxs (using
# legacy method)", so these 17 lines, exactly, are what the audit accepts;
# see the axiom audit below.
COQ_CORE_PLUGINS="btauto cc derive extraction firstorder funind ltac ltac2 micromega nsatz number_string_notation ring rtauto ssreflect ssrmatching tauto zify"
# Rocq 8.18.0's coq-core also installs the four plugins of its plugin tutorial,
# coq-core.plugins.tutorial.p0 to p3, as tutorial/p<i>/tuto<i>_plugin
# (doc/plugin_tutorial/tuto<i>/src/dune at V8.18.0). Debian leaves them out;
# the pinned Guix coq has them (CI, 2026-12-30). They are Rocq's own, so the
# toolchain check below lets their directories be on the ML path, each holding
# only its own plugin. They are not among the 17, so a library that loads one
# by a plain Require fails layer (b) of the audit (see the toolchain check for
# what layer (b) cannot see).
COQ_TUTORIAL_PLUGINS="0 1 2 3"
# coq_ml_rest reads the output of a listing file that runs `Print ML Modules`
# first. It prints what follows the list, or a reason, and fails, when the
# list does not read, names a plugin that is not one of the 17, or names one
# twice (a declaration by an absolute path, /x/btauto_plugin:a.b, loads any
# file and is listed by its basename only, so beside Rocq's own btauto it
# shows as a second btauto line; measured 2026-12-30).
coq_ml_rest() {
  LC_ALL=C awk -v allow="$COQ_CORE_PLUGINS" '
    BEGIN { n = split(allow, a, " "); for (i = 1; i <= n; i++) ok["  " a[i] "_plugin.cmxs (using legacy method)"] = 1 }
    function bad(why) { print why; failed = 1; exit 1 }
    NR == 1 { if ($0 != "Loaded ML Modules: ") bad("its first line is not \"Loaded ML Modules: \""); next }
    !ended && $0 == "" { ended = 1; next }
    !ended && seen[$0]++ { bad("it lists the OCaml plugin \"" substr($0, 3) "\" twice, so one of the two files is not Rocq'"'"'s own") }
    !ended { if (!($0 in ok)) bad("it loads the OCaml plugin \"" substr($0, 3) "\", which is not one of the 17 core plugins of Rocq 8.18"); next }
    { print }
    END { if (!failed && !ended) { print "its list of ML modules does not end"; exit 1 } if (failed) exit 1 }'
}

# --- Rocq: the toolchain reaches no library but its own ------------------------
# The words above keep a first-party source from loading a plugin, and the
# staging tree keeps it from reaching a library this run did not compile, so a
# plugin can come only from a library of the toolchain. Layer (b) of the audit
# (see below) reads `Print ML Modules` after each gated library's Require, but
# that shows only what the finished library loads: a Require under Succeed,
# Fail Fail or Timeout Succeed is rolled back and leaves no trace there, while
# the plugin it loaded has already run; a quarantined module is never listed;
# and a plugin named by an absolute path shows as the core plugin of the same
# basename (each passed with a plugin from a library in the toolchain's
# user-contrib, measured 2026-12-30). So before any module is compiled, this
# asks Rocq itself, under coq_env, where it looks, and refuses a toolchain that
# reaches more than its standard library and Ltac2:
#   - every physical directory of `Print LoadPath` is the directory coqc runs
#     in, <COQLIB>/theories or below it, <COQLIB>/user-contrib, or
#     <COQLIB>/user-contrib/Ltac2 or below it;
#   - <COQLIB>/user-contrib holds nothing but Ltac2 (Debian also binds
#     user-contrib itself, to the empty prefix, so a library put there is
#     Required by its bare name; a third-party Rocq package installs there);
#     and nothing under it is an OCaml plugin (.cmxs, .cma, .cmxa or .so);
#   - every directory of `Print ML Path` is the directory coqc runs in,
#     <COQCORELIB>/plugins/<name> for one of the 17 core plugins, the
#     directory that holds <COQCORELIB>, or <COQLIB>/user-contrib/Ltac2 or
#     below it, and each of the 17 is there once. The directories of Rocq's
#     own plugin tutorial (<COQCORELIB>/plugins/tutorial and its p0 to p3,
#     see COQ_TUTORIAL_PLUGINS) may also be there, once each, when each holds
#     no OCaml plugin but the tutorial's own. Any other plugin directory under
#     coq-core/plugins fails here.
# COQLIB and COQCORELIB are read from `coqc -config` under coq_env. Paths are
# compared with their links resolved (realpath -m), since Rocq prints the
# directories it finds under them resolved (measured 2026-12-30). What this
# cannot see is a toolchain whose own files were changed: a library added
# under theories, or a core plugin's file replaced. Layer (b) still catches a
# library under theories that loads a plugin by a name not among the 17, by
# findlib, or a second time, when the gated source Requires it plainly; under
# Succeed, Fail Fail or Timeout Succeed the listing is rolled back and the
# plugin has already run, and a plugin that keeps a core basename is not seen
# at all (measured 2026-12-30). The toolchain is trusted for that. coq_toolchain_ok sets LAST_OUT and fails
# when the toolchain is refused.
coq_toolchain_ok() {
  local dir cfg lib core out uc extra phys ml
  dir="$(mktemp -d "$RUN_TMP/toolchain.XXXXXX")"
  if ! cfg="$(coq_env coqc -config 2>&1)"; then LAST_OUT="coqc -config fails:"$'\n'"$cfg"; return 1; fi
  lib="$(sed -n 's/^COQLIB=//p' <<<"$cfg")"; core="$(sed -n 's/^COQCORELIB=//p' <<<"$cfg")"
  if [[ -z "$lib" ]] || [[ -z "$core" ]]; then LAST_OUT="coqc -config names no COQLIB or no COQCORELIB"; return 1; fi
  lib="$(realpath -m -- "$lib")"; core="$(realpath -m -- "$core")"
  if [[ -e "$lib/user-contrib" ]]; then
    uc="$(find "$lib/user-contrib" -mindepth 1 -maxdepth 1 ! -name Ltac2 2>&1 | LC_ALL=C sort)"
    extra="$(find "$lib/user-contrib" \( -name '*.cmxs' -o -name '*.cma' -o -name '*.cmxa' -o -name '*.so' \) 2>&1 | LC_ALL=C sort)"
    if [[ -n "$uc$extra" ]]; then
      LAST_OUT="the Rocq toolchain holds a library or plugin beyond its standard library and Ltac2, which a Require could reach: $(printf '%s ' $uc $extra)"; return 1
    fi
  fi
  # The tutorial's directories, where the toolchain has them, hold no link and
  # nothing loadable but the tutorial's own plugin; the ML path check below
  # refuses a directory under tutorial other than p0 to p3. Names are tested
  # with -name, never with a pattern built from a path.
  if [[ -e "$core/plugins/tutorial" || -L "$core/plugins/tutorial" ]]; then
    local i t
    extra="$(find "$core/plugins/tutorial" -type l 2>&1)"
    [[ -L "$core/plugins/tutorial" ]] && extra="$extra $core/plugins/tutorial"
    extra="$extra$(find "$core/plugins/tutorial" -mindepth 1 -maxdepth 1 \( -name '*.cmxs' -o -name '*.cma' -o -name '*.cmxa' -o -name '*.so' \) 2>&1)"
    for i in $COQ_TUTORIAL_PLUGINS; do
      t="$core/plugins/tutorial/p$i"
      [[ -e "$t" ]] || continue
      extra="$extra$(find "$t" -mindepth 2 \( -name '*.cmxs' -o -name '*.cma' -o -name '*.cmxa' -o -name '*.so' \) 2>&1)"
      extra="$extra$(find "$t" -mindepth 1 -maxdepth 1 \( -name '*.cmxs' -o -name '*.cma' -o -name '*.cmxa' -o -name '*.so' \) ! -name "tuto${i}_plugin.cmxs" ! -name "tuto${i}_plugin.cma" ! -name "tuto${i}_plugin.cmxa" 2>&1)"
    done
    if [[ -n "$extra" ]]; then
      LAST_OUT="the Rocq toolchain's plugin tutorial holds a link, or an OCaml plugin that is not the tutorial's own: $(printf '%s ' $extra)"; return 1
    fi
  fi
  printf '%s\n' 'Print ML Path.' 'Print LoadPath.' >"$dir/MathesisGateToolchain.v"
  if ! out="$(cd "$dir" && coq_env coqc -q MathesisGateToolchain.v 2>&1)"; then
    LAST_OUT="Rocq does not say where it looks (Print ML Path, Print LoadPath):"$'\n'"$out"; return 1
  fi
  # The two lists, as their tokens: the ML path is every token between its
  # header and the load path's; the load path alternates a logical path (not
  # absolute) and a physical one (absolute), so a path holding a blank fails.
  if ! phys="$(LC_ALL=C awk '
      NR == 1 { if ($0 != "ML Load Path:") { print "no ML Load Path header"; exit 1 } next }
      $0 == "Logical Path / Physical path:" { lp = 1; next }
      { for (i = 1; i <= NF; i++) {
          if (!lp) { if (substr($i, 1, 1) != "/") { print "ML path entry " $i " is not absolute"; exit 1 } print "M " $i }
          else if (++k % 2) { if (substr($i, 1, 1) == "/") { print "load path entry " $i " has no logical path"; exit 1 } }
          else { if (substr($i, 1, 1) != "/") { print "load path entry " $i " is not absolute"; exit 1 } print "L " $i } } }
      END { if (!lp) { print "no load path"; exit 1 } if (k % 2) { print "a logical path has no physical one"; exit 1 } }' <<<"$out")"; then
    LAST_OUT="Rocq's ML path and load path do not read: $(tail -n 1 <<<"$phys")"$'\n'"$out"; return 1
  fi
  mapfile -t ml < <(sed -n 's/^M //p' <<<"$phys")
  mapfile -t phys < <(sed -n 's/^L //p' <<<"$phys")
  if ! out="$( { printf 'M %s\n' "$(realpath -m -- "${ml[@]}" | tr '\n' ' ')"; realpath -m -- "${phys[@]}" | sed 's/^/L /'; } |
      LC_ALL=C awk -v cwd="$(realpath -m -- "$dir")" -v lib="$lib" -v core="$core" -v allow="$COQ_CORE_PLUGINS" -v tuto="$COQ_TUTORIAL_PLUGINS" '
        function under(p, d) { return p == d || substr(p, 1, length(d) + 1) == d "/" }
        BEGIN { n = split(allow, a, " "); for (i = 1; i <= n; i++) plug[core "/plugins/" a[i]] = 1
                tut[core "/plugins/tutorial"] = 1
                n = split(tuto, a, " "); for (i = 1; i <= n; i++) tut[core "/plugins/tutorial/p" a[i]] = 1
                up = core; sub(/\/[^\/]*$/, "", up) }
        $1 == "M" { for (i = 2; i <= NF; i++) {
            p = $i
            if (p in plug) { if (seen[p]++) { print "the ML path names " p " twice"; exit 1 } continue }
            if (p in tut) { if (tseen[p]++) { print "the ML path names " p " twice"; exit 1 } continue }
            if (p == cwd || p == up || under(p, lib "/user-contrib/Ltac2")) continue
            print "the ML path holds " p ", which is not a directory of the 17 core plugins, of the 4 tutorial plugins, of coq-core or of Ltac2"; exit 1 }
          for (q in plug) if (!(q in seen)) { print "the ML path lacks the core plugin directory " q; exit 1 }
          next }
        $1 == "L" { p = substr($0, 3)
          if (p == cwd || p == lib "/user-contrib" || under(p, lib "/theories") || under(p, lib "/user-contrib/Ltac2")) next
          print "the load path holds " p ", which is not the standard library or Ltac2"; exit 1 }')"; then
    LAST_OUT="the Rocq toolchain reaches more than its standard library, Ltac2 and its 17 core plugins: $out"; return 1
  fi
  rm -rf "$dir"; return 0
}

# --- the bytes checked are the bytes git stores -------------------------------
# The receipt digests each gated file as git stores it, so the gate must check
# those bytes. A .gitattributes ident, eol, working-tree-encoding or filter
# attribute (or core.autocrlf) makes the checked-out file differ from git's
# copy: with `*.v ident`, a source whose theorem stated the length of its own
# "$Id$" string passed here and fails on git's copy (measured 2026-12-30). So
# in a git checkout a gated file must hash the same with git's conversions as
# without them; git_bytes_ok $1 (path from the repo root) $2 (the file read)
# sets LAST_OUT and fails otherwise. Outside a git checkout (an exported tree,
# the gate's own controls) there is no git copy, and nothing is compared.
# Inside one, git must also see the checkout as its own and the file as
# tracked: run under GIT_DIR=/nonexistent, under GIT_ATTR_SOURCE naming the
# empty tree, or by a user git calls dubious, hash-object ran outside the
# repository, read no attribute, and agreed with itself, so `*.v ident`
# passed again; and an untracked, ignored gated file passed here and was
# refused only by the receipt (each measured 2026-12-30). So git runs with the
# variables that point it elsewhere removed, its top level must be this
# directory, and the file must be in its index.
git_bytes_ok() {
  local path="$1" file="$2" raw="" stored="" top="" g
  [[ -e "$ROOT/.git" ]] || return 0
  g=(env -u GIT_DIR -u GIT_WORK_TREE -u GIT_COMMON_DIR -u GIT_INDEX_FILE -u GIT_ATTR_SOURCE
     -u GIT_OBJECT_DIRECTORY -u GIT_ALTERNATE_OBJECT_DIRECTORIES -u GIT_CONFIG_PARAMETERS
     -u GIT_CONFIG_COUNT -u GIT_NAMESPACE -u GIT_CEILING_DIRECTORIES git -C "$ROOT")
  if ! top="$("${g[@]}" rev-parse --show-toplevel 2>&1)" || [[ "$top" != "$(pwd -P)" ]]; then
    LAST_OUT="$path: git does not see $(pwd -P) as its work tree, so it cannot say which bytes it stores, and the receipt digests git's bytes: ${top:-no top level}"; return 1
  fi
  if ! "${g[@]}" ls-files --error-unmatch -- "$path" >/dev/null 2>&1; then
    LAST_OUT="$path: the file is not tracked by git (git add it), so git stores no bytes of it, and the receipt digests git's bytes"; return 1
  fi
  if raw="$("${g[@]}" hash-object --no-filters -- "$file" 2>&1)" &&
     stored="$("${g[@]}" hash-object --path="$path" -- "$file" 2>&1)" && [[ "$raw" = "$stored" ]]; then
    return 0
  fi
  LAST_OUT="$path: git would store other bytes than the gate checks (an ident, eol, working-tree-encoding or filter attribute, or core.autocrlf), or git could not compare them, and the receipt digests git's bytes: $raw / $stored"
  return 1
}

check_one() {
  # $1 source-root (rel to ROOT), $2 module (rel to source-root).
  # Sets LAST_OUT to the tool output on failure; returns 0 iff the module compiles.
  local root="$1" rel="$2" out rc h
  set +e
  case "$PROVER" in
    idris2) out="$(cd "$ROOT/$root" && idris2 --check "$rel" 2>&1)"; rc=$? ;;
    lean4)  out="$(cd "$ROOT/$root" && lean_env lean "$rel" 2>&1)"; rc=$? ;;
    agda)   out="$(cd "$ROOT/$root" && agda --no-libraries --safe --without-K --cubical-compatible "$rel" 2>&1)"; rc=$? ;;
    coq)    if h="$(coq_refused_word "$COQ_STAGE/$root/$rel")"; then
              out="the source holds the word $h (a comment included), so it is not compiled: Load reads a file the receipt digest does not cover, Cd, Redirect, Extraction and Debug write outside the staging tree (Debug also runs dot), and ML (Declare ML Module) loads OCaml code"; rc=1
            else out="$(cd "$COQ_STAGE/$root" && coq_env coqc -q "$rel" 2>&1)"; rc=$?; fi ;;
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
#          declares is hidden from coqc or coqchk. A source that holds one of
#          the words Load, Cd, Redirect, Extraction or Debug anywhere, a
#          comment included, is refused. Load reads another file into the library,
#          and the receipt's digest covers only this one (an absolute path
#          reached a file outside the staging tree, measured 2026-12-30). Cd,
#          Redirect and Extraction write files outside the staging tree: Cd
#          moves where coqc writes the library, Redirect writes what a command
#          prints, Extraction writes OCaml and can run the OCaml compiler
#          (each measured 2026-12-30). Debug (`Set Debug "all"`) writes the
#          STM graph to the temporary directory and runs `dot` from PATH on it
#          (measured 2026-12-30). A word counts wherever it ends, at a
#          character that cannot continue a Rocq identifier: what comes before
#          it is not read, since Rocq ends a numeral there and
#          `Timeout 5Load "file".` loaded the file (measured 2026-12-30), so
#          an identifier that ends in one of the words (myLoad) is refused too.
#          `Print Universes "file"` also writes a file, of any name, but what
#          it writes is Rocq's universe graph, not text the source chooses; it
#          is not refused, because the word Universes also declares universes.
#          Its file can land in the directory coqc runs in, which is the
#          first directory of the ML path, under a plugin's name
#          (`Print Universes "btauto_plugin.cmxs".`, measured 2026-12-30): a
#          later Require of that plugin then fails to load the text ("file
#          too short"), so it can stop the run but not pass a module.
#          ML plugins are refused (owner ruling 2026-12-30), in two layers.
#          (a) The word ML, the second word of `Declare ML Module`, is
#          refused like the words above, so no source loads a plugin, at any
#          locality (Local, #[local]) and with any blanks or comments between
#          the three words (`Declare (* c *) ML`); a Local one leaves no
#          trace in the library, so only the source shows it (measured
#          2026-12-30: `Print ML Modules` after its Require did not list
#          it). In 8.18 that is the one
#          command that loads OCaml code: Add ML Path is gone, Drop is not a
#          coqc command, and native_compute compiles Rocq terms, not a plugin
#          (Debian's build has it off; each measured 2026-12-30). ML counts
#          when no ASCII letter or _ comes before it, since the command puts a
#          blank or a comment there: HTML and KYAML in a comment pass, while
#          5ML, 'ML, a non-ASCII letter before ML and Print ML Modules are
#          refused too. (b) A Require can still load a plugin that a library
#          of the toolchain in the cone declares. So the first listing file
#          runs `Print ML Modules` right after its Require, and each line of
#          the list must be one of the 17 that COQ_CORE_PLUGINS gives, exactly;
#          a list that does not read fails. The names are exact, not a prefix
#          such as coq-core.plugins: a legacy name shows only the file's
#          basename, and the toolchain's own coq-core directory can hold
#          another plugin (a renamed copy of a core plugin, loaded by a
#          library under theories by a legacy name or through coq-core's
#          META, each fails here; measured 2026-12-30).
#          (b) is a confirmation, not the boundary. It shows only what the
#          finished library loads: a Require under Succeed, Fail Fail or
#          Timeout Succeed is rolled back and leaves no trace, though its
#          plugin has run; quarantined modules are not listed; a declaration
#          by an absolute or relative path loads a file from anywhere and is
#          listed by its basename (/x/btauto_plugin:a.b shows as the core
#          btauto line); and it reads a coqc that has loaded the plugins
#          already, which one written to defeat the gate could rewrite (each
#          of the first three passed (b) from a library in the toolchain's
#          user-contrib, measured 2026-12-30). The boundary is the toolchain
#          check before any compile (coq_toolchain_ok above): no library but
#          the standard library and Ltac2 is reachable, and those declare only
#          the 17. (b) still refuses a list with a line twice, and catches a
#          library added under theories that loads a plugin by another name
#          or by findlib. A plugin file of the toolchain replaced in place, or
#          a library added under theories that loads one under a core
#          basename, is not seen: the toolchain is trusted for its own files.
#          A Rocq release that renames its plugins fails every gated module,
#          since the prelude alone loads ltac_plugin, until the list is
#          revised.
#   lean4: every theorem and every definition that carries a source range
#          must depend on no axiom (Lean.collectAxioms, the function behind
#          #print axioms), and the module may declare no axiom of its own,
#          used or not, with or without a range. A separate program, which
#          imports the compiled module and so sees none of its syntax, does
#          the audit (see audit_one). That covers each declaration of the source, and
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
  local level rounds lst lst_rc rest fields fields_rc chk chk_rc summary kernel_ok h nl mod thms defs cone name f
  dir="$(mktemp -d "$RUN_TMP/audit.XXXXXX")"
  case "$PROVER" in
    agda)
      # --no-libraries: an .agda-lib beside the sources (include: . ../../../docs/x)
      # let a gated module import a repository file outside its source root,
      # which the audit then took for one of Agda's own modules and did not
      # scan, and which the receipt's cone omits (measured 2026-12-30, Agda
      # 2.6.3). Without libraries Agda finds a module only under the directory
      # it runs in or among its own primitive modules, and each module of the
      # cone must be one of those two: a file under the source root, which is
      # scanned, or Agda.Primitive or an Agda.Builtin module.
      set +e
      out="$(cd "$ROOT/$root" && agda --no-libraries --safe --without-K --cubical-compatible \
              --dependency-graph="$dir/cone.dot" "$rel" 2>&1)"; rc=$?
      set -e
      if [ "$rc" -ne 0 ] || [ ! -s "$dir/cone.dot" ]; then
        LAST_OUT="axiom audit: no import cone from agda --dependency-graph"$'\n'"$out"; rm -rf "$dir"; return 1
      fi
      : >"$dir/own"
      mapfile -t cone < <(sed -n 's/.*label="\([^"]*\)".*/\1/p' "$dir/cone.dot" | LC_ALL=C sort -u)
      for name in "${cone[@]}"; do
        f="$ROOT/$root/${name//.//}.agda"
        if [[ -f "$f" ]]; then echo "$f" >>"$dir/own"
        elif ! grep -qxE 'Agda[.]Primitive|Agda[.](Primitive|Builtin)[.][^/]+' <<<"$name"; then
          LAST_OUT="axiom audit: module $name of the import cone is neither a file under $root nor one of Agda's own primitive modules, so it is not scanned"; rm -rf "$dir"; return 1
        fi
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
        *) ;;  # no slash: the module sits in its source root, so nothing is refused
      esac
      if ! grep -qxE "[A-Za-z_][A-Za-z0-9_']*" <<<"$lib" || [[ "${lib#MathesisGate}" != "$lib" ]]; then
        rm -rf "$dir"; LAST_OUT="axiom audit: '$rel' has no Rocq library name this audit can use, so its declarations cannot be named"; return 1
      fi
      # The source is compiled as it is: no line of it is removed, rewritten
      # or added, and what it prints is not read.
      set +e; src_out="$(cd "$COQ_STAGE/$root" && coq_env coqc -q "$rel" 2>&1)"; src_rc=$?; set -e
      if [[ "$src_rc" -ne 0 ]]; then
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
      while [[ "${#level[@]}" -gt 0 ]]; do
        rounds=$((rounds + 1))
        if [[ "$rounds" -gt 64 ]]; then rm -rf "$dir"; LAST_OUT="axiom audit: Modules nested more than 64 deep"; return 1; fi
        printf '%s\n' "${level[@]}" >"$dir/want"
        # The first round also lists the OCaml plugins that the Require
        # loaded, and only Rocq's own core plugins may be among them (see the
        # header above, layer (b)).
        { echo "Require $lib."; [[ "$rounds" -gt 1 ]] || echo "Print ML Modules."
          echo "Set Short Module Printing."; printf 'Print Module %s.\n' "${level[@]}"; } >"$dir/MathesisGateList.v"
        set +e
        lst="$(cd "$dir" && coq_env coqc -q -Q "$COQ_STAGE/$root" "" MathesisGateList.v 2>&1)"; lst_rc=$?
        if [[ "$rounds" -eq 1 ]] && [[ "$lst_rc" -eq 0 ]]; then
          rest="$(coq_ml_rest <<<"$lst")" || {
            set -e; rm -rf "$dir"
            LAST_OUT="axiom audit: the library may load only Rocq's own core OCaml plugins, and its Print ML Modules does not show that: $(tail -n 1 <<<"$rest")"$'\n'"$lst"; return 1; }
          lst="$rest"
        fi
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
        if [[ "$lst_rc" -ne 0 ]] || [[ "$fields_rc" -ne 0 ]]; then
          rm -rf "$dir"; LAST_OUT="axiom audit: Rocq's list of the library's fields does not read (exit $lst_rc): $(tail -n 1 <<<"$fields")"$'\n'"$lst"; return 1
        fi
        names+="$(sed -n 's/^C //p' <<<"$fields")"$'\n'
        mapfile -t level < <(sed -n 's/^M //p' <<<"$fields")
      done
      names="$(grep . <<<"$names" || true)"
      if [[ -z "$names" ]]; then rm -rf "$dir"; LAST_OUT="axiom audit: the library has no constant or inductive, so nothing was audited"; return 1; fi
      # The audit file holds only the Require and one command per field, so
      # the library it reads is the one the source compiled to.
      audit="MathesisGateAudit"
      { echo "Require $lib."; while IFS= read -r n; do echo "Print Assumptions $n."; done <<<"$names"; } >"$dir/$audit.v"
      set +e
      out="$(cd "$dir" && coq_env coqc -q -Q "$COQ_STAGE/$root" "" "$audit.v" 2>&1)"; rc=$?
      aud_rc=$rc
      # The kernel audit reads the library that coqc has just written.
      chk=""; chk_rc=1
      [[ "$rc" -eq 0 ]] && { chk="$(cd "$COQ_STAGE/$root" && coq_env coqchk -silent -o -Q . "" "$lib" 2>&1)"; chk_rc=$?; }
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
      if [[ "$rc" -eq 0 ]] && [[ "$got" -eq "$expect" ]] && [[ "$other" -eq 0 ]] && [[ "$kernel_ok" -eq 1 ]]; then rc=0
        AUDIT_SUMMARY="coqchk -o: no axiom, type-in-type, unsafe (co)fixpoint or assumed positivity in the library or its import cone; Print Assumptions: closed under the global context for $expect declaration(s)"
        mapfile -t nl <<<"$names"; AUDIT_NOTE="$AUDIT_SUMMARY: $(printf '%s ' "${nl[@]#"$lib".}")"
      elif [[ "$rc" -eq 0 ]] && [[ "$got" -eq "$expect" ]] && [[ "$other" -eq 0 ]]; then rc=1
        out="axiom audit: the kernel checker (coqchk -o) reports an assumption, or did not run (exit $chk_rc)"$'\n'"${summary:-$chk}"
      else rc=1
        out="axiom audit: $got of $expect declaration(s) closed under the global context, $other other line(s) in the audit output (exit $aud_rc)"$'\n'"$out"
      fi
      ;;
    lean4)
      # The module is compiled again, to a .olean in the private directory, and
      # a separate program, written here, imports that .olean and audits it.
      # Until 2026-12-30 the audit commands were appended to a copy of the
      # source, so syntax the source defined applied to them: a macro_rules
      # that rewrote `#eval` printed the audit's own done line, and a module
      # that declared an axiom and proved 2 + 2 = 5 from it passed with
      # "axioms: none" (measured 2026-12-30, Lean 4.29.0). The program sees
      # none of the source's syntax, only its compiled declarations; its
      # output must end in exactly one done line, its exit status must be 0,
      # and the imported module's initializers do not run in it (an
      # `initialize` that printed a done line printed nothing, measured
      # 2026-12-30).
      mod="${rel%.lean}"
      if ! grep -qxE "[A-Za-z_][A-Za-z0-9_']*(/[A-Za-z_][A-Za-z0-9_']*)*" <<<"$mod" || [[ "${mod#MathesisGate}" != "$mod" ]]; then
        rm -rf "$dir"; LAST_OUT="axiom audit: '$rel' has no Lean module name this audit can use"; return 1
      fi
      mkdir -p "$dir/out/$(dirname "$mod")"
      set +e; src_out="$(cd "$ROOT/$root" && lean_env lean -o "$dir/out/$mod.olean" "$rel" 2>&1)"; src_rc=$?; set -e
      if [[ "$src_rc" -ne 0 ]] || [[ ! -s "$dir/out/$mod.olean" ]]; then
        rm -rf "$dir"; LAST_OUT="axiom audit: the module does not compile to a .olean (exit $src_rc)"$'\n'"$src_out"; return 1
      fi
      cat >"$dir/MathesisGateAudit.lean" <<'LEAN'
import Lean
open Lean

-- Every declaration the module itself holds (Lean's module index of it):
-- an axiom fails it, with or without a source range; a theorem or a
-- definition with a source range is counted and must depend on no axiom.
-- The declarations Lean generates (injEq, inj, sizeOf_spec, match_1, ...)
-- carry no range, and injEq uses propext, so they are not audited.
def audit (idx : ModuleIdx) : CoreM (Nat × Nat × Nat) := do
  let env ← getEnv
  let mut thms := 0
  let mut defs := 0
  let mut bad := 0
  for (name, ci) in env.constants.map₁.toList do
    unless env.getModuleIdxFor? name == some idx do continue
    if let .axiomInfo _ := ci then
      IO.println s!"GATE-AXIOMS {name}: declared by the module"; bad := bad + 1
      continue
    if (← findDeclarationRanges? name).isNone then continue
    match ci with
    | .thmInfo _ => thms := thms + 1
    | .defnInfo _ | .opaqueInfo _ => defs := defs + 1
    | _ => continue
    let axs ← collectAxioms name
    unless axs.isEmpty do
      IO.println s!"GATE-AXIOMS {name}: {axs.toList}"; bad := bad + 1
  return (thms, defs, bad)

def main (args : List String) : IO UInt32 := do
  let [arg] := args | do IO.println "GATE-ERROR usage: one module name"; return 2
  let mod := arg.toName
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := mod }] {}
  let some idx := env.getModuleIdx? mod | do IO.println s!"GATE-ERROR no module {mod}"; return 1
  let ((thms, defs, bad), _) ← (audit idx).toIO { fileName := "<gate>", fileMap := default } { env := env }
  IO.println s!"GATE-AUDIT-DONE {thms} {defs} {bad}"
  return (if bad == 0 && thms + defs > 0 then 0 else 1)
LEAN
      set +e; out="$(cd "$dir" && lean_env LEAN_PATH="$dir/out" lean --run MathesisGateAudit.lean "${mod//\//.}" 2>&1)"; rc=$?; set -e
      thms="$(sed -n 's/^GATE-AUDIT-DONE \([0-9]*\) \([0-9]*\) 0$/\1/p' <<<"$out")"
      defs="$(sed -n 's/^GATE-AUDIT-DONE \([0-9]*\) \([0-9]*\) 0$/\2/p' <<<"$out")"
      if [[ "$rc" -ne 0 ]] || [[ "$(grep -c '^GATE-AUDIT-DONE ' <<<"$out")" -ne 1 ]] || [[ -z "$thms" ]] ||
         [[ "$(tail -n 1 <<<"$out")" != "GATE-AUDIT-DONE $thms $defs 0" ]] || grep -q 'GATE-AXIOMS' <<<"$out"; then
        if grep -q '^GATE-AUDIT-DONE 0 0 0$' <<<"$out"; then
          out="axiom audit: no theorem or definition declared, so nothing was audited"
        else
          out="axiom audit: a declaration depends on an axiom, or the audit did not run (exit $rc)"$'\n'"$(grep -E 'GATE-|error' <<<"$out" || printf '%s' "$out")"
        fi
        rc=1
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
# Every file of the run sits in one private directory, removed on any exit,
# one on a signal included (before 2026-12-30 each audit's own directory was
# left behind on SIGINT, SIGTERM and SIGHUP). It is named by its absolute
# path, so a relative TMPDIR still names it once a module is compiled from
# another directory, and what it holds has random names, so a Rocq module
# compiled in the staging tree inside it cannot name them.
RUN_TMP="$(mktemp -d)"
trap 'rm -rf "$RUN_TMP"' EXIT
RUN_TMP="$(cd "$RUN_TMP" && pwd -P)"
listed_tmp="$(mktemp "$RUN_TMP/listed.XXXXXX")"
if [[ "$PROVER" = "coq" ]]; then
  COQ_STAGE="$(mktemp -d "$RUN_TMP/stage.XXXXXX")"; COQ_EMPTY="$(mktemp -d "$RUN_TMP/empty.XXXXXX")"
fi
[[ "$PROVER" != "lean4" ]] || LEAN_EMPTY="$(mktemp -d "$RUN_TMP/empty.XXXXXX")"
entries="$(manifest_entries)" || {
  echo "RESULT: FAIL ($MANIFEST_FILE does not read one way, see above, so nothing is checked)"; exit 1; }
if [[ "$PROVER" = "coq" ]] && ! coq_toolchain_ok; then
  printf 'FAIL: %s\n' "${LAST_OUT//$'\n'/$'\n      '}"
  echo "RESULT: FAIL (the Rocq toolchain reaches a library or plugin that is not its own, see above, so nothing is compiled)"; exit 1
fi

while IFS='|' read -r root rel status note; do
  [[ -n "$root" ]] || continue  # an empty MANIFEST: the here-string's one empty line
  printf '  %-30s %-24s ' "$root" "$rel"
  echo "$root/$rel" >>"$listed_tmp"
  src="$ROOT/$root/$rel"
  # The receipt digests the file git stores (scripts/grade-receipt.sh), which
  # a link is not, and a module of another kind is never a proof the coverage
  # scan below counts, so neither is read (a quarantined Rocq entry naming a
  # compiled library was copied into the staging tree before 2026-12-30).
  if [[ -L "$src" ]]; then
    echo "FAIL"; echo "        $root/$rel is a symbolic link: list the file it points to"
    fails=$((fails + 1)); continue
  fi
  case "$rel" in
    *."$EXT") ;;
    *) echo "FAIL"; echo "        $root/$rel is not a .$EXT file"; fails=$((fails + 1)); continue ;;
  esac
  if [[ "$PROVER" = "coq" ]]; then
    # Rocq compiles a copy in the staging tree (see coq_env above), and the
    # digest is of that copy, the bytes coqc read. manifest_entries refused an
    # absolute root or module and any .. segment, so the copy stays inside it.
    mkdir -p "$(dirname "$COQ_STAGE/$root/$rel")"
    [[ ! -f "$src" ]] || cp -- "$src" "$COQ_STAGE/$root/$rel"
    src="$COQ_STAGE/$root/$rel"
  fi
  if [[ "$status" = "gated" ]] && [[ -f "$src" ]] && ! git_bytes_ok "$root/$rel" "$src"; then
    echo "FAIL"; echo "        $LAST_OUT"
    fails=$((fails + 1)); continue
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
done <<<"$entries"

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
