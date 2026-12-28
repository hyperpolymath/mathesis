#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Read-only probe used for docs/proposals/estate-notices-survey.adoc, kept as run.
# Needs gh (REST) and jq, and API read access to each repository it is given.
# usage: fetch_runs2.sh owner/repo
# Writes runs2/<repo>.totals.jsonl (per day, per conclusion: total_count) and runs2/<repo>.bad.jsonl (every non-success, non-skipped run)
set -u
r="$1"; b="runs2/${r/\//__}"; mkdir -p runs2; : > "$b.totals.jsonl"; : > "$b.bad.jsonl"
slices() { # day -> list of created ranges; day whole, or 2h slices
  local day="$1" mode="$2"
  if [ "$mode" = whole ]; then echo "$day"; else for h in 00 02 04 06 08 10 12 14 16 18 20 22; do h2=$(printf '%02d' $((10#$h+1))); echo "${day}T${h}:00:00Z..${day}T${h2}:59:59Z"; done; fi
}
for d in 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do
  day="2026-12-$d"
  for st in "" success failure cancelled skipped timed_out startup_failure action_required neutral; do
    if [ -z "$st" ]; then t=$(gh api -X GET "repos/$r/actions/runs" -f created="$day" -f per_page=1 --jq .total_count 2>>runs2/err.log) || { echo "ERR $r $day all" >> runs2/err.log; t=null; }
    else t=$(gh api -X GET "repos/$r/actions/runs" -f created="$day" -f status="$st" -f per_page=1 --jq .total_count 2>>runs2/err.log) || { echo "ERR $r $day $st" >> runs2/err.log; t=null; }; fi
    echo "{\"repo\":\"$r\",\"day\":\"$day\",\"status\":\"${st:-all}\",\"total\":$t}" >> "$b.totals.jsonl"
  done
  for st in failure cancelled timed_out startup_failure action_required; do
    tot=$(jq -r --arg d "$day" --arg s "$st" 'select(.day==$d and .status==$s)|.total' "$b.totals.jsonl" | tail -1)
    [ "$tot" = 0 ] || [ "$tot" = null ] && continue
    mode=whole; [ "$tot" -gt 1000 ] && mode=split
    while read -r rng; do
      page=1
      while :; do
        j=$(gh api -X GET "repos/$r/actions/runs" -f created="$rng" -f status="$st" -f per_page=100 -f page=$page 2>>runs2/err.log) || { echo "ERR $r $rng $st p$page" >> runs2/err.log; break; }
        n=$(jq '.workflow_runs|length' <<<"$j")
        jq -c --arg repo "$r" '.workflow_runs[] | {repo:$repo,id,name,path,event,conclusion,actor:.actor.login,trig:.triggering_actor.login,branch:.head_branch,sha:.head_sha,attempt:.run_attempt,prs:[.pull_requests[].number],created_at,updated_at}' <<<"$j" >> "$b.bad.jsonl"
        [ "$n" -lt 100 ] && break
        page=$((page+1)); [ $page -gt 10 ] && { echo "CAP $r $rng $st" >> runs2/err.log; break; }
      done
    done < <(slices "$day" "$mode")
  done
done
echo "$r bad=$(wc -l < "$b.bad.jsonl")"
