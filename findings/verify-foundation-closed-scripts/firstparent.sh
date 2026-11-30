#!/usr/bin/env bash
# For each half-nucleus commit: is it on HEAD's first-parent chain (i.e. was main itself in the half state),
# and is the first lock-changing follow-up commit reachable inside the same merge (same PR) or a later main commit?
# Output: repo sha on_first_parent
awk -F'\t' '$3==1 && $4==0 {print $1"\t"$2}' /tmp/r5/half_nucleus.tsv | sort > /tmp/r5/fc_hn.tsv
cut -f1 /tmp/r5/fc_hn.tsv | sort -u | while read r; do
  d="/home/user/estate/$r"
  git -C "$d" rev-list --first-parent HEAD 2>/dev/null | sort > /tmp/r5/fc_fp.$$
  grep -P "^\Q$r\E\t" /tmp/r5/fc_hn.tsv | cut -f2 | sort > /tmp/r5/fc_h.$$
  comm -12 /tmp/r5/fc_fp.$$ /tmp/r5/fc_h.$$ | sed "s|^|$r\t|;s|$|\t1|"
  comm -13 /tmp/r5/fc_fp.$$ /tmp/r5/fc_h.$$ | sed "s|^|$r\t|;s|$|\t0|"
done
rm -f /tmp/r5/fc_fp.$$ /tmp/r5/fc_h.$$
