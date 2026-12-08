#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# Usage: census-repo.sh OWNER/REPO   (run with cwd-independent absolute paths)
# Writes per-repo outputs into $BASE/out/<owner>__<repo>.{files,decls,holes,agdaopts,status,unreach,meta}.jsonl
# meta records the provenance of the row: the commit that the census read and
# the time it read it (UTC). build-rows.sh refuses a row without it.
set -uo pipefail
FN=$1
BASE=${MATHESIS_DATA:?set MATHESIS_DATA to the census work directory}
HOLES=$(cd "$(dirname "$0")" && pwd)/proof-holes.sh
KEY=${FN/\//__}
D=$BASE/clones/$KEY
O=$BASE/out/$KEY
mkdir -p "$BASE/out"
rm -rf "$D" "$O".*

# MATHESIS_GIT_BASE lets the tests point the census at a local forge (file://).
GIT_BASE=${MATHESIS_GIT_BASE:-https://github.com}
clone() { timeout 600 git clone -q --depth 1 --filter=blob:none --no-checkout "$GIT_BASE/$FN" "$D" 2>&1; }
err=$(clone); rc=$?
if [ $rc -ne 0 ]; then
  rm -rf "$D"; sleep 2; err=$(clone); rc=$?
fi
if [ $rc -ne 0 ]; then
  jq -cnS --arg r "$FN" --arg e "$(printf '%s' "$err" | tr '\n' ' ' | cut -c1-300)" --argjson rc $rc '{repo:$r,error:$e,exit:$rc}' > "$O.unreach.jsonl"
  rm -rf "$D"; exit 0
fi

commit=$(git -C "$D" rev-parse --verify -q HEAD) \
  && jq -cnS --arg r "$FN" --arg c "$commit" --arg t "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '{repo:$r,commit:$c,censused_at:$t}' > "$O.meta.jsonl"
git -C "$D" ls-tree -r --name-only HEAD > "$O.tree" 2>/dev/null || true
if ! [ -s "$O.tree" ]; then rm -rf "$D" "$O.tree"; exit 0; fi

# proof-status docs: a status page, a needs list, or a proof-debt ledger
# (e.g. CREUSOT-PROOF-DEBT.tsv). build-rows.sh ranks them when a repo has
# several, so the status page is the one a row names.
grep -iE '(^|/)(PROOF-STATUS[^/]*|PROOF-NEEDS[^/]*|[^/]*proof-debt[^/]*)$' "$O.tree" \
  | jq -RcS --arg r "$FN" '{path:., repo:$r}' > "$O.status.jsonl"

# Declared prover corpora (PROOF-POLICY §3). A repository names the trees
# that exercise provers in the (proof-scope :corpora (...)) clause of its
# chora deed (standards clauses/proof-scope.abnf). build-rows.sh then counts
# its fixtures from that declaration instead of guessing from path names.
# The clause is read by the standards reader (checkProofScope in
# deed_lint.js under MATHESIS_SCOPE_READER), never parsed here. A deed the
# reader refuses, or a clause with no reader to read it, is recorded as an
# error, and build-rows.sh stops on it: a declaration is never silently
# replaced by the guess. A deed without the clause costs no reader.
: > "$O.corpora.jsonl"
scope_err() { local msg=$1; jq -cnS --arg r "$FN" --arg e "$msg" '{repo:$r,error:$e}' > "$O.corpora.jsonl"; }
mapfile -t deeds < <(grep -E '^[^/]+_chora\.deed$' "$O.tree" || true)
if [[ ${#deeds[@]} -gt 1 ]]; then
  scope_err "more than one chora deed at the root: ${deeds[*]}"
elif [[ ${#deeds[@]} -eq 1 ]]; then
  deed=${deeds[0]}
  (cd "$D" && timeout 600 git checkout -q HEAD -- "$deed" >/dev/null 2>&1) || true
  if grep -q '(proof-scope' "$D/$deed" 2>/dev/null; then
    lint=${MATHESIS_SCOPE_READER:+$MATHESIS_SCOPE_READER/1-formats/deed/tools/deed_lint.js}
    if [[ -z $lint || ! -f $lint ]]; then
      scope_err "$deed declares (proof-scope) and MATHESIS_SCOPE_READER names no deed reader"
    elif ! got=$(LINT=$lint DEED=$D/$deed NAME=$deed bun -e '
        try {
          const { checkProofScope } = await import(process.env.LINT);
          if (typeof checkProofScope !== "function")
            throw new Error("the deed reader has no checkProofScope; pin a standards commit with the proof-scope profile");
          const { readFileSync } = await import("node:fs");
          const s = checkProofScope(readFileSync(process.env.DEED, "utf8"), process.env.NAME);
          process.stdout.write(JSON.stringify(s === null ? null : s.corpora));
        } catch (e) {
          process.stdout.write(`${e.name}: ${String(e.message).split("\n")[0]}`);
          process.exit(1);
        }' 2>/dev/null); then
      scope_err "$deed: ${got:-the deed reader failed without a message}"
    elif [[ $got != null ]]; then
      jq -cnS --arg r "$FN" --arg d "$deed" --argjson c "$got" '{repo:$r,deed:$d,corpora:$c}' > "$O.corpora.jsonl"
    fi
  fi
fi

# candidate paths
grep -E '\.(agda|lagda|lagda\.md|idr|lidr|ipkg|lean|v|thy|tla|cfg|dk|lp|smt2|tptp|p|ads|adb|adc|mlw|fst|dfy|als|gpr)$|(^|/)(\.?lean-toolchain|lakefile\.lean|lakefile\.toml|_CoqProject|dune|dune-project)$|\.agda-lib$' "$O.tree" > "$O.cand"

# Rust verification (PROOF-POLICY §1.2: Creusot with Pearlite contracts, and
# Verus). Proofs in Rust live in .rs files, which no prover extension marks,
# so a crate is found by its manifest instead: a [package] Cargo.toml that
# depends on a verifier crate. Its .rs files are checked out and kept only
# when they carry a contract or proof marker, so an unverified crate costs one
# manifest read and contributes nothing. Kani harnesses (§4.1) need no
# dependency and are not detected by this rule.
VERIFIER_DEP='^[[:space:]]*(creusot-std|creusot_std|creusot-contracts|creusot_contracts|vstd|verus_builtin|verus_builtin_macros)[[:space:]]*='
RUST_MARK='(creusot_std|creusot_contracts|creusot)::(macros::)?(requires|ensures|invariant|variant|trusted|logic|predicate|proof_assert)|#\[[[:space:]]*(requires|ensures)[[:space:]]*\(|verus![[:space:]]*\{'
grep -E '(^|/)Cargo\.toml$' "$O.tree" > "$O.cargo" || true
: > "$O.rsdirs"
if [ -s "$O.cargo" ]; then
  tr '\n' '\0' < "$O.cargo" | (cd "$D" && timeout 600 xargs -0 -n 400 git checkout -q HEAD -- >/dev/null 2>&1)
  while IFS= read -r p; do
    m=$D/$p
    grep -qE '^\[package\]' "$m" 2>/dev/null || continue
    grep -qE "$VERIFIER_DEP" "$m" 2>/dev/null || continue
    printf '%s\n' "${p%Cargo.toml}" >> "$O.rsdirs"
  done < "$O.cargo"
fi
if [ -s "$O.rsdirs" ]; then
  grep -E '\.rs$' "$O.tree" \
  | awk 'NR==FNR { d[NR]=$0; n=NR; next } { for (i=1;i<=n;i++) if (d[i] == "" || index($0, d[i]) == 1) { print; break } }' "$O.rsdirs" - \
  > "$O.rscand" || true
  if [ -s "$O.rscand" ]; then
    tr '\n' '\0' < "$O.rscand" | (cd "$D" && timeout 1800 xargs -0 -n 400 git checkout -q HEAD -- >/dev/null 2>&1)
    while IFS= read -r p; do
      grep -qE "$RUST_MARK" "$D/$p" 2>/dev/null && printf '%s\n' "$p" >> "$O.cand"
    done < "$O.rscand"
  fi
fi
rm -f "$O.cargo" "$O.rsdirs" "$O.rscand"

if ! [ -s "$O.cand" ]; then rm -rf "$D"; rm -f "$O.tree" "$O.cand"; [ -s "$O.status.jsonl" ] || rm -f "$O.status.jsonl"; exit 0; fi

# .cfg only if a .tla sits in the same directory; dune only if .v exists
grep -E '\.tla$' "$O.cand" | sed -E 's#[^/]*$##' | sort -u > "$O.tladirs"
grep -qE '\.v$' "$O.cand" && HASV=1 || HASV=0
: > "$O.co"
while IFS= read -r p; do
  case "$p" in
    *.cfg) dir=${p%"${p##*/}"}; grep -qxF -- "$dir" "$O.tladirs" && echo "$p" >> "$O.co" ;;
    dune|*/dune|dune-project|*/dune-project) [ $HASV = 1 ] && echo "$p" >> "$O.co" ;;
    *) echo "$p" >> "$O.co" ;;
  esac
done < "$O.cand"

if [ -s "$O.co" ]; then
  tr '\n' '\0' < "$O.co" | (cd "$D" && timeout 1800 xargs -0 -n 400 git checkout -q HEAD -- >/dev/null 2>&1)
fi

# Rocq repo-level gate
ROCQ=0
if grep -qE '(^|/)_CoqProject$' "$O.cand"; then ROCQ=1; fi
if [ $ROCQ = 0 ] && [ $HASV = 1 ]; then
  while IFS= read -r p; do
    case "$p" in dune|*/dune|dune-project|*/dune-project) grep -qiE '\(coq|\(rocq' "$D/$p" 2>/dev/null && ROCQ=1 ;; esac
  done < "$O.co"
  if [ $ROCQ = 0 ]; then
    while IFS= read -r p; do
      grep -qE '(Require|Theorem)' "$D/$p" 2>/dev/null && { ROCQ=1; break; }
    done < <(grep -E '\.v$' "$O.co")
  fi
fi
# SPARK gate. An Ada file is a SPARK proof file only when SPARK analysis is
# switched on for it: the file itself carries SPARK_Mode, or a configuration-
# pragma file (.adc) switches it on for the whole project. A .gpr proves
# nothing on its own: every Ada project has one. (Until 2026-11-09 a .gpr alone
# made every .ads/.adb in the repository count as SPARK.)
SPARK_GLOBAL=0
while IFS= read -r p; do
  grep -qi 'SPARK_Mode' "$D/$p" 2>/dev/null && { SPARK_GLOBAL=1; break; }
done < <(grep -E '\.adc$' "$O.co")
SPARK_ANY=$SPARK_GLOBAL
if [ $SPARK_ANY = 0 ]; then
  while IFS= read -r p; do grep -qi 'SPARK_Mode' "$D/$p" 2>/dev/null && { SPARK_ANY=1; break; }; done < <(grep -E '\.(ads|adb)$' "$O.co")
fi

prover_of() {
  case "$1" in
    *.agda|*.lagda|*.lagda.md|*.agda-lib) echo agda ;;
    *.idr|*.lidr|*.ipkg) echo idris2 ;;
    *.lean|*lean-toolchain|*lakefile.lean|*lakefile.toml) echo lean ;;
    *.v|*_CoqProject) echo rocq ;;
    *.thy) echo isabelle ;;
    *.tla|*.cfg) echo tla ;;
    *.dk) echo dedukti ;;
    *.lp) echo lambdapi ;;
    *.smt2) echo smtlib ;;
    *.tptp|*.p) echo tptp ;;
    *.ads|*.adb|*.adc|*.gpr) echo spark ;;
    *.mlw) echo why3 ;;
    *.fst) echo fstar ;;
    *.dfy) echo dafny ;;
    *.als) echo alloy ;;
  esac
}
ext_of() {
  local b=${1##*/}
  case "$b" in
    *.lagda.md) echo lagda.md ;;
    lean-toolchain|.lean-toolchain|lakefile.lean|lakefile.toml|_CoqProject) echo "$b" ;;
    *.agda-lib) echo agda-lib ;;
    *.*) echo "${b##*.}" ;;
    *) echo "$b" ;;
  esac
}

