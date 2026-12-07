## Check results

`R CMD check --as-cran`: 0 errors, 1 warning, 0 notes.

* Local computer — Linux Mint 22.3, R 4.6.2.
* GitHub Actions — Ubuntu, R 4.6.2.
* GitHub Actions — Ubuntu, R-devel (2026-12-05, r91033).
* GitHub Actions — macOS, R 4.6.2.
* GitHub Actions — Windows, R 4.6.2 (UCRT).

The CRAN incoming warning flags the required GitHub dependency `form.tools`, the `Remotes` field and the missing prebuilt vignette index.

## First submission

The package provides versioned IOTC Regional Observer Scheme form definitions for longline and purse-seine workbooks.
