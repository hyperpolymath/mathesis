#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
#
# receipt-reported.sh REPORT: what a proof gate reported, as one ledger field.
#
# REPORT is the file check-proofs.sh writes under PROOF_REPORT_DIR. Its third
# line names each gated module with the summary of its audit, so it grows with
# the shelf, while the receipt writes the field on one deed line and the canon
# reader refuses a deed line over 998 octets. This prints that line's totals,
# whose length does not grow with the shelf. The module names are not lost: the
# MANIFEST at the run's commit lists them, and the run's log has each audit.
#
# It reads every module's summary and adds up what it says. A summary it does
# not know is an error, never dropped: a total must not claim an unread audit.
set -euo pipefail
export LC_ALL=C.UTF-8
die() { echo "ERROR: receipt-reported.sh: $*" >&2; exit 1; }

[ "$#" -eq 1 ] || { echo "usage: $(basename "$0") REPORT" >&2; exit 2; }
[ -f "$1" ] || die "no report at $1"
[ "$(wc -l < "$1")" -eq 3 ] || die "$1 is not a three-line report"
[ "$(sed -n 2p "$1")" = none ] || die "$1 reports axioms: $(sed -n 2p "$1")"
line="$(sed -n 3p "$1")"

[[ "$line" =~ ^check-proofs\.sh\ (agda|coq|lean4):\ RESULT:\ PASS(;\ .+)$ ]] || die "not the report of a passing agda, coq or lean4 gate: ${line:0:120}"
gate="${BASH_REMATCH[1]}" rest="${BASH_REMATCH[2]}"
coq_clean='coqchk -o: no axiom, type-in-type, unsafe (co)fixpoint or assumed positivity in the library or its import cone'
case "$gate" in
  agda)  summary='postulates: none in the ([0-9]+) first-party module\(s\) of the import cone()' ;;
  coq)   summary='coqchk -o: no axiom, type-in-type, unsafe \(co\)fixpoint or assumed positivity in the library or its import cone; Print Assumptions: closed under the global context for ([0-9]+) declaration\(s\)()' ;;
  lean4) summary='axioms: none for ([0-9]+) theorem\(s\) and ([0-9]+) definition\(s\) with a source range' ;;
esac

modules=0 first=0 second=0
while [ -n "$rest" ]; do
  [[ "$rest" =~ ^\;\ ([^\;:\ ]+):\ ${summary}(\;\ .*)?$ ]] || die "the $gate report holds a summary this script does not know: ${rest:0:200}"
  modules=$((modules + 1))
  first=$((first + 10#${BASH_REMATCH[2]}))
  second=$((second + 10#0${BASH_REMATCH[3]}))
  rest="${BASH_REMATCH[4]}"
done

printf 'check-proofs.sh %s: RESULT: PASS; ' "$gate"
case "$gate" in
  agda)  printf 'postulates: none in the first-party import cone of any of the %d gated module(s)\n' "$modules" ;;
  coq)   printf '%s; Print Assumptions: closed under the global context for %d declaration(s) in %d gated module(s)\n' "$coq_clean" "$first" "$modules" ;;
  lean4) printf 'axioms: none for %d theorem(s) and %d definition(s) with a source range in %d gated module(s)\n' "$first" "$second" "$modules" ;;
esac
