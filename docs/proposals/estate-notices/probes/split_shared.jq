# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Second step, after classify.jq. Input: the classified runs, slurped.
# A failure signature seen on the default branch, on a schedule, or on three or
# more branches is shared (F7 when no rule named it). One seen on one or two
# pull request branches only is change-specific (F8). A run that classify.jq
# already named F8 is never shared, however many branches show its message.
(group_by([.repo,.sig]) | map({key:(.[0].repo+"\u0001"+.[0].sig), value:{n:length, branches:(map(.branch)|unique|length), onbase:(map(select((.event=="push" and (.branch=="main" or .branch=="master")) or .event=="schedule" or .event=="dynamic"))|length), weeks:(map(if .day<"2026-12-18" then 1 else 2 end)|unique|length)}}) | from_entries) as $G
| .[] | $G[.repo+"\u0001"+.sig] as $g
| ((.cls0!="F8 change-specific") and (($g.onbase>0) or ($g.branches>=3))) as $shared
| . + {sig_n:$g.n, sig_branches:$g.branches, sig_onbase:$g.onbase, sig_weeks:$g.weeks, shared:$shared,
       cls:(if .cls0!="F?" then .cls0 elif $shared then "F7 base-red" else "F8 change-specific" end), to_owner:(.actor=="hyperpolymath")}
