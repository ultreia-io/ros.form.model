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
#' @seealso [prepare_ros_catalogue_snapshot()]
#' @export
prepare_ros_catalogue_lookups <- function(gear, form_version,
    sources_path = system.file("catalogues-sources.yaml", package = "ros.form.model", mustWork = TRUE)) {
  model <- load_ros_form_model(gear = gear, form_version = form_version)
  configuration <- read_ros_catalogues_configuration(sources_path = sources_path, prompt = TRUE)
  form.model::prepare_form_catalogue_lookups(model, configuration)
}

#' Load searchable records from the ROS catalogues
#' @inheritParams prepare_ros_catalogue_lookups
#' @param models Optional list of models from [load_ros_form_model()]. By default,
#'   use every gear and version included in this package.
#' @return A named list of lookup indexes for [find_catalogue_records()].
#' @details Shared tables are retrieved once per call using the configured cache.
#' @export
load_ros_catalogues <- function(models = NULL,
    sources_path = system.file("catalogues-sources.yaml", package = "ros.form.model", mustWork = TRUE)) {
  models <- select_ros_catalogue_models(models)
  configuration <- read_ros_catalogues_configuration(sources_path = sources_path, prompt = TRUE)
  requirements <- lapply(models, form.model::get_form_catalogue_table_ids)
  groups <- unique(unlist(lapply(requirements, names), use.names = FALSE))
  tables <- list()
  for (group in groups) {
    ids <- unique(unlist(lapply(requirements, `[[`, group), use.names = FALSE))
    source <- configuration$catalogues[[group]]$source
    if (is.null(source)) stop("Missing catalogue source: ", group, call. = FALSE)
    tables[[group]] <- form.model::load_catalogue_tables(ids, source)
  }
  lookups <- list()
  for (model in models) {
    prepared <- form.model::prepare_form_catalogue_lookups(model, configuration, catalogues = tables)
    lookups[names(prepared$references)] <- prepared$references
  }
  lookups
}

# TODO: Move this function to form.model in a future release.
#' Find records using a prepared catalogue lookup
#' @param catalogues Result of [prepare_ros_catalogue_lookups()] or
#'   [form.model::prepare_form_catalogue_lookups()], or a named list of
#'   prepared lookups from [load_ros_catalogues()] or [read_ros_catalogue_snapshot()].
#' @param lookup_key Full lookup key in the form `catalogue/table/column`.
#' @param value One nonempty text value to find.
#' @return A data frame with all matching records. If no records match, the
#'   data frame has zero rows.
#' @export
find_catalogue_records <- function(catalogues, lookup_key, value) {
  form.model::require_nonempty_string(lookup_key, "lookup_key")
  form.model::require_nonempty_string(value, "value")
  if (!is.list(catalogues))
    stop("catalogues must contain prepared lookups.", call. = FALSE)
  lookups <- catalogues[["references"]]
  if (is.null(lookups)) lookups <- catalogues
  index <- lookups[[lookup_key]]
  if (is.null(index)) stop("Unknown catalogue lookup: ", lookup_key, call. = FALSE)
  rows <- form.model::find_matching_row_indices(index, value)[[1L]]
  index$data[rows, , drop = FALSE]
}

#' Prepare a verified ROS catalogue snapshot
#' @param directory New output directory for the catalogue snapshot.
#' @param code_lists,registries Catalogue sources to use when `sources_path`
#'   is omitted. See [form.model::create_catalogue_source()].
#' @param models Optional list of form models. Defaults to all gears and versions shipped with the package.
#' @param configuration Lookup settings for explicit catalogue sources. Defaults
#'   to the bundled settings.
#' @param sources_path Path to `catalogues-sources.yaml` for both catalogues.
#'   A missing registry password is requested through a secure prompt.
#'   Defaults to the packaged sources when no source or configuration is supplied.
#' @return The normalized snapshot directory path.
#' @details Required tables retain their original bytes and relative paths. Each local
#'   catalogue includes its checksums and only the aliases used by the selected
#'   lookups. Frozen configuration uses local sources and contains no credentials.
#'   The output is created after preparation succeeds and removed on write failure.
#' @export
prepare_ros_catalogue_snapshot <- function(directory, code_lists = NULL, registries = NULL, models = NULL,
    configuration = read_ros_catalogues_configuration(), sources_path = NULL) {
  form.model::require_nonempty_string(directory, "directory")
  if (file.exists(directory)) stop("Output already exists: ", directory, call. = FALSE)
  models <- select_ros_catalogue_models(models)
  if (is.null(sources_path) && is.null(code_lists) && is.null(registries) && missing(configuration))
    sources_path <- system.file("catalogues-sources.yaml", package = "ros.form.model", mustWork = TRUE)
  if (!is.null(sources_path)) {
    if (!is.null(code_lists) || !is.null(registries) || !missing(configuration))
      stop("Use sources_path or supply catalogue sources and configuration explicitly.", call. = FALSE)
    configuration <- read_ros_catalogues_configuration(sources_path = sources_path, prompt = TRUE)
  } else {
    configuration$catalogues$code_lists$source <- code_lists
    configuration$catalogues$registries$source <- registries
  }
  form.model::write_form_catalogue_snapshot(models, configuration, directory)
}

