# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
def tcls:
  if .user=="hyperpolymath" then "T0 owner-account (no notice to owner)"
  elif .ev=="comment" and (.head|test("couldn.t start because the paying account|reached your Codex usage limits")) then "T1 bot-cannot-run"
  elif .ev=="comment" and .user=="gitnotebooks[bot]" then "T2 link-only"
  elif .ev=="comment" and (.head|test("Quality Gate Passed")) then "T3 pass-report"
  elif .ev=="comment" and (.head|test("regenerated on every run|codex-pull-request-review-summary")) then "T4 sticky-status"
  elif .user=="chatgpt-codex-connector[bot]" and (.ev=="review" or .ev=="review_comment") then "T5 review-finding"
  elif .user=="github-advanced-security[bot]" then "T5 review-finding"
  elif .ev=="comment" and (.head|test("Quality Gate Failed")) then "T5 review-finding"
  elif .utype=="User" then "T6 human"
  elif .user=="whatproblem-ai[bot]" then "T7 issue-restatement"
  elif .user=="dependabot[bot]" then "T8 dependabot-housekeeping"
  else "T? other" end;
