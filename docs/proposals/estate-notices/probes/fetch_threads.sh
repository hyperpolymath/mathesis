#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Read-only probe used for docs/proposals/estate-notices-survey.adoc, kept as run.
# Needs gh (REST) and jq, and API read access to each repository it is given.
# This measures a cohort: every comment and review, whenever written, on the
# threads opened in the window. It does not bound events by their own date, and
# it does not see events in the window on threads opened earlier.
# usage: fetch_threads.sh owner/repo -> threads/<repo>.jsonl : one record per thread event (comment, review, review_comment) on PRs/issues created in window
set -u
r="$1"; mkdir -p threads; o="threads/${r/\//__}.jsonl"; : > "$o"
rl=$(tr 'A-Z' 'a-z' <<<"$r")
jq -r --arg r "$rl" 'select((.repo|ascii_downcase)==$r)|[.number,(if .is_pr then "pr" else "issue" end),.user]|@tsv' search_items.jsonl | while IFS=$'\t' read -r n kind author; do
  for p in 1 2 3; do
    j=$(gh api -X GET "repos/$r/issues/$n/comments" -f per_page=100 -f page=$p 2>>threads/err.log) || { echo "ERR $r $n comments" >> threads/err.log; break; }
    jq -c --arg repo "$r" --argjson n "$n" --arg kind "$kind" --arg author "$author" '.[]|{repo:$repo,n:$n,kind:$kind,author:$author,ev:"comment",user:.user.login,utype:.user.type,created:.created_at,updated:.updated_at,edited:(.created_at!=.updated_at),len:(.body|length),head:(.body[0:120]|gsub("[\r\n]+";" "))}' <<<"$j" >> "$o"
    [ "$(jq length <<<"$j")" -lt 100 ] && break
  done
  if [ "$kind" = pr ]; then
    j=$(gh api -X GET "repos/$r/pulls/$n/reviews" -f per_page=100 2>>threads/err.log) && jq -c --arg repo "$r" --argjson n "$n" --arg author "$author" '.[]|{repo:$repo,n:$n,kind:"pr",author:$author,ev:"review",user:.user.login,utype:.user.type,created:.submitted_at,state:.state,len:(.body|length)}' <<<"$j" >> "$o"
    j=$(gh api -X GET "repos/$r/pulls/$n/comments" -f per_page=100 2>>threads/err.log) && jq -c --arg repo "$r" --argjson n "$n" --arg author "$author" '.[]|{repo:$repo,n:$n,kind:"pr",author:$author,ev:"review_comment",user:.user.login,utype:.user.type,created:.created_at,updated:.updated_at,edited:(.created_at!=.updated_at),review:.pull_request_review_id}' <<<"$j" >> "$o"
  fi
done
echo "$r events=$(wc -l < "$o")"
