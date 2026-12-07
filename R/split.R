# Public operations ---------------------------------------------------------

#' Split a ROS workbook into one workbook per observed trip
#'
#' @param source_path Path to the source XLSX workbook containing the trips.
#' @inheritParams load_ros_form_model
#' @param template_path Path to a blank XLSX template for the selected ROS form.
#' @param output_directory New output directory. Its parent must exist.
#' @return A data frame with one row per trip, containing the output path,
#'   source row and trip key.
#' @details Both workbooks must contain the worksheets and META values expected
#'   by the selected model. The template's table data areas must be blank and
#'   both workbooks must use the same Excel date system. Related rows follow
#'   the trip through the form model's parent keys.
#' @seealso [form.tools::split_form_workbook()]
#' @export
split_ros_workbook_by_trip <- function(source_path, gear, form_version, template_path, output_directory) {
  model <- load_ros_form_model(gear = gear, form_version = form_version)
  sheets <- form.model::get_form_sheets(model)
  check_ros_split_workbook(source_path, sheets, "Source")
  check_ros_split_workbook(template_path, sheets, "Template")
  form.tools::split_form_workbook(path = source_path, model = model, root_sheet = "O-INFO",
    template = template_path, directory = output_directory)
}

# Internal helpers ----------------------------------------------------------

#' Check the required sheets and META values before a ROS split
#' @param path Workbook path.
#' @param sheets Sheet definitions for the chosen ROS model.
#' @param label Source or template label shown in errors.
#' @return Invisibly NULL.
#' @keywords internal
check_ros_split_workbook <- function(path, sheets, label) {
  form.model::require_nonempty_string(path, paste(label, "workbook path"))
  actual_sheets <- tryCatch(readxl::excel_sheets(path), error = function(error) {
    stop(label, " workbook cannot be opened: ", conditionMessage(error), call. = FALSE)
  })
  missing_sheets <- setdiff(names(sheets), actual_sheets)
  if (length(missing_sheets))
    stop(label, " workbook is missing required worksheets: ", paste(missing_sheets, collapse = ", "),
      call. = FALSE)

  identity_names <- c("form_identifier", "form_revision", "form_version", "data_model_version")
  identity_fields <- sheets$META$fields[intersect(identity_names, names(sheets$META$fields))]
  for (name in names(identity_fields)) {
    field <- identity_fields[[name]]
    address <- field$location
    expected <- as.character(unlist(field$enum, use.names = FALSE))
    cells <- readxl::read_xlsx(path, sheet = "META", range = paste(address, address, sep = ":"),
      col_names = FALSE, col_types = "text", .name_repair = "minimal")
    actual <- cells[[1L]][1L]
    if (is.na(actual) || !actual %in% expected) {
      shown <- if (is.na(actual) || !nzchar(actual)) "<blank>" else actual
      stop(label, " workbook META!", address, " (", name, ") must be ",
        paste(expected, collapse = " or "), "; found ", shown, ".", call. = FALSE)
    }
  }
  invisible(NULL)
}
