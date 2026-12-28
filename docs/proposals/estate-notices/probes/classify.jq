# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Assign a cause class to each failed run. Order matters: first match wins.
# Rules read the raw first error line where there is one (raw_err), because the
# signature (sig_err) has its digits replaced and would hide a status code.
# A run whose jobs were not fetched is never given a cause.
# F6 needs an explicit missing-credential or missing-setting diagnostic. A bare
# word such as "secret", "token" or "permission" is not evidence: a secret
# scanner that finds a secret is a finding, not an absent credential.
# A check that judges the branch itself (it asks for a rebase) is change-specific
# by construction and is named here, so the shared-cause split never moves it.
# One step-only signature is listed by name because its log was read and says
# "gh: Bad credentials (HTTP 401)": Query repos with open vulnerability alerts.
def cls:
  (if ((.raw_err // "") != "") then .raw_err else .sig_err end) as $e | (.sig_job) as $j | (.wf) as $w |
  if $j=="<jobs not observed>" then "F? not observed"
  elif $j=="<no job ran>" then "F1 cannot-start"
  elif ($e|test("invalid lockfile pin|Unable to resolve action")) then "F1 cannot-start"
  elif ($e|test("merge commit\\(s\\) in the branch|rebase so the branch")) then "F8 change-specific"
  elif ($e|test("tamper guard")) then "F3 approval-request"
  elif ($w|test("^CI gate$|^CI / gate$")) or ($e|test("^CI ?/ ?gate failed")) or ($j|test("^CI/gate$")) then "F2 aggregate-echo"
  elif ($e|test("expires_at|waiver-expired|expired acceptance|Forecast baseline expiry|past expir";"i")) then "F4 time-expiry"
  elif ($e|test("Docker pull failed|Initialize containers|Guix daemon|couldn.t find remote ref|\\b50[234]\\b|\\b429\\b|timed out|timeout|Service Unavailable|rate limit|ECONNRESET|exit code 139|Segmentation|network|Could not resolve host|TLS|Build Hypatia scanner";"i")) then "F5 infrastructure"
  elif ($e|test("Bad credentials|Token cannot|TOKEN is required|Assert a credential exists|prerequisite missing|must be set to a non-empty string|must be a full commit SHA \\(got ..\\)|Resource not accessible|refusing to propagate blind|\\b40[13]\\b|Query repos with open vulnerability alerts")) then "F6 credential-or-config-absent"
  else "F?" end;
