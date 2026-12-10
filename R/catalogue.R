# Public operations ---------------------------------------------------------

#' Read ROS catalogue lookup definitions
#' @param configuration_path Path to catalogue lookup definitions. Defaults to the bundled configuration.
#' @param sources_path Optional path to source settings keyed by catalogue name.
#'   Relative source paths resolve from that file.
#' @param prompt Request missing passwords through a secure prompt? Defaults to FALSE.
#' @return Checked catalogue definitions with the configured sources.
#' @importFrom askpass askpass
#' @export
read_ros_catalogues_configuration <- function(
    configuration_path = system.file("catalogues-configuration.yaml", package = "ros.form.model", mustWork = TRUE),
    sources_path = NULL, prompt = FALSE) {
  form.model::read_catalogues_configuration(configuration_path, sources_path = sources_path, prompt = prompt)
}

#' Resolve a ROS model's named reference lookups
#' @param model A ROS form model with named reference bindings.
#' @param configuration Catalogue definitions, or NULL for the bundled configuration.
#' @return A resolved form model retaining frozen lookup settings.
#' @export
resolve_ros_lookups <- function(model, configuration = NULL) {
  if (is.null(configuration) && is.null(attr(model, "reference_lookups", exact = TRUE)))
    configuration <- read_ros_catalogues_configuration()
  form.model::resolve_form_catalogue_lookups(model, configuration)
}

#' Prepare catalogue lookups for a ROS form
#' @param gear Fishing gear, one of [ROS_AVAILABLE_GEARS].
#' @param form_version ROS form model version, one of [ROS_AVAILABLE_FORM_VERSIONS].
#' @param sources_path Path to `catalogues-sources.yaml`. Defaults to the
#'   sources shipped with this package.
#' @return A list with the resolved form in `model` and the prepared lookups in
#'   `references`, as returned by [form.model::prepare_form_catalogue_lookups()].
#' @details The required catalogue tables are loaded and verified before the
#'   lookups are prepared. R prompts for the private registry password if needed.
#' @seealso [form.model::write_catalogues()]
#' @export
prepare_ros_catalogue_lookups <- function(gear, form_version,
    sources_path = system.file("catalogues-sources.yaml", package = "ros.form.model", mustWork = TRUE)) {
  model <- load_ros_form_model(gear = gear, form_version = form_version)
  configuration <- read_ros_catalogues_configuration(sources_path = sources_path, prompt = TRUE)
  form.model::prepare_form_catalogue_lookups(model, configuration)
}

ROS_CODE_LIST_MANIFEST_BASENAME <- "ros-catalogue"

#' Read the ROS code-list manifest
#'
#' @param url Local directory or HTTP(S) base URL containing the ROS catalogue.
#' @return A data frame of catalogue entries with publication metadata.
#' @details Reads and verifies `ros-catalogue.yaml` and `ros-catalogue.csv`.
#'   This function requires form.model 0.12.0. The code-list data files are
#'   retrieved separately.
#' @export
read_ros_code_list_manifest <- function(url) {
  if (utils::packageVersion("form.model") < "0.12.0") {
    stop("Reading the ROS code-list manifest requires form.model 0.12.0 or later.", call. = FALSE)
  }
  source <- form.model::create_catalogue_source(url, manifest_basename = ROS_CODE_LIST_MANIFEST_BASENAME)
  form.model::read_catalogue_manifest(source)
}

write_ros_code_list_manifest <- function(inventory, aliases, publication_directory) {
  if (utils::packageVersion("form.model") < "0.12.0") {
    stop("Writing the ROS code-list manifest requires form.model 0.12.0 or later.", call. = FALSE)
  }
  alias_columns <- c("table", "column", "alias", "canonical")
  if (!is.data.frame(aliases) || !setequal(names(aliases), alias_columns)) {
    stop("Supply aliases with columns: ", paste(alias_columns, collapse = ", "), call. = FALSE)
  }
  alias_filename <- paste0(ROS_CODE_LIST_MANIFEST_BASENAME, "-aliases.csv")
  alias_path <- file.path(publication_directory, alias_filename)
  inventory <- rbind(inventory, data.frame(
    domain = "catalogue", id = "_aliases_", csv_path = alias_filename,
    version = "", updated_at = ""
  ))

  stage <- file.path(publication_directory, ".write-ros-code-list-manifest")
  if (!dir.create(stage, showWarnings = FALSE)) {
    stop("Cannot stage the ROS catalogue in ", stage, call. = FALSE)
  }
  on.exit(unlink(stage, recursive = TRUE), add = TRUE)
  tables_path <- tempfile(".ros-tables-", tmpdir = publication_directory, fileext = ".csv")
  on.exit(unlink(tables_path), add = TRUE)
  utils::write.csv(inventory, tables_path, row.names = FALSE, fileEncoding = "UTF-8")
  previous <- if (file.exists(alias_path)) readBin(alias_path, "raw", file.size(alias_path))
  tryCatch({
    utils::write.csv(aliases, alias_path, row.names = FALSE, fileEncoding = "UTF-8")
    form.model::create_catalogue(tables_path, manifest_basename = ROS_CODE_LIST_MANIFEST_BASENAME)
  }, error = function(error) {
    if (is.null(previous)) unlink(alias_path) else writeBin(previous, alias_path)
    stop(error)
  })
}

