test_that("every advertised form and version loads its matching definition", {
  for (form_name in ROS_AVAILABLE_GEARS) {
    for (form_version in ROS_AVAILABLE_FORM_VERSIONS) {
      form_definition <- load_ros_form_model(gear = form_name, form_version = form_version)
      form_identity <- form.model::get_form_metadata(form_definition)$form
      expect_s3_class(form_definition, "form_model")
      expect_identical(form_identity$id, form_name)
      expect_identical(form_identity$version, form_version)
    }
  }
})

test_that("packaged definitions match the advertised form and version combinations", {
  model_directory <- system.file("models", package = "ros.form.model")
  packaged_definitions <- list.files(model_directory, pattern = "-form[.]yaml$", recursive = TRUE)
  expected_definitions <- unlist(lapply(ROS_AVAILABLE_FORM_VERSIONS, function(form_version) {
    paste0(form_version, "/", ROS_AVAILABLE_GEARS, "-form.yaml")
  }))
  expect_setequal(packaged_definitions, expected_definitions)
})

test_that("an explicit supported form and version are required", {
  expect_error(load_ros_form_model(ROS_GEAR_LL), "explicit ROS data-model version")
  for (form_name in list("unknown", NA_character_, character(), c("ll", "ps"), 1)) {
    expect_error(load_ros_form_model(form_name, ROS_FORM_VERSION_4_2_0), "Unknown ROS fishing gear")
  }
  for (form_version in list("0.0.0", NA_character_, character(), c("3.3.0", "4.2.0"), 1)) {
    expect_error(load_ros_form_model(ROS_GEAR_LL, form_version), "Unsupported ROS data-model version")
  }
})

test_that("catalogue preparation rejects unsupported gear and form versions before reading sources", {
  sources_path <- tempfile(fileext = ".yaml")
  expect_error(prepare_ros_catalogue_lookups(gear = "unknown",
    form_version = ROS_FORM_VERSION_4_2_0, sources_path = sources_path), "Unknown ROS fishing gear")
  expect_error(prepare_ros_catalogue_lookups(gear = ROS_GEAR_LL,
    form_version = "0.0.0", sources_path = sources_path), "Unsupported ROS data-model version")
})
