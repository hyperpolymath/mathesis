#!/usr/bin/env bash
r="$1"
git -C "/home/user/estate/$r" log HEAD --no-merges --no-renames --name-only --format='@@%H%x09%cs%x09%s' -- .github/workflows 2>/dev/null | awk -v repo="$r" -F'\t' '
function kind(s,  t) { t=tolower(s);
  if (t ~ /^revert/) return "revert";
  if (t ~ /^fix|fix\(/) return "fix";
  if (t ~ /^(chore|ci|build|refactor|style|docs)(\(|:|!)/) return "chore";
  if (t ~ /^feat(\(|:|!)/) return "feat";
  return "other" }
function flush() { if (h!="" && n==1) print repo "\t" h "\t" d "\t" f "\t" k "\t" s }
/^@@/ { flush(); h=substr($1,3); d=$2; s=$3; k=kind(s); n=0; f=""; next }
NF==0 { next }
$0 ~ /^\.github\/workflows\/actions\.lock$/ { next }
$0 ~ /^\.github\/workflows\/[^\/]+\.ya?ml$/ { n++; f=$0; next }
END { flush() }'
