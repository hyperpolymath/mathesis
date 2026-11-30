Verification of ring-5 candidate "certain repair" (2026-11-25), read-only. Blobs fetched to /tmp/vcr.
g1_commits.tsv     543 commits whose subject matches the trivial-syntax G1 regex (from /tmp/allsubj.tsv)
sample.tsv         90 commits drawn by shuf with a fixed random source; pairs.tsv/pairs2.tsv = changed workflow files (<=2 per commit, 144 pairs)
idx.tsv            index -> /tmp/vcr/<i>.x (parent blob) and <i>.y (committed repair)
replay_g1.rb(.out)         probe's closed-key schema; radius-1 localized search (re-indent run of 1..6 lines by |d|<=8, else 1-line delete)
replay_g1_strict.rb(.out)  stricter schema (closed `on` events, closed step keys, run xor uses), |d|<=12, nf ignores trailing whitespace
replay_lib.rb, inspect.rb, inspect2.rb   helpers to print the minimal ops for one index
Strict result: 80 invalid->valid pairs (55 commits): certain & equals committed repair 62; certain & differs 11; no radius-1 repair 7.
