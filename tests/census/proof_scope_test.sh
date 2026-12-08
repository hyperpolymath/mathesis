#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# A repository that declares its prover corpora in the (proof-scope) clause of
# its chora deed (PROOF-POLICY §3) has its fixtures counted from that
# declaration, read through the standards reader. A refused clause, or a
# clause with no reader, stops the census; it never falls back to the guess.
#
# Needs MATHESIS_SCOPE_READER: a metadatastician/standards checkout whose
# deed_lint.js exports checkProofScope. Without one the test fails: it is the
# reader this census depends on, so its absence is a failure, not a skip.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
census=$here/../../scripts/census
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
pass=0 fail=0
check() { local msg=$1; shift; if "$@"; then pass=$((pass + 1)); else echo "FAIL: $msg"; fail=$((fail + 1)); fi; }
std=${MATHESIS_SCOPE_READER:?set MATHESIS_SCOPE_READER to a standards checkout with the proof-scope profile}
grep -q 'export function checkProofScope' "$std/1-formats/deed/tools/deed_lint.js" \
  || { echo "proof_scope_test: $std has no checkProofScope" >&2; exit 1; }

# --- build-rows.sh on hand-made raw input ---------------------------------
R=$work/raw; mkdir -p "$R"
cat > "$R/files.jsonl" <<'EOF'
{"ext":"agda","path":"proofs/agda/A.agda","repo":"x/declared"}
{"ext":"agda","path":"proofs/agda/B.agda","repo":"x/declared"}
{"ext":"idr","path":"tests/abi/accept/Ok.idr","repo":"x/declared"}
{"ext":"agda","path":"meta/Theory.agda","repo":"x/declared"}
{"ext":"idr","path":"tests/abi/accept/Ok.idr","repo":"x/guessed"}
{"ext":"agda","path":"proofs/agda/A.agda","repo":"x/guessed"}
EOF
: > "$R/holes.jsonl"; : > "$R/decls.jsonl"; : > "$R/repos-with-status.jsonl"
jq -cS '{repo, commit: "0123456789abcdef0123456789abcdef01234567", censused_at: "2026-11-10T00:00:00Z"}' "$R/files.jsonl" | sort -u > "$R/meta.jsonl"
printf '%s\n' '{"corpora":["proofs/"],"deed":"declared_chora.deed","repo":"x/declared"}' > "$R/corpora.jsonl"
: > "$work/template.txt"
out=$(bash "$census/build-rows.sh" "$R" "$work/template.txt")
row() { local name=$1; jq -c --arg r "$name" 'select(.repo == $r)' <<<"$out"; }
check "declared: only the two files under proofs/ are fixtures" [ "$(row x/declared | jq .fixture_files)" = 2 ]
check "declared: tests/abi/ is kept out of the corpora, so it is own" [ "$(row x/declared | jq .own_files)" = 4 ]
check "undeclared: the path guess still counts tests/ and not proofs/" [ "$(row x/guessed | jq .fixture_files)" = 1 ]

printf '%s\n' '{"error":"x_chora.deed: ProofScopeError: :corpora must not be empty","repo":"x/declared"}' > "$R/corpora.jsonl"
check "an error record stops the run and names the repository" \
  eval '! err=$(bash "$census/build-rows.sh" "$R" "$work/template.txt" 2>&1 >/dev/null) && [[ "$err" == *"proof-scope of x/declared"*"must not be empty"* ]]'
rm "$R/corpora.jsonl"
check "a missing corpora.jsonl stops the run" \
  eval '! err=$(bash "$census/build-rows.sh" "$R" "$work/template.txt" 2>&1 >/dev/null) && [[ "$err" == *"corpora.jsonl is missing"* ]]'

# --- census-repo.sh against throwaway repositories over file:// ----------
forge=$work/forge
mkrepo() { # NAME DEED-BODY (empty: no deed); one Agda file under proofs/
  local name=$1 body=$2
  local src=$forge/fixture/$name
  mkdir -p "$src/proofs/agda"
  echo 'module A where' > "$src/proofs/agda/A.agda"
  if [[ -n $body ]]; then printf '%s\n' "$body" > "$src/${name}_chora.deed"; fi
  git -C "$src" init -q; git -C "$src" add -A
  git -C "$src" -c user.name=t -c user.email=t@example.invalid commit -q -m fixture
  git -C "$src" config uploadpack.allowFilter true
}
deed() { # CLAUSE: a minimal valid repo deed carrying CLAUSE
  printf ';; SPDX-License-Identifier: MPL-2.0\n(repo-deed\n  :schema-version "1.0.0"\n  :canonical-name "fixture"\n  :repo-uuid #u8"gv-clade-index:github.com/fixture/fixture"\n  %s)' "$1"
}
mkrepo good "$(deed '(proof-scope :corpora ("proofs/" "tests/fixtures/") :reason "test")')"
mkrepo bad "$(deed '(proof-scope :corpora ())')"
mkrepo plain "$(deed '(identity :owner "fixture")')"
mkrepo none ""
census_of() { # NAME [READER]: run census-repo.sh, print its corpora record
  local name=$1 reader=${2-}
  MATHESIS_DATA=$work/data MATHESIS_GIT_BASE="file://$forge" MATHESIS_SCOPE_READER=$reader \
    bash "$census/census-repo.sh" "fixture/$name" >/dev/null 2>&1
  cat "$work/data/out/fixture__$name.corpora.jsonl" 2>/dev/null || true  # an empty output file is removed
}
check "a declaration is read through the standards reader" \
  [ "$(census_of good "$std" | jq -c .corpora)" = '["proofs/","tests/fixtures/"]' ]
check "a clause the reader refuses is an error record" \
  eval '[[ "$(census_of bad "$std" | jq -r .error)" == *"bad_chora.deed"*"must not be empty"* ]]'
check "a clause with no reader is an error record, not a guess" \
  eval '[[ "$(census_of good "" | jq -r .error)" == *"names no deed reader"* ]]'
check "a deed without the clause records nothing and needs no reader" [ -z "$(census_of plain "")" ]
check "a repository without a deed records nothing" [ -z "$(census_of none "")" ]

echo "proof_scope_test: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