: > "$O.keep"
while IFS= read -r p; do
  f=$D/$p
  case "$p" in
    dune|*/dune|dune-project|*/dune-project) continue ;;
    *.v)
      [ $ROCQ = 1 ] || continue
      # skip obvious Verilog
      if grep -qE '^\s*endmodule' "$f" 2>/dev/null && ! grep -qE '^\s*(Require|From|Theorem|Lemma|Definition|Inductive)' "$f"; then continue; fi ;;
    *.ads|*.adb) [ $SPARK_GLOBAL = 1 ] || grep -qi 'SPARK_Mode' "$f" 2>/dev/null || continue ;;
    *.adc) grep -qi 'SPARK_Mode' "$f" 2>/dev/null || continue ;;
    *.gpr) [ $SPARK_ANY = 1 ] || continue ;;
    *.p) grep -qE '^\s*(fof|cnf|tff|thf|include)\(' "$f" 2>/dev/null || continue ;;
    *.lp) grep -qE '^\s*(symbol|require|rule|constant|injective|opaque)\b' "$f" 2>/dev/null || continue ;;
  esac
  echo "$p" >> "$O.keep"
done < "$O.co"

# A .rs file is labelled by its verifier: rs-verus when it holds a verus!
# block, rs-creusot otherwise (it was kept for a Creusot marker).
rs_ext() { if grep -qE 'verus![[:space:]]*\{' "$D/$1" 2>/dev/null; then echo rs-verus; else echo rs-creusot; fi; }
while IFS= read -r p; do
  case "$p" in *.rs) e=$(rs_ext "$p") ;; *) e=$(ext_of "$p") ;; esac
  # The blob id lets build-rows.sh tell a template file from a repository's own
  # rewrite of it at the same path (see template-blobs.sh).
  b=$(git -C "$D" rev-parse "HEAD:$p" 2>/dev/null || true)
  jq -cnS --arg b "$b" --arg e "$e" --arg p "$p" --arg r "$FN" '{blob:$b,ext:$e,path:$p,repo:$r}'
