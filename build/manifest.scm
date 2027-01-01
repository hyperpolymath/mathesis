;; SPDX-License-Identifier: MPL-2.0
;; SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
;;
;; manifest.scm — the Guix development shell for mathesis.
;;
;;   guix shell -m manifest.scm                  # or: just dev-shell
;;   guix time-machine -C channels.scm -- shell -m manifest.scm   # the pinned Guix
;;
;; Minted by provision-set from the languages detected here (idris2, zig).
;; Tools Guix does not package: idris2 (via pack). They come from mise, which this
;; shell provides:  guix shell -m manifest.scm -- mise install
;; Canon: hyperpolymath/standards 3-practice/provisioning/PROVISIONING-STANDARD.adoc
(concatenate-manifests
 (list
  (specifications->manifest
   (list "git" "bash" "coreutils" "nss-certs" "just" "mise"
         "shellcheck" "chez-scheme" "gmp" "gcc-toolchain" "zig"
         ;; jq: the shared git checker of proof receipts (PROOF-POLICY §8.5.3) reads
         ;; the reader's JSON with it.
         "jq"
         ;; Provers for the proof lanes (re-anchoring plan WO 1.4, ruling D-8 (a)).
         ;; Agda is not taken from Guix: it is the official release binary,
         ;; packaged in build/agda-release.scm and added below (owner ruling
         ;; 2026-12-28). No agda-stdlib: no proof here imports it (owner ruling
         ;; 2026-11-10).
         "coq" "lean4"
         ;; Static site of the generated views (re-anchoring plan WO 4.3).
         "ruby-asciidoctor"))
  ;; Agda 2.7.0.1, the checksum-pinned official release binary.
  (packages->manifest
   (list (load (string-append (dirname (current-filename))
                              "/agda-release.scm"))))))
