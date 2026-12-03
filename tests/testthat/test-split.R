write_ros_split_fixture <- function(path, model, identity = list(), records = list(), omit_sheet = NULL) {
  sheets <- form.model::get_form_sheets(model)
  workbook <- openxlsx::createWorkbook()
  for (sheet in setdiff(names(sheets), omit_sheet)) {
    openxlsx::addWorksheet(workbook, sheet)
    definition <- sheets[[sheet]]
    if (definition$layout$kind == "table") {
      openxlsx::writeData(workbook, sheet, matrix(names(definition$fields), nrow = 1L),
        startRow = definition$layout$start_row - 1L, colNames = FALSE)
    }
    for (field in names(records[[sheet]])) {
      column <- match(field, names(definition$fields))
      openxlsx::writeData(workbook, sheet, records[[sheet]][[field]],
        startCol = column, startRow = definition$layout$start_row, colNames = FALSE)
    }
  }

  meta <- sheets$META$fields
  for (name in intersect(c("form_identifier", "form_revision"), names(meta))) {
    field <- meta[[name]]
    address <- field$location
    value <- if (name %in% names(identity)) identity[[name]] else field$enum[[1L]]
    if (!is.null(value)) {
      openxlsx::writeData(workbook, "META", value,
        startCol = openxlsx::convertFromExcelRef(sub("[0-9]+$", "", address)),
        startRow = as.integer(sub("^[A-Z]+", "", address)), colNames = FALSE)
    }
  }

  openxlsx::saveWorkbook(workbook, path)
  path
}

test_that("a ROS split writes one workbook per trip and retains its sets", {
  skip_if_not_installed("openxlsx")
  workspace <- tempfile("ros-split-")
  dir.create(workspace)
  on.exit(unlink(workspace, recursive = TRUE))
  model <- load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0)
  source <- write_ros_split_fixture(file.path(workspace, "submitted.xlsx"), model, records = list(
    "O-INFO" = list(observed_trip_id = c("trip-1", "trip-2")),
    "E-SET" = list(observed_trip_id = c("trip-1", "trip-1", "trip-2"), set_id = c("01", "02", "01"))
  ))
  template <- write_ros_split_fixture(file.path(workspace, "blank.xlsx"), model)
  directory <- file.path(workspace, "split-trips")

  result <- split_ros_workbook_by_trip(
    source_path = source,
    gear = ROS_GEAR_LL,
    form_version = ROS_FORM_VERSION_4_2_0,
    template_path = template,
    output_directory = directory
  )
  expect_identical(result$key.observed_trip_id, c("trip-1", "trip-2"))
  expect_identical(basename(result$file), c("submitted_trip-1.xlsx", "submitted_trip-2.xlsx"))
  expect_true(all(file.exists(result$file)))

  start_row <- form.model::get_form_sheets(model)[["E-SET"]]$layout$start_row
  for (i in seq_along(result$file)) {
    rows <- readxl::read_xlsx(result$file[[i]], sheet = "E-SET",
      skip = start_row - 1L, col_names = FALSE, col_types = "text", .name_repair = "minimal")
    expect_identical(rows[[1L]], rep(result$key.observed_trip_id[[i]], c(2L, 1L)[[i]]))
    expect_identical(rows[[2L]], list(c("01", "02"), "01")[[i]])
  }
})

test_that("incompatible templates are rejected before publishing any files", {
  skip_if_not_installed("openxlsx")
  workspace <- tempfile("ros-split-")
  dir.create(workspace)
  on.exit(unlink(workspace, recursive = TRUE))
  model <- load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0)
  source <- write_ros_split_fixture(file.path(workspace, "submitted.xlsx"), model, records = list(
    "O-INFO" = list(observed_trip_id = "trip-1")
  ))
  directory <- file.path(workspace, "split-trips")

  cases <- list(
    list(identity = list(form_identifier = "ROS-PS"), error = "Template workbook META!D4"),
    list(identity = list(form_revision = "4.1.0"), error = "Template workbook META!G4"),
    list(identity = list(form_revision = NULL), error = "Template workbook META!G4"),
    list(omit_sheet = "E-SET", error = "Template workbook is missing required worksheets: E-SET"),
    list(records = list("O-INFO" = list(observed_trip_id = "existing-trip")),
      error = "Template data region is not empty in O-INFO")
  )
  for (i in seq_along(cases)) {
    case <- cases[[i]]
    template <- do.call(write_ros_split_fixture, c(
      list(path = file.path(workspace, paste0("template-", i, ".xlsx")), model = model),
      case[setdiff(names(case), "error")]
    ))
    expect_error(split_ros_workbook_by_trip(source, ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0,
      template, directory), case$error, fixed = TRUE)
    expect_false(dir.exists(directory))
  }
})

test_that("an unreadable source workbook is rejected before creating the output directory", {
  workspace <- tempfile("ros-split-")
  dir.create(workspace)
  on.exit(unlink(workspace, recursive = TRUE))
  source <- file.path(workspace, "submitted.xlsx")
  writeLines("This file is not an Excel workbook.", source)
  output <- file.path(workspace, "split-trips")

  expect_error(split_ros_workbook_by_trip(
    source_path = source,
    gear = ROS_GEAR_LL,
    form_version = ROS_FORM_VERSION_4_2_0,
    template_path = file.path(workspace, "blank.xlsx"),
    output_directory = output
  ), "Source workbook cannot be opened:", fixed = TRUE)
  expect_false(dir.exists(output))
})
