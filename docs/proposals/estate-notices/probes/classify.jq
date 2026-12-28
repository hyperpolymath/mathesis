# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath)
# Assign a cause class to each failed run. Order matters: first match wins.
def cls:
  (.sig_err) as $e | (.sig_job) as $j | (.wf) as $w |
  if $j=="<no job ran>" then "F1 cannot-start"
  elif ($e|test("invalid lockfile pin|Unable to resolve action")) then "F1 cannot-start"
  elif ($e|test("tamper guard")) then "F3 approval-request"
  elif ($w|test("^CI gate$|^CI / gate$")) or ($e|test("^CI ?/ ?gate failed")) or ($j|test("^CI/gate$")) then "F2 aggregate-echo"
  elif ($e|test("expires_at|waiver-expired|expired acceptance|Forecast baseline expiry|past expir";"i")) then "F4 time-expiry"
  elif ($e|test("Docker pull failed|Initialize containers|Guix daemon|couldn.t find remote ref|503|timed out|timeout|Service Unavailable|rate limit|ECONNRESET|exit code 139|Segmentation|network|Could not resolve host|TLS|Build Hypatia scanner";"i")) then "F5 infrastructure"
  elif ($e|test("credential|Token cannot|token|secret|prerequisite missing|must be a full commit SHA \\(got ..\\)|Query repos with open vulnerability|Preflight|permission|Resource not accessible|403|401";"i")) then "F6 credential-or-config-absent"
  else "F?" end;
