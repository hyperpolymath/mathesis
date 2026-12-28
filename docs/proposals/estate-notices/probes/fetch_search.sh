#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Read-only probe used for docs/proposals/estate-notices-survey.adoc, kept as run.
# Needs gh (REST) and jq, and API read access to each repository it is given.
set -u
out=search_items.jsonl; : > "$out"; : > search_log.txt
for o in hyperpolymath metadatastician; do
 for kind in pr issue; do
  for d in 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do
    day="2026-12-$d"; page=1
    while :; do
      r=$(gh api -X GET search/issues -f q="org:$o is:$kind created:$day" -f per_page=100 -f page=$page 2>>search_log.txt) || { echo "ERR $o $kind $day p$page" >> search_log.txt; sleep 15; r=$(gh api -X GET search/issues -f q="org:$o is:$kind created:$day" -f per_page=100 -f page=$page 2>>search_log.txt) || { echo "FAIL $o $kind $day p$page" >> search_log.txt; break; }; }
      n=$(jq '.items|length' <<<"$r"); tot=$(jq '.total_count' <<<"$r"); inc=$(jq '.incomplete_results' <<<"$r")
      echo "$o $kind $day p$page n=$n total=$tot incomplete=$inc" >> search_log.txt
      jq -c '.items[] | {repo:(.repository_url|sub("https://api.github.com/repos/";"")), number, is_pr:(has("pull_request")), title, user:.user.login, utype:.user.type, state, comments, created_at, closed_at, merged_at:(.pull_request.merged_at // null), draft:(.draft // null), labels:[.labels[].name], author_association}' <<<"$r" >> "$out"
      [ "$n" -lt 100 ] && break
      page=$((page+1)); [ $page -gt 10 ] && { echo "CAP $o $kind $day" >> search_log.txt; break; }
      sleep 2.2
    done
    sleep 2.2
  done
 done
done
echo DONE >> search_log.txt
