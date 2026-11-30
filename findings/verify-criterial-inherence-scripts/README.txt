Kill test (b)/(a) for "criterial inherence", lock-sync gate only, hyperpolymath/rsr-template-repo, run 2026-11-25 (read-only).
commits.txt: 257 first-parent commits from the gate's introduction (0754e14, 2026-09-22) to HEAD 16a8053.
keys.txt: footprint key = git ls-tree ids of .github/workflows, scripts/check-lock-sync.sh, scripts/lock-sync-fix.sh, tests/workflows.
runs.txt: conclusions of check run "actions.lock is in sync with the workflow YAML" per commit (gh api .../commits/SHA/check-runs?check_name=...).
Result: 177 distinct classes / 257 commits (69%). Conclusive runs 213 (206 success, 7 failure; 39 cancelled, 5 none). Classes holding both success and failure: 0.
Runs whose class had already been seen earlier (transportable): 66 / 213.
