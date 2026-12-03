# Require the package root before preparing generated website assets.
if (!dir.exists("inst/models") || !file.exists("LICENSE"))
  stop("Run Rscript tools/prepare-site-assets.R from the package root.", call. = FALSE)

# Replace generated assets so removed form models cannot remain in the site input.
website_assets <- "pkgdown/assets"
unlink(website_assets, recursive = TRUE)
dir.create(website_assets, recursive = TRUE, showWarnings = FALSE)

# Copy form models, catalogue settings and the licence unchanged.
website_downloads <- c("inst/models", "inst/catalogues-configuration.yaml",
  "inst/catalogues-sources.yaml", "LICENSE")
if (!all(file.copy(website_downloads, website_assets, recursive = TRUE)))
  stop("Could not prepare website downloads.", call. = FALSE)
