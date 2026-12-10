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
