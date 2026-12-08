test_that("bundled lookups resolve all supported form models", {
  configuration <- read_ros_catalogues_configuration()
  expect_null(configuration$catalogues$code_lists$source)
  expect_s3_class(configuration, "catalogue_configuration")
  expect_named(configuration$catalogues, c("code_lists", "registries"))
  for (version in ROS_AVAILABLE_FORM_VERSIONS) {
    for (gear in ROS_AVAILABLE_GEARS) {
      definition <- load_ros_form_model(gear, version)
      resolved <- resolve_ros_lookups(definition, configuration)
      expect_null(attr(definition, "reference_lookups"))
      expect_gt(length(attr(resolved, "reference_lookups")), 0L)
      expect_identical(resolve_ros_lookups(resolved), resolved)
    }
  }
})

test_that("frozen settings round-trip through the public configuration reader", {
  model <- resolve_ros_lookups(load_ros_form_model("ll", "4.2.0"))
  settings <- attr(model, "reference_lookups")
  directory <- tempfile()
  dir.create(directory)
  dir.create(file.path(directory, "code_lists"))
  dir.create(file.path(directory, "registries"))
  on.exit(unlink(directory, recursive = TRUE))
  paths <- form.model::write_catalogues_snapshot_configuration(read_ros_catalogues_configuration(), directory)
  configuration <- form.model::read_catalogues_snapshot_configuration(directory)
  restored <- resolve_ros_lookups(load_ros_form_model("ll", "4.2.0"), configuration)
  expect_identical(attr(restored, "reference_lookups"), settings)
  expect_false(any(grepl("password|Authorization", unlist(lapply(paths, readLines), use.names = FALSE))))
})

test_that("a sources file changes catalogue locations while retaining packaged lookups", {
  directory <- tempfile("ros-catalogue-sources-")
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE))
  dir.create(file.path(directory, "registries"))
  file <- file.path(directory, "catalogues-sources.yaml")
  writeLines(c('schema_version: "1.0.0"', 'catalogues:',
    '  registries: {url: registries, cache: registry-cache}'), file)

  defaults <- read_ros_catalogues_configuration()
  configuration_path <- system.file("catalogues-configuration.yaml",
    package = "ros.form.model", mustWork = TRUE)
  configured <- read_ros_catalogues_configuration(configuration_path = configuration_path, sources_path = file)
  expect_identical(configured$catalogues$code_lists, defaults$catalogues$code_lists)
  expect_identical(configured$catalogues$registries$tables, defaults$catalogues$registries$tables)
  expect_identical(configured$catalogues$registries$source$url,
    normalizePath(file.path(directory, "registries"), winslash = "/", mustWork = TRUE))
  expect_identical(configured$catalogues$registries$source$cache,
    file.path(normalizePath(directory, winslash = "/", mustWork = TRUE), "registry-cache"))

  model <- load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_0_0)
  expect_error(load_ros_catalogues(models = list(model), sources_path = file),
    "Missing catalogue source: code_lists", fixed = TRUE)
})

test_that("the package ships hosted catalogue source settings", {
  path <- system.file("catalogues-sources.yaml", package = "ros.form.model", mustWork = TRUE)
  expect_true(file.exists(file.path(dirname(path), "catalogues-configuration.yaml")))
  expect_false(dir.exists(file.path(dirname(path), "examples")))

  previous_password <- Sys.getenv("ROS_REGISTRY_PASSWORD", unset = NA_character_)
  on.exit(if (is.na(previous_password)) Sys.unsetenv("ROS_REGISTRY_PASSWORD")
    else Sys.setenv(ROS_REGISTRY_PASSWORD = previous_password), add = TRUE)
  Sys.setenv(ROS_REGISTRY_PASSWORD = "test-registry-password")
  settings <- read_ros_catalogues_configuration(sources_path = path)
  expect_named(settings$catalogues, c("code_lists", "registries"))
  expect_identical(settings$catalogues$code_lists$source$url,
    "https://ros.ultreia.io/references/code_lists/")
  expect_identical(settings$catalogues$registries$source$url,
    "https://ros.ultreia.io/references/registries/")
  expect_null(settings$catalogues$code_lists$source$headers)
  headers <- settings$catalogues$registries$source$headers
  expect_named(headers, "Authorization")
  expect_match(headers[["Authorization"]], "^Basic ")

  Sys.setenv(ROS_REGISTRY_PASSWORD = "another-test-registry-password")
  updated <- read_ros_catalogues_configuration(sources_path = path)
  expect_false(identical(updated$catalogues$registries$source$headers, headers))
})

