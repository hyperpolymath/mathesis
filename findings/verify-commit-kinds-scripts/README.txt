Read-only check of candidate "Commit kinds as verdict-transition types" (2026-11-25).
cand.sh   : every HEAD non-merge commit whose workflow-dir footprint is one workflow yml (+ optional actions.lock), labelled fix/chore/feat/other by subject regex (17,602 clean rows over 484 clones).
sample.tsv: seeded (srand 20261125) 200 distinct-subject commits per kind.
kt.rb     : fix_transitions.rb (ring5-novel-scripts) adapted to take the sample and tally per kind. Output trans.tsv.
Result (offline gates parse/schema/pins/std, one file per commit):
  fix    n=200  FP>=1=15  PF>=1=1  FF-only=42  none=142
  chore  n=200  FP>=1=3   PF>=1=4  FF-only=33  none=161
  feat   n=200  FP>=1=7   PF>=1=2  FF-only=35  none=158
  other  n=200  FP>=1=1   PF>=1=2  FF-only=64  none=133
Forge check-run kill test NOT run: gh api returned 403 (repository access not enabled for this session).
