#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Read-only probe used for docs/proposals/estate-notices-survey.adoc, kept as run.
# Needs gh (REST) and jq, and API read access to each repository it is given.
# usage: fetch_errsig.sh owner/repo -> errsig/<repo>.jsonl : first error lines of each failed job's log
set -u
r="$1"; mkdir -p errsig; o="errsig/${r/\//__}.jsonl"; : > "$o"; tmp=$(mktemp)
jq -r '. as $x|.jobs[]|select(.conclusion=="failure" or .conclusion=="timed_out")|[$x.run,.id,.name]|@tsv' "jobs/${r/\//__}.jsonl" | while IFS=$'\t' read -r run jid name; do
  if gh api "repos/$r/actions/jobs/$jid/logs" > "$tmp" 2>/dev/null; then
    errs=$(grep -a -E '##\[error\]' "$tmp" | head -6 | sed -E 's/^[0-9T:.-]+Z //; s/\x1b\[[0-9;]*m//g' | cut -c1-240 | jq -R . | jq -s -c .)
    lines=$(wc -l < "$tmp")
  else errs='["<log unavailable>"]'; lines=0; fi
  jq -c -n --arg repo "$r" --argjson run "$run" --argjson job "$jid" --arg name "$name" --argjson errs "$errs" --argjson lines "$lines" '{repo:$repo,run:$run,job:$job,name:$name,lines:$lines,errs:$errs}' >> "$o"
done
rm -f "$tmp"; echo "$r errsig=$(wc -l < "$o")"