done < "$O.keep" > "$O.files.jsonl"

# declarations: emit TSV prover\tkind\tline\tname\tfile then convert
: > "$O.decl.tsv"
while IFS= read -r p; do
  f=$D/$p; pr=$(prover_of "$p")
  [ -f "$f" ] || continue
  case "$p" in
    *.lean)
      grep -nE '^\s*((private|protected|noncomputable|partial|unsafe|@\[[^]]*\])\s+)*(theorem|lemma|def|structure|inductive|axiom)\s+[^ :({\[]+' "$f" \
      | sed -E 's/^([0-9]+):\s*((private|protected|noncomputable|partial|unsafe|@\[[^]]*\])\s+)*(theorem|lemma|def|structure|inductive|axiom)\s+([^ :({[]+).*/\1\t\4\t\5/' \
      | awk -F'\t' -v pr=lean -v fl="$p" 'NF==3{print pr"\t"$2"\t"$1"\t"$3"\t"fl}' ;;
    *.v)
      grep -nE '^\s*(Theorem|Lemma|Corollary|Proposition|Fact|Remark|Definition|Fixpoint|Inductive|Axiom|Parameter)\s+[^ :({]+' "$f" \
      | sed -E 's/^([0-9]+):\s*(Theorem|Lemma|Corollary|Proposition|Fact|Remark|Definition|Fixpoint|Inductive|Axiom|Parameter)\s+([^ :({.]+).*/\1\t\2\t\3/' \
      | awk -F'\t' -v pr=rocq -v fl="$p" 'NF==3{print pr"\t"$2"\t"$1"\t"$3"\t"fl}' ;;
    *.thy)
      grep -nE '^\s*(theorem|lemma|corollary|definition|fun|datatype|axiomatization)\s+[^ :]+' "$f" \
      | sed -E 's/^([0-9]+):\s*(theorem|lemma|corollary|definition|fun|datatype|axiomatization)\s+("?[^ :"]+"?).*/\1\t\2\t\3/' \
      | awk -F'\t' -v pr=isabelle -v fl="$p" 'NF==3{gsub(/"/,"",$3); print pr"\t"$2"\t"$1"\t"$3"\t"fl}' ;;
    *.agda|*.lagda|*.lagda.md)
      awk -v fl="$p" -v lit=$([[ "$p" == *.lagda* ]] && echo 1 || echo 0) '
        BEGIN{code = lit ? 0 : 1; post=0}
        {
          line=$0
          if (lit) {
            if (line ~ /^\\begin\{code\}/ || line ~ /^```/) { if (line ~ /^```/) code = !code; else code=1; next }
            if (line ~ /^\\end\{code\}/) { code=0; next }
            if (!code) next
          }
          if (post && line ~ /^[ \t]+[^ \t-][^ \t]*([ \t]+[^ \t:][^ \t]*)*[ \t]+:([ \t]|$)/) {
            s=line; sub(/^[ \t]+/,"",s); n=split(s,a,/[ \t]+/); for(i=1;i<=n && a[i]!=":";i++) print "agda\tpostulate\t" NR "\t" a[i] "\t" fl; next }
          if (line ~ /^[^ \t]/) post=0
          if (line ~ /^postulate[ \t]+[^ \t]/) { s=line; sub(/^postulate[ \t]+/,"",s); n=split(s,a,/[ \t]+/); for(i=1;i<=n && a[i]!=":";i++) print "agda\tpostulate\t" NR "\t" a[i] "\t" fl }
          if (line ~ /^postulate([ \t]|$)/) { post=1; print "agda\tpostulate-block\t" NR "\tpostulate\t" fl; next }
          if (line ~ /^(data|record)[ \t]+[^ \t]+/) { split(line,a,/[ \t]+/); print "agda\t" a[1] "\t" NR "\t" a[2] "\t" fl; next }
          if (line ~ /^(module|open|import|infix|infixl|infixr|private|abstract|instance|mutual|variable|syntax|pattern|--|\{-)/) next
          if (line ~ /^[^ \t:][^ \t]*([ \t]+[^ \t:][^ \t]*)*[ \t]+:([ \t]|$)/) { split(line,a,/[ \t]+/); print "agda\tsig\t" NR "\t" a[1] "\t" fl }
        }' "$f" ;;
    *.idr)
      awk -v fl="$p" '
        /^(module|import|namespace|%|--|\|\|\||infix|infixl|infixr|prefix|mutual|parameters|using)/ {next}
        /^((public[ \t]+)?export[ \t]+|private[ \t]+)?(data|record|interface)[ \t]+[^ \t]+/ {
          s=$0; sub(/^((public[ \t]+)?export[ \t]+|private[ \t]+)/,"",s); split(s,a,/[ \t]+/); print "idris2\t" a[1] "\t" NR "\t" a[2] "\t" fl; next }
        /^((public[ \t]+)?export[ \t]+|private[ \t]+|total[ \t]+|partial[ \t]+|covering[ \t]+)*[^ \t:(][^ \t]*[ \t]+:([ \t]|$)/ {
          s=$0; while (s ~ /^(public|export|private|total|partial|covering)[ \t]+/) sub(/^[^ \t]+[ \t]+/,"",s); split(s,a,/[ \t]+/); print "idris2\tsig\t" NR "\t" a[1] "\t" fl }' "$f" ;;
    *.rs)
      # Creusot: a fn whose attributes carry requires/ensures is one contract
      # (uncontracted and #[trusted] fns are not counted). Verus: proof fn and
      # spec fn by keyword; an exec fn counts when a requires/ensures clause
      # follows its signature.
      awk -v fl="$p" -v pr="$(rs_ext "$p")" '
        function fname(s,   t) { t=s; sub(/^.*(^|[^A-Za-z0-9_])fn[ \t]+/,"",t); sub(/[^A-Za-z0-9_].*$/,"",t); return t }
        /^[ \t]*\/\// { next }
        pr == "rs-creusot" {
          if ($0 ~ /(requires|ensures)[ \t]*\(/ && $0 ~ /(#\[|cfg_attr|macros::)/) pend=1
          if ($0 ~ /(^|[^A-Za-z0-9_])fn[ \t]+[A-Za-z_]/) { if (pend) print "creusot\tcontract\t" NR "\t" fname($0) "\t" fl; pend=0 }
          next
        }
        pr == "rs-verus" {
          if ($0 ~ /(^|[^A-Za-z0-9_])(proof|spec)[ \t]+fn[ \t]+[A-Za-z_]/) {
            k = ($0 ~ /proof[ \t]+fn/) ? "proof" : "spec"
            print "verus\t" k "\t" NR "\t" fname($0) "\t" fl; cand=""; next }
          if ($0 ~ /(^|[^A-Za-z0-9_])fn[ \t]+[A-Za-z_]/) { cand=fname($0); cl=NR; if ($0 ~ /\{/) cand=""; next }
          if (cand != "" && $0 ~ /^[ \t]*(requires|ensures)([ \t]|$)/) { print "verus\tcontract\t" cl "\t" cand "\t" fl; cand=""; next }
          if ($0 ~ /\{/) cand=""
        }' "$f" ;;
    *.tla)
      grep -nE '^\s*(THEOREM|LEMMA)\s+[A-Za-z_][A-Za-z0-9_]*\s*==' "$f" \
      | sed -E 's/^([0-9]+):\s*(THEOREM|LEMMA)\s+([A-Za-z0-9_]+).*/\1\t\2\t\3/' \
      | awk -F'\t' -v fl="$p" 'NF==3{print "tla\t"$2"\t"$1"\t"$3"\t"fl}' ;;
    *.cfg)
      awk -v fl="$p" '
        /^[ \t]*(INVARIANT|INVARIANTS|PROPERTY|PROPERTIES)([ \t]|$)/ { mode=$1; for(i=2;i<=NF;i++) if ($i ~ /^[A-Za-z_]/) print "tla\t" mode "\t" NR "\t" $i "\t" fl; next }
        /^[ \t]*[A-Z]+([ \t]|$)/ && $1 ~ /^(CONSTANT|CONSTANTS|INIT|NEXT|SPECIFICATION|SYMMETRY|VIEW|CONSTRAINT|ACTION_CONSTRAINT|CHECK_DEADLOCK|ALIAS|POSTCONDITION)$/ { mode=""; next }
        mode!="" && /^[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*$/ { s=$0; gsub(/[ \t]/,"",s); print "tla\t" mode "\t" NR "\t" s "\t" fl }' "$f" ;;
  esac
done < "$O.keep" >> "$O.decl.tsv"
awk -F'\t' 'NF==5' "$O.decl.tsv" | jq -RcS --arg r "$FN" 'split("\t") | {prover:.[0],kind:.[1],line:(.[2]|tonumber),name:.[3],file:.[4],repo:$r}' > "$O.decls.jsonl"

# Agda OPTIONS pragmas
while IFS= read -r p; do
  case "$p" in
    *.agda|*.lagda|*.lagda.md)
      opts=$(grep -oE '\{-#\s*OPTIONS[^#]*#-\}' "$D/$p" 2>/dev/null | sed -E 's/\{-#\s*OPTIONS\s*//; s/\s*#-\}//' | tr '\n' ' ' | sed 's/ *$//')
      jq -cnS --arg f "$p" --arg o "$opts" --arg r "$FN" '{file:$f,options:$o,repo:$r,safe:($o|test("--safe"))}' ;;
    *.agda-lib)
      fl=$(grep -E '^\s*flags\s*:' "$D/$p" 2>/dev/null | sed -E 's/^\s*flags\s*:\s*//' | tr '\n' ' ' | sed 's/ *$//')
      jq -cnS --arg f "$p" --arg o "$fl" --arg r "$FN" '{file:$f,lib_flags:$o,repo:$r,safe:($o|test("--safe"))}' ;;
  esac
done < "$O.keep" > "$O.agdaopts.jsonl"

# holes (only if any kept proof file)
if [ -s "$O.keep" ]; then
  timeout 1800 bash "$HOLES" --fail-on none "$D" 2>/dev/null | jq -cS --arg r "$FN" '. + {repo:$r}' > "$O.holes.jsonl"
fi

rm -rf "$D"
rm -f "$O.tree" "$O.cand" "$O.co" "$O.tladirs" "$O.decl.tsv" "$O.keep"
for x in "$O".*; do [ -s "$x" ] || rm -f "$x"; done
exit 0
