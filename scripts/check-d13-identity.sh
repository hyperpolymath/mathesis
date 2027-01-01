#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# The D13 identity witness: every file that moved from metadatastician/kyq is
# its kyq source, at the revision in verification/proofs/provenance/
# d13-identity.tsv, under the sed program that row names, byte for byte. The
# moved files on disk (the Codec* sources and the spine controls) must be
# exactly the rows' new paths. It attests a historical pair, so it is not part
# of `just check`: a later cleanup of these files will diverge on purpose.
# The table and the sed programs are pinned below by SHA-256: without that, an
# edit to a moved file would pass when the same edit is added to its program,
# and a row could name another revision. A change to one of the five is a
# change to the witness, and is made here. d13-identity.sed changes nothing: it
# is the program of a file that moved unchanged.
# Usage: bash scripts/check-d13-identity.sh [KYQ_CLONE]
# KYQ_CLONE (or the KYQ_CLONE variable) is a clone of kyq holding the listed
# revisions; with neither, one is cloned into a temporary directory.
# Exit: 0 = equal; 1 = a difference; 2 = misuse or no clone.
set -euo pipefail
export LC_ALL=C.UTF-8
[[ $# -le 1 ]] || { echo "usage: $(basename "$0") [KYQ_CLONE]" >&2; exit 2; }
kyq=${1:-${KYQ_CLONE:-}}
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
provenance=verification/proofs/provenance
table=$provenance/d13-identity.tsv
[[ -f "$table" ]] || { echo "ERROR: no $table" >&2; exit 2; }
# file under $provenance <space> its SHA-256
pins='d13-identity.sed f63086c07c5e535b9a8e86b8fb48c4ee38983e72ce827f078ee372f42cc63b4d
d13-identity.tsv 0181e710cbedfba3e314604b2d1a59a2009fdc19db1373388197b352f4894308
d13-rename.sed e1e4218e278a3614f845109ea4b0252684859a3455999e5053b2321bb23c51bb
d13-rocq-control.sed 39a04a258a7a89ab1b036c349523c5b3a1cd5f0627f72a56e3925051ff2c40b9
d13-spine.sed 1f08a96be8aab5ae029b24a9043734ae4191b24103d4de325a10312a4e8742ce'
while read -r name sum; do
  got=$(sha256sum <"$provenance/$name") || got=missing
  [[ "${got%% *}" == "$sum" ]] || { echo "D13 identity: FAIL ($provenance/$name is not the pinned file)"; exit 1; }
done <<<"$pins"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
if [[ -z "$kyq" ]]; then
  kyq=$t/kyq
  git clone --quiet --filter=blob:none --no-checkout https://github.com/metadatastician/kyq "$kyq" \
    || { echo "ERROR: cannot clone metadatastician/kyq" >&2; exit 2; }
fi
git -C "$kyq" rev-parse --git-dir >/dev/null 2>&1 || { echo "ERROR: $kyq is not a git clone" >&2; exit 2; }

fail=0 total=0 equal=0
: >"$t/listed"
while IFS=$'\t' read -r old rev new transform extra; do
  total=$((total + 1))
  if [[ -z "$transform" || -n "$extra" ]]; then
    echo "DIFFER: line $total of $table is not old-path, rev, new-path, transform-file"; fail=1; continue
  fi
  printf '%s\n' "$new" >>"$t/listed"
  if ! git -C "$kyq" show "$rev:$old" >"$t/old" 2>"$t/err"; then
    echo "DIFFER: $new: kyq has no $rev:$old: $(head -n1 "$t/err")"; fail=1
  elif ! grep -q "^$transform " <<<"$pins"; then
    echo "DIFFER: $new: $transform is not a pinned program"; fail=1
  elif ! sed --sandbox -E -f "$provenance/$transform" "$t/old" >"$t/mapped"; then
    echo "DIFFER: $new: $provenance/$transform failed"; fail=1
  elif [[ ! -f "$new" || -L "$new" ]] || ! cmp -s "$t/mapped" "$new"; then
    echo "DIFFER: $new is not $old at $rev under $transform"; fail=1
  else
    equal=$((equal + 1))
  fi
done <"$table"

shopt -s nullglob
on_disk=(verification/proofs/agda/Codec*.agda verification/proofs/coq/Codec*.v verification/proofs/lean4/Codec*.lean \
  tests/proofs/controls/agda/*.agda tests/proofs/controls/coq/*.v)
if ! diff <(sort "$t/listed") <(printf '%s\n' "${on_disk[@]}" | sort) >"$t/diff"; then
  echo "DIFFER: the moved files on disk are not the new paths of $table (< listed only, > on disk only):"
  cat "$t/diff"; fail=1
fi
[[ "$total" -gt 0 ]] || { echo "DIFFER: $table is empty"; fail=1; }
if [[ "$fail" -eq 0 ]]; then
  echo "D13 identity: $equal of $total files equal under the map"
else
  echo "D13 identity: FAIL ($equal of $total rows equal; see DIFFER above)"
fi
exit "$fail"