read_ros_catalogue_inventory <- function(catalogue, publication_directory, ids) {
  catalogue <- as.data.frame(catalogue)
  missing <- setdiff(ids, catalogue$id)
  if (length(missing)) {
    stop("Missing code-list metadata for: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  selected <- catalogue[match(ids, catalogue$id), ]
  if (anyNA(selected$version) || anyNA(selected$updated_at)) {
    stop("The ROS code lists require a version and update date.", call. = FALSE)
  }

  find_csv <- function(domain, name) {
    folder <- file.path("domain", domain, "codelists")
    directory <- file.path(publication_directory, folder)
    filename <- paste0(name, ".csv")
    entries <- list.files(directory)
    matches <- entries[tolower(entries) == tolower(filename)]
    matches <- matches[!dir.exists(file.path(directory, matches))]
    if (length(matches) != 1L) {
      stop("Expected one exported CSV for ", file.path(folder, filename),
           "; found ", length(matches), ".", call. = FALSE)
    }
    file.path(folder, matches)
  }
  paths <- mapply(find_csv, selected$domain, selected$cl_name, USE.NAMES = FALSE)
  if (anyDuplicated(paths)) stop("Multiple code lists use the same publication path.", call. = FALSE)

  data.frame(
    domain = selected$domain, id = selected$id, csv_path = paths,
    version = as.character(selected$version), updated_at = as.character(selected$updated_at)
  )
}

#' Build the ROS code-list catalogue from exported CSVs
#'
#' @param catalogue Data frame of publication metadata with columns `id`,
#'   `domain`, `cl_name`, `version` and `updated_at`.
#' @param aliases Data frame with columns `table`, `column`, `alias` and
#'   `canonical`. Only aliases for the required ROS lists are published.
#' @param publication_directory Existing directory containing the exported CSVs.
#' @details Selects the code lists used by all supported ROS forms and finds
#'   each exported CSV under `domain/<domain>/codelists/`, preserving its name.
#'   Writes `ros-catalogue-aliases.csv`, `ros-catalogue.csv` and
#'   `ros-catalogue.yaml` in the publication directory. Requires form.model
#'   0.12.0 or later.
#' @return The publication directory, invisibly.
#' @seealso [read_ros_code_list_manifest()]
#' @export
write_ros_catalogue <- function(catalogue, aliases, publication_directory) {
  ids <- get_ros_catalogue_table_ids()$code_lists
  inventory <- read_ros_catalogue_inventory(catalogue, publication_directory, ids)
  ros_aliases <- aliases[aliases$table %in% ids, , drop = FALSE]
  write_ros_code_list_manifest(inventory, ros_aliases, publication_directory)
}

#' List the catalogue tables required by ROS form models
#'
#' @inheritParams load_ros_catalogues
#' @return A named list of sorted, unique table IDs grouped by catalogue.
#'   Each catalogue's IDs are returned as a character vector.
#' @details The IDs come from the model's field bindings. The call reads
#'   the model definitions and needs no access to the catalogue data.
#' @examples
#' get_ros_catalogue_table_ids()$code_lists
#' @export
get_ros_catalogue_table_ids <- function(models = NULL) {
  models <- select_ros_catalogue_models(models)
  tables <- lapply(models, form.model::get_form_catalogue_table_ids)
  catalogues <- sort(unique(unlist(lapply(tables, names), use.names = FALSE)), method = "radix")
  stats::setNames(lapply(catalogues, function(catalogue) {
    ids <- unlist(lapply(tables, `[[`, catalogue), use.names = FALSE)
    sort(unique(ids), method = "radix")
  }), catalogues)
}

#' Load searchable records from the ROS catalogues
#' @inheritParams prepare_ros_catalogue_lookups
#' @param models Optional list of models from [load_ros_form_model()]. By default,
#'   use every gear and version included in this package.
#' @return A named list of lookup indexes with table and alias provenance for search and validation.
#' @details Shared tables are retrieved once per call using the configured cache.
#' @export
load_ros_catalogues <- function(models = NULL,
    sources_path = system.file("catalogues-sources.yaml", package = "ros.form.model", mustWork = TRUE)) {
  models <- select_ros_catalogue_models(models)
  configuration <- read_ros_catalogues_configuration(sources_path = sources_path, prompt = TRUE)
  form.model::prepare_form_catalogues(models, configuration)
}

#' Find records using a prepared catalogue lookup
#' @param catalogues Result of [prepare_ros_catalogue_lookups()] or
#'   [form.model::prepare_form_catalogue_lookups()], or a named list of
#'   prepared lookups from [load_ros_catalogues()].
#' @param lookup_key Full lookup key in the form `catalogue/table/column`.
#' @param value One nonempty text value to find.
#' @return A data frame with all matching records. If no records match, the
#'   data frame has zero rows.
#' @export
find_catalogue_records <- function(catalogues, lookup_key, value) {
  form.model::find_catalogue_records(catalogues, lookup_key, value)
}

# Internal helpers ----------------------------------------------------------

select_ros_catalogue_models <- function(models) {
  if (is.null(models)) {
    selections <- expand.grid(gear = ROS_AVAILABLE_GEARS, form_version = ROS_AVAILABLE_FORM_VERSIONS,
      stringsAsFactors = FALSE)
    models <- Map(load_ros_form_model, selections$gear, selections$form_version)
  }
  require_form_model_list(models)
}

#' Check explicitly selected form models
#' @param models Nonempty list of form models.
#' @return The checked list.
#' @keywords internal
require_form_model_list <- function(models) {
  if (!is.list(models) || !length(models) || inherits(models, "form_model") ||
      any(!vapply(models, inherits, logical(1), "form_model")))
    stop("models must be a nonempty list of form models", call. = FALSE)
  models
}
