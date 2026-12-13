test_that("the inventory preserves the exported CSV name and selects requested IDs", {
  directory <- tempfile()
  folder <- file.path(directory, "domain", "biology", "codelists")
  dir.create(folder, recursive = TRUE)
  on.exit(unlink(directory, recursive = TRUE))
  writeLines("code", file.path(folder, "ALL_SPECIES.csv"))
  catalogue <- data.frame(id = c("species", "other"), domain = "biology",
                          cl_name = c("all_species", "other"), version = "1",
                          updated_at = "2026-06-18")
  inventory <- read_ros_catalogue_inventory(catalogue, directory, "species")
  expect_identical(inventory$id, "species")
  expect_identical(inventory$csv_path, "domain/biology/codelists/ALL_SPECIES.csv")
  expect_error(read_ros_catalogue_inventory(catalogue, directory, "other"), "found 0")
})

test_that("the ROS writer registers aliases and preserves them on a failed update", {
  directory <- tempfile()
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE))
  inventory <- data.frame(domain = "survey", id = "stations", csv_path = "stations.csv",
                          version = "1", updated_at = "")
  writeLines(c("code", "001"), file.path(directory, "stations.csv"))
  aliases <- data.frame(table = "stations", column = "code", alias = "A", canonical = "001")
  write_ros_code_list_manifest(inventory, aliases, directory)
  manifest <- read_ros_code_list_manifest(directory)
  expect_setequal(manifest$id, c("stations", "_aliases_"))
  alias_entry <- manifest[manifest$id == "_aliases_", ]
  expect_identical(alias_entry$csv_path, "ros-catalogue-aliases.csv")
  alias_path <- file.path(directory, alias_entry$csv_path)
  expect_equal(utils::read.csv(alias_path, colClasses = "character"), aliases)
  previous <- form.model::compute_file_sha256(alias_path)
  expect_identical(alias_entry$sha256, previous)
  inventory$csv_path <- "missing.csv"
  expect_error(write_ros_code_list_manifest(inventory, aliases[0, ], directory))
  expect_identical(form.model::compute_file_sha256(alias_path), previous)
  expect_identical(read_ros_code_list_manifest(directory), manifest)
})

test_that("the ROS manifest reader selects the named manifest and verifies it", {
  directory <- tempfile("ros-manifest-")
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE))
  inventory <- file.path(directory, "tables.csv")
  writeLines(c("code", "001"), file.path(directory, "stations.csv"))
  header <- "domain,id,csv_path,version,updated_at"
  writeLines(c(header, "survey,default,stations.csv,1,"), inventory)
  form.model::create_catalogue(inventory)
  writeLines(c(header, "survey,ros,stations.csv,2,"), inventory)
  form.model::create_catalogue(inventory, manifest_basename = "ros-catalogue")

  manifest <- read_ros_code_list_manifest(directory)
  expect_identical(manifest$id, "ros")
  expect_identical(manifest$version, "2")
  expect_identical(attr(manifest, "publication")$sha256,
    form.model::compute_file_sha256(file.path(directory, "ros-catalogue.csv")))
})

test_that("catalogue table IDs cover all supported models or the selected models", {
  all_tables <- get_ros_catalogue_table_ids()
  expect_named(all_tables, c("code_lists", "registries"))
  expect_length(all_tables$code_lists, 56L)
  expect_identical(all_tables$code_lists, sort(unique(all_tables$code_lists), method = "radix"))
  expect_identical(intersect(all_tables$code_lists, "refs_biology.all_species"),
    "refs_biology.all_species")

  model <- load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_0_0)
  expected <- lapply(form.model::get_form_catalogue_table_ids(model), unlist, use.names = FALSE)
  expect_identical(get_ros_catalogue_table_ids(list(model, model)), expected)
  expect_error(get_ros_catalogue_table_ids(list()), "models must be a nonempty list", fixed = TRUE)
})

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
    "https://data.iotc.org/reference/latest/")
  expect_identical(settings$catalogues$registries$source$url,
    "https://data.iotc.org/ros/registries/")
  expect_identical(settings$catalogues$code_lists$source$manifest_basename, "ros-catalogue")
  expect_identical(settings$catalogues$code_lists$source$cache,
    path.expand("~/.cache/ros.form.model/iotc/code_lists"))
  expect_identical(settings$catalogues$registries$source$cache,
    path.expand("~/.cache/ros.form.model/iotc/registries"))

  alternative <- read_ros_catalogues_configuration(
    sources_path = file.path(dirname(path), "catalogues-sources-ultreiaio.yaml"))
  expect_identical(alternative$catalogues$code_lists$source$url,
    "https://ros.ultreia.io/references/code_lists/")
  expect_identical(alternative$catalogues$registries$source$url,
    "https://ros.ultreia.io/references/registries/")
  expect_identical(alternative$catalogues$code_lists$source$manifest_basename, "ros-catalogue")
  expect_identical(alternative$catalogues$code_lists$source$cache,
    path.expand("~/.cache/ros.form.model/ultreiaio/code_lists"))
  expect_identical(alternative$catalogues$registries$source$cache,
    path.expand("~/.cache/ros.form.model/ultreiaio/registries"))
  expect_identical(alternative$catalogues$registries$source$headers,
    settings$catalogues$registries$source$headers)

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
  species <- prepared$references[["code_lists/refs_biology.all_species/code"]]
  expect_identical(form.model::find_matching_row_indices(species, "YFT"), list(1L))

  catalogues <- load_ros_catalogues(sources_path = sources_path)
  expect_setequal(names(catalogues), unique(names(all_specs)))
  key <- "code_lists/refs_biology.all_species/code"
  expect_identical(find_catalogue_records(catalogues, key, "yft")$code, "YFT")

  expect_setequal(names(attr(catalogues, "provenance")), names(catalogues))
  expect_identical(attr(catalogues, "provenance")[[key]]$sha256, catalogues[[key]]$version)

  path <- file.path(workspace, "catalogues.rds")
  form.model::write_catalogues(catalogues, path)
  restored <- readRDS(path)
  expect_setequal(names(restored), names(catalogues))
  expect_identical(find_catalogue_records(restored, key, "yft"), find_catalogue_records(catalogues, key, "yft"))

  subset <- load_ros_catalogues(list(load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0)),
    sources_path = sources_path)
  expect_setequal(names(subset), names(specs))
})

test_that("catalogue searches return records using the requested lookup", {
  species_key <- "code_lists/refs_biology.all_species/code"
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
