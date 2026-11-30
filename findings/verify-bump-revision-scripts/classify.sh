#!/bin/bash
# classify.sh <repo-path> : for every dependabot commit touching Cargo.lock, compute each CI job's
# reach set (cargo tree, linux x86_64) at the PARENT and intersect with ALL lock entries the bump changed.
# Output TSV: commit  job  n_changed  n_hit  verdict(survives|recheck)  subject
R=$1; W=/tmp/bmrev; mkdir -p $W
cd "$R"
declare -A JOB
JOB[release-default]="-e normal,build"
JOB[test-default]="-e normal,build,dev"
JOB[test-http]="-e normal,build,dev --features http"
JOB[test-http-sarif]="-e normal,build,dev --features http,sarif"
JOB[clippy-hss]="-e normal,build,dev --features http,sarif,signing"
JOB[bridge-http]="-e normal,build --features http"
JOB[coverage-allfeat]="-e normal,build,dev --all-features"
for c in $(git log --format=%h --author=dependabot -- Cargo.lock); do
  subj=$(git log -1 --format=%s $c)
  ch=$(/tmp/lockdiff.sh $c); n=$(echo $ch | wc -w)
  rm -rf $W/src; mkdir -p $W/src; git archive $c^ | tar -x -C $W/src 2>/dev/null
  for j in "${!JOB[@]}"; do
    reach=$( (cd $W/src && timeout 300 cargo tree --locked --target x86_64-unknown-linux-gnu ${JOB[$j]} --prefix none --format '{p}' 2>/dev/null) | awk '{print $1}' | sort -u)
    if [ -z "$reach" ]; then echo -e "$c\t$j\t$n\t-\tERROR\t$subj"; continue; fi
    hit=0; for p in $ch; do echo "$reach" | grep -qx "$p" && hit=$((hit+1)); done
    v=survives; [ $hit -gt 0 ] && v=recheck
    echo -e "$c\t$j\t$n\t$hit\t$v\t$subj"
  done
done