#' Load shared ROS catalogue snapshots
#' @param directory Snapshot folder containing the frozen catalogue settings and local tables.
#' @param models List of selected form models, independent of validation plans.
#' @return Named lookup_index objects for form.model::find_matching_row_indices(),
#'   with rows, values, lookup settings and aliases. The provenance attribute records
#'   saved table and alias file paths and their checksums.
#' @details Character codes and duplicate registry rows are preserved. Missing
#'   files, invalid checksums or missing lookup columns raise errors.
#'   Every load verifies the snapshot files using a temporary cache, removed on exit.
#' @export
read_ros_catalogue_snapshot <- function(directory, models) {
  directory <- normalizePath(directory, mustWork = TRUE)
  configuration <- form.model::read_catalogues_snapshot_configuration(directory)
  cache <- tempfile("ros-snapshot-")
  on.exit(unlink(cache, recursive = TRUE), add = TRUE)
  for (group in names(configuration$catalogues))
    configuration$catalogues[[group]]$source$cache <- cache
  models <- lapply(require_form_model_list(models), function(model) {
    if (!is.null(attr(model, "reference_lookups", exact = TRUE))) resolve_ros_lookups(model)
    else resolve_ros_lookups(model, configuration)
  })
  lookups <- list()
  for (model in models) {
    definitions <- attr(model, "reference_lookups", exact = TRUE)
    for (id in names(definitions)) {
      if (!is.null(lookups[[id]]) && !identical(lookups[[id]], definitions[[id]]))
        stop("Conflicting frozen lookup definitions: ", id, call. = FALSE)
      lookups[[id]] <- definitions[[id]]
    }
  }
  if (!is.null(configuration)) {
    for (id in names(lookups)) {
      spec <- lookups[[id]]
      saved <- configuration$catalogues[[spec$catalogue]]$tables[[spec$table]][[spec$name]]
      if (is.null(saved) || !identical(saved, spec[intersect(c("matching", "ignore_case"), names(spec))]))
        stop("Snapshot lookup differs from the prepared model: ", id, call. = FALSE)
    }
  }
  refs <- list(); provenance <- list(); manifests <- list()
  for (model in models) {
    definition <- form.model::as_form_model(form.model::form_definition(model))
    prepared <- form.model::prepare_form_catalogue_lookups(definition, configuration)
    refs[names(prepared$references)] <- prepared$references
    current <- attr(prepared$references, "provenance", exact = TRUE)
    for (id in names(current)) {
      lookup <- prepared$references[[id]]$lookup
      source <- configuration$catalogues[[lookup$catalogue]]$source
      if (is.null(manifests[[lookup$catalogue]])) {
        manifest <- form.model::read_catalogue_manifest(source, offline = TRUE)
        manifests[[lookup$catalogue]] <- stats::setNames(manifest$csv_path, manifest$id)
      }
      paths <- manifests[[lookup$catalogue]]
      current[[id]]$path <- file.path(source$url, paths[[lookup$table]])
      if (!is.null(current[[id]]$aliases))
        current[[id]]$aliases$path <- file.path(source$url, paths[["_aliases_"]])
    }
    provenance[names(current)] <- current
  }
  attr(refs, "reference_lookups") <- lookups
  attr(refs, "provenance") <- provenance
  refs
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
