;; SPDX-License-Identifier: MPL-2.0
;; SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
;;
;; agda-release.scm — Agda 2.7.0.1 as the official static Linux release binary,
;; packaged for the pinned Guix shell (build/manifest.scm loads it).
;;
;; Owner ruling 2026-12-28: the checksum-pinned official Agda release binary is
;; the estate-wide provisioning route for every Agda proof lane. Packaging it
;; here keeps every prover inside the one pinned Guix shell (the golden path in
;; the repo deed), and Guix itself checks the download: an origin with a sha256
;; is a fixed-output download, so a tarball whose digest differs fails the build.
;;
;; The tarball's SHA-256 in hex is
;;   975b515a14877ab6bce5bfc641e16c4a3ee52ca5d7f846577dee80aa2145db8a
;; (the digest hyperpolymath/affinescript's agda-proofs CI job pins); below it is
;; in the nix-base32 form Guix reads (`guix hash`).
;;
;; The binary is static, so it needs no Guix inputs to run. Its built-in data
;; directory is the release builder's path, so the installed `agda` is a wrapper
;; that sets Agda_datadir to this package's own data/. The interfaces of Agda's
;; primitive modules (data/lib/prim/_build) are not in the tarball; the build
;; makes them once, as the release's own check_agda.sh does, so the read-only
;; store copy is complete.

(use-modules (guix packages)
             (guix download)
             (guix build-system copy)
             (guix gexp)
             ((guix licenses) #:prefix license:))

(define-public agda-release
  (package
    (name "agda-release")
    (version "2.7.0.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/agda/agda/releases/download/v"
                           version "/Agda-v" version "-linux.tar.xz"))
       (sha256
        (base32 "12nv8lhsm07fgmbldy6pllnfagjadkhl3imzwnybcyl72id52nwp"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan #~'(("bin/agda" "libexec/agda/")
                         ("data" "share/agda/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'wrap-and-precompile
            (lambda _
              (let* ((bin (string-append #$output "/bin"))
                     (real (string-append #$output "/libexec/agda/agda"))
                     (data (string-append #$output "/share/agda/data")))
                (mkdir-p bin)
                (symlink real (string-append bin "/agda"))
                (wrap-program (string-append bin "/agda")
                  `("Agda_datadir" = (,data)))
                ;; Interfaces of the primitive modules, once, at build time.
                (setenv "Agda_datadir" data)
                (for-each (lambda (f) (invoke real "-v0" f))
                          (find-files (string-append data "/lib/prim")
                                      "\\.agda$")))))
          (add-after 'wrap-and-precompile 'check-version
            (lambda _
              (invoke (string-append #$output "/bin/agda") "--version"))))))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/agda/agda")
    (synopsis "Agda 2.7.0.1, official static release binary")
    (description
     "The Agda proof assistant and dependently typed language, as the static
x86_64 Linux binary published with the upstream v2.7.0.1 release.")
    (license (license:non-copyleft "https://github.com/agda/agda/blob/master/LICENSE"))))

agda-release
