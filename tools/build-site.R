# Require the package root before preparing generated website assets.
if (!dir.exists("inst/models") || !file.exists("LICENSE"))
  stop("Run Rscript tools/build-site.R from the package root.", call. = FALSE)

# Replace generated assets so removed form models cannot remain in the site input.
website_assets <- "pkgdown/assets"
unlink(website_assets, recursive = TRUE)
dir.create(website_assets, recursive = TRUE, showWarnings = FALSE)

# Copy form models, catalogue settings and the licence unchanged.
website_downloads <- c("inst/models", "inst/catalogues-configuration.yaml",
  "inst/catalogues-sources.yaml", "LICENSE")
if (!all(file.copy(website_downloads, website_assets, recursive = TRUE)))
  stop("Could not prepare website downloads.", call. = FALSE)

site <- pkgdown::as_pkgdown()
local({
  # Let pkgdown render the shipped Markdown through its native home pages.
  pages <- list.files("inst/doc", pattern = "[.]md$", full.names = TRUE, recursive = TRUE)
  page_names <- basename(pages)
  indexes <- page_names == "index.md"
  page_names[indexes] <- paste0(basename(dirname(pages[indexes])), ".md")
  copies <- file.path(".github", page_names)
  if (anyDuplicated(copies) || any(file.exists(copies))) {
    stop("A Markdown page name is duplicated or already exists in .github.", call. = FALSE)
  }
  copied <- file.copy(pages, copies)
  on.exit(unlink(copies[copied]))
  if (!all(copied)) stop("Could not prepare the Markdown pages.", call. = FALSE)

  pkgdown::clean_site(site)
  pkgdown::build_site(site, new_process = FALSE, preview = FALSE,
    install = getOption("pkgdown.install", TRUE))

  # Point each source link at the installed document rather than its build copy.
  outputs <- file.path(site$dst_path, sub("[.]md$", ".html", page_names))
  for (i in seq_along(outputs)) {
    page <- readLines(outputs[[i]], warn = FALSE, encoding = "UTF-8")
    page <- gsub(copies[[i]], pages[[i]], page, fixed = TRUE)
    writeLines(page, outputs[[i]], useBytes = TRUE)
  }
})
