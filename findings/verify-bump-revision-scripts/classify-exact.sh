#!/bin/bash
# classify-exact.sh <repo-path>: per dependabot Cargo.lock commit and per CI job config, compare the job's
# resolved package set (name+version, cargo tree, linux x86_64) at parent vs commit. survives iff identical.
R=$1; W=/tmp/bmrev2; mkdir -p $W; cd "$R"
declare -A JOB
JOB[release-default]="-e normal,build"
JOB[test-default]="-e normal,build,dev"
JOB[test-http]="-e normal,build,dev --features http"
JOB[bridge-http]="-e normal,build --features http"
JOB[coverage-allfeat]="-e normal,build,dev --all-features"
JOB[clippy-hss]="-e normal,build,dev --features http,sarif,signing"
tr_(){ (cd $1 && timeout 300 cargo tree --locked --target x86_64-unknown-linux-gnu $2 --prefix none --format '{p}' 2>/dev/null) | awk '{print $1" "$2}' | sort -u; }
for c in $(git log --format=%h --author=dependabot -- Cargo.lock); do
  subj=$(git log -1 --format=%s $c)
  rm -rf $W/a $W/b; mkdir -p $W/a $W/b; git archive $c^ | tar -x -C $W/a 2>/dev/null; git archive $c | tar -x -C $W/b 2>/dev/null
  for j in "${!JOB[@]}"; do
    A=$(tr_ $W/a "${JOB[$j]}"); B=$(tr_ $W/b "${JOB[$j]}")
    if [ -z "$A" ] || [ -z "$B" ]; then echo -e "$c\t$j\t-\tERROR\t$subj"; continue; fi
    d=$(diff <(echo "$A") <(echo "$B") | grep -c '^[<>]')
    v=survives; [ $d -gt 0 ] && v=recheck
    echo -e "$c\t$j\t$d\t$v\t$subj"
  done
done
