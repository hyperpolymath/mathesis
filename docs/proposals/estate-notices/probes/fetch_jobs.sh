#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Read-only probe used for docs/proposals/estate-notices-survey.adoc, kept as run.
# Needs gh (REST) and jq, and API read access to each repository it is given.
# usage: fetch_jobs.sh owner/repo -> jobs/<repo>.jsonl : failed jobs+failed steps for every failed run
set -u
r="$1"; b="runs2/${r/\//__}"; mkdir -p jobs; o="jobs/${r/\//__}.jsonl"; : > "$o"
jq -r 'select(.conclusion=="failure" or .conclusion=="timed_out" or .conclusion=="startup_failure")|.id' "$b.bad.jsonl" | while read -r id; do
  j=$(gh api -X GET "repos/$r/actions/runs/$id/jobs" -f per_page=100 -f filter=latest 2>>jobs/err.log) || { echo "ERR $r $id" >> jobs/err.log; continue; }
  jq -c --arg repo "$r" --argjson run "$id" '{repo:$repo,run:$run,total_jobs:.total_count,jobs:[.jobs[]|{id,name,conclusion,started_at,completed_at,failed_steps:[.steps[]?|select(.conclusion=="failure")|.name]}]}' <<<"$j" >> "$o"
done
wc -l < "$o"