test_that("preparing lookups selects a ROS model and uses the supplied sources", {
  workspace <- tempfile("ros-lookup-sources-")
  dir.create(workspace)
  on.exit(unlink(workspace, recursive = TRUE))
  model <- resolve_ros_lookups(load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0))
  specs <- attr(model, "reference_lookups")
  models <- select_ros_catalogue_models(NULL)
  all_specs <- do.call(c, unname(lapply(models, function(model) {
    attr(resolve_ros_lookups(model), "reference_lookups")
  })))
  groups <- split(all_specs, vapply(all_specs, `[[`, character(1), "catalogue"))

  for (group in names(groups)) {
    directory <- file.path(workspace, group)
    dir.create(directory)
    tables <- split(groups[[group]], vapply(groups[[group]], `[[`, character(1), "table"))
    ids <- names(tables)
    paths <- paste0(ids, ".csv")
    for (id in ids) {
      columns <- unique(vapply(tables[[id]], `[[`, character(1), "column"))
      record <- as.data.frame(setNames(rep(list("YFT"), length(columns)), columns))
      utils::write.csv(record, file.path(directory, paste0(id, ".csv")), row.names = FALSE)
    }
    manifest <- file.path(directory, "catalogue.csv")
    published_at <- "2026-01-01T00:00:00Z"
    utils::write.csv(data.frame(domain = group, id = ids, csv_path = paths,
      version = "1.0.0", updated_at = "2026-01-01", published_at = published_at,
      sha256 = vapply(file.path(directory, paths), form.model::compute_file_sha256, character(1))),
      manifest, row.names = FALSE)
    writeLines(c(
      sprintf('published_at: "%s"', published_at),
      sprintf('sha256: "%s"', form.model::compute_file_sha256(manifest))
    ), file.path(directory, "catalogue.yaml"))
  }
  sources_path <- file.path(workspace, "catalogues-sources.yaml")
  writeLines(c('schema_version: "1.0.0"', 'catalogues:',
    '  code_lists: {url: code_lists}', '  registries: {url: registries}'), sources_path)

  prepared <- prepare_ros_catalogue_lookups(gear = ROS_GEAR_LL,
    form_version = ROS_FORM_VERSION_4_2_0, sources_path = sources_path)
  expect_identical(attr(prepared$model, "reference_lookups"), specs)
  expect_setequal(names(prepared$references), names(specs))
  species <- prepared$references[["code_lists/refs_biology.species/code"]]
  expect_identical(form.model::find_matching_row_indices(species, "YFT"), list(1L))

  catalogues <- load_ros_catalogues(sources_path = sources_path)
  expect_setequal(names(catalogues), unique(names(all_specs)))
  key <- "code_lists/refs_biology.species/code"
  expect_identical(find_catalogue_records(catalogues, key, "yft")$code, "YFT")

  subset <- load_ros_catalogues(list(load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0)),
    sources_path = sources_path)
  expect_setequal(names(subset), names(specs))
})

test_that("catalogue searches return records using the requested lookup", {
  species_key <- "code_lists/refs_biology.species/code"
  observer_key <- "registries/ros_meta.observer/full_name"
  species <- data.frame(code = c("YFT", "BET"), label = c("Yellowfin tuna", "Bigeye tuna"))
  observers <- data.frame(full_name = c("Alex Marin", "Alex Marin"), id = c("A001", "A002"))
  lookups <- setNames(list(
    form.model::build_lookup_index(species, "code", ignore_case = TRUE),
    form.model::build_lookup_index(observers, "full_name", matching = "name", ignore_case = TRUE)
  ), c(species_key, observer_key))
  catalogues <- list(references = lookups)

  expect_identical(find_catalogue_records(catalogues, lookup_key = species_key, value = "yft"), species[1L, , drop = FALSE])
  expect_identical(find_catalogue_records(lookups, observer_key, "MARIN Alex"), observers)
  expect_identical(find_catalogue_records(catalogues, species_key, "unknown"), species[0L, , drop = FALSE])
  expect_error(find_catalogue_records(catalogues, "missing", "YFT"),
    "Unknown catalogue lookup: missing", fixed = TRUE)
})

test_that("catalogue searches reject inputs that do not contain prepared lookups", {
  expect_error(find_catalogue_records("not-a-lookup", "code_lists/stations/code", "001"),
    "catalogues must contain prepared lookups", fixed = TRUE)
})
