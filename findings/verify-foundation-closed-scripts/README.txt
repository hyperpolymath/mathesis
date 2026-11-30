Verification of "foundation-closed deltas" (ring 5), 2026-11-25. Read-only.
firstparent.sh: of 1,102 half-nucleus dependabot commits, 1,038 are on HEAD first-parent (main itself held the half state), 64 not.
dated_lockpresent.txt: date, lock-changed flag, repo, sha for the 2,018 lock-present dependabot workflow commits.
monthly.out: month, lock-present commits, half-nucleus commits. Weekly: Oct 1-7 161/173, Oct 8-14 176/204, Oct 15-21 5/176,
  Oct 22-31 1/249, Nov 1-9 8/205, Nov 10-25 6/239. Cliff coincides with GitHub workflow lockfiles public preview (2026-10-14),
  where Dependabot regenerates the lock entry in the same PR for onboarded workflows.
Residual sample (proven-cicd-and-workflows bb2ad066 etc.): rust-ci.yml is not in actions.lock (not onboarded); Dependabot leaves
  the lock unchanged by documented design, so the bump did not break the nucleus.
