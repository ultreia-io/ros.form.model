# Public operations ---------------------------------------------------------

#' Read one versioned ROS form
#'
#' @param gear Fishing gear, one of [ROS_AVAILABLE_GEARS].
#' @param form_version ROS form model version, one of [ROS_AVAILABLE_FORM_VERSIONS].
#' @return A validated `form_model` object from `form.model::read_form_model()`.
#' @details Resources use `<gear>-form.yaml` in an explicit version directory.
#'   No latest-version fallback, file search, database, or network is used.
#'
#'   Workbook forms consume matrices or data frames that retain physical
#'   worksheet positions. Data starts after each declared header; META uses fixed coordinates.
#'
#'   Use `form.model::get_form_fields()` and `form.model::get_form_sheets()` to inspect
#'   the declarations.
#' @seealso [form.model documentation](https://ultreia-io.github.io/form.model/)
#' @examples
#' # Load the selected form model.
#' form_model_definition <- load_ros_form_model(
#'   gear = ROS_GEAR_LL,
#'   form_version = ROS_FORM_VERSION_3_3_0
#' )
#' # Inspect its identity and version.
#' form.model::get_form_metadata(form_model_definition)
#' # List its sheets in definition order.
#' names(form.model::get_form_sheets(form_model_definition))
#' @export
load_ros_form_model <- function(gear, form_version) {
  if (missing(form_version)) stop("Supply an explicit ROS data-model version", call. = FALSE)
  if (!is.character(gear) || length(gear) != 1L || is.na(gear) || !gear %in% ROS_AVAILABLE_GEARS) {
    stop("Unknown ROS fishing gear; choose one of: ", paste(ROS_AVAILABLE_GEARS, collapse = ", "), ".",
         call. = FALSE)
  }
  if (!is.character(form_version) || length(form_version) != 1L || is.na(form_version) || !form_version %in% ROS_AVAILABLE_FORM_VERSIONS) {
    stop("Unsupported ROS data-model version; available versions: ", paste(ROS_AVAILABLE_FORM_VERSIONS, collapse = ", "), ".",
         call. = FALSE)
  }
  path <- system.file("models", form_version, paste0(gear, "-form.yaml"),
                      package = "ros.form.model", mustWork = TRUE)
  form.model::read_form_model(path)
}
