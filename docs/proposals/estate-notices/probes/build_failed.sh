#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Read-only probe used for docs/proposals/estate-notices-survey.adoc.
# Needs gh (REST) and jq, and API read access to each repository it is given.
# Revised 2026-12-28 after review: a run whose jobs were not fetched is marked
# "<jobs not observed>" and is never read as a workflow that could not start,
# and the raw first error line is kept (raw_err) for classification.
# Build failed_runs.jsonl: one row per failed workflow run in the sample, with a cause signature.
cd "${NX_DIR:-.}"
: > failed_runs.jsonl
for f in runs2/*.bad.jsonl; do
  b=$(basename "$f" .bad.jsonl)
  [ -s "jobs/$b.jsonl" ] || : > "jobs/$b.jsonl"; [ -s "errsig/$b.jsonl" ] || : > "errsig/$b.jsonl"
  jq -c -n --slurpfile runs "$f" --slurpfile jobs "jobs/$b.jsonl" --slurpfile errs "errsig/$b.jsonl" '
    def norm: sub("^##\\[error\\]";"") | gsub("[0-9a-f]{7,40}";"<h>") | gsub("[0-9]+";"N") | .[0:140];
    ($jobs | map({key:(.run|tostring), value:.}) | from_entries) as $J
    | ($errs | group_by(.run) | map({key:(.[0].run|tostring), value:.}) | from_entries) as $E
    | $runs[] | select(.conclusion=="failure" or .conclusion=="timed_out" or .conclusion=="startup_failure")
    | . as $r | ($J[($r.id|tostring)] // null) as $j | ($E[($r.id|tostring)] // []) as $e
    | ($j.jobs // [] | map(select(.conclusion=="failure" or .conclusion=="timed_out"))) as $fj
    | ($e | map({name, raw:((.errs[0] // "<none>")|sub("^##\\[error\\]";"")|.[0:200]), err:((.errs[0] // "<none>")|norm)})) as $pairs
    | ($pairs | map(select(.err|test("^Process completed with exit code|^<none>|^<log unavailable>")|not)) | sort_by(.name)) as $specific
    | (if $j==null then {job:"<jobs not observed>", err:"the jobs of this run were not fetched", raw:""}
       elif ($fj|length)==0 then {job:"<no job ran>", err:("startup or workflow-file error: " + ($r.path // $r.name)), raw:""}
       elif ($specific|length)>0 then {job:$specific[0].name, err:$specific[0].err, raw:$specific[0].raw}
       else ($fj|sort_by(.name)|.[0]) as $x | {job:$x.name, err:("step: " + ($x.failed_steps|join(" + "))), raw:""} end) as $s
    | {repo:$r.repo, id:$r.id, wf:$r.name, path:$r.path, event:$r.event, conclusion:$r.conclusion, actor:$r.actor, branch:$r.branch, sha:$r.sha, attempt:$r.attempt, day:$r.created_at[0:10], created_at:$r.created_at,
       failed_jobs:($fj|length), total_jobs:($j.total_jobs // 0), sig_job:$s.job, sig_err:$s.err, raw_err:$s.raw, sig:($r.name + " | " + $s.job + " | " + $s.err)}' >> failed_runs.jsonl
done
wc -l failed_runs.jsonl
