test_that("verified snapshot rows and settings survive a round-trip", {
  survey <- system.file("examples", "survey", "catalogues", "target", package = "form.model", mustWork = TRUE)
  configuration <- form.model::read_catalogues_configuration(
    file.path(survey, "catalogues-configuration.yaml"),
    sources_path = file.path(survey, "catalogues-sources.yaml"))
  definition <- form.model::read_form_model("examples/survey/form-model.yaml", "form.model")
  directory <- tempfile()
  cache <- tempfile()
  on.exit(unlink(c(directory, cache), recursive = TRUE))
  for (catalogue in names(configuration$catalogues))
    configuration$catalogues[[catalogue]]$source$cache <- cache
  prepared <- form.model::prepare_form_catalogue_lookups(definition, configuration)
  result <- prepare_ros_catalogue_snapshot(directory,
    configuration$catalogues$code_lists$source,
    configuration$catalogues$registries$source,
    list(definition), configuration)
  expect_identical(result, normalizePath(directory))
  restored <- read_ros_catalogue_snapshot(directory, list(definition))
  expect_setequal(names(restored), names(prepared$references))
  for (id in names(restored)) {
    expect_identical(restored[[id]]$values, prepared$references[[id]]$values)
    expect_identical(restored[[id]]$data, prepared$references[[id]]$data)
    expect_identical(restored[[id]]$lookup, prepared$references[[id]]$lookup)
  }
  expect_error(prepare_ros_catalogue_snapshot(directory,
    configuration$catalogues$code_lists$source,
    configuration$catalogues$registries$source,
    list(definition), configuration), "already exists")
  unlink(file.path(directory, "registries", "contacts.csv"))
  expect_error(read_ros_catalogue_snapshot(directory, list(definition)), "Cannot read reference resource")
})

snapshot_alias_fixture <- function(select_observers = TRUE) {
  root <- tempfile("snapshot-aliases-")
  dir.create(root)
  source <- file.path(root, "source")
  dir.create(source)
  example <- system.file("examples", "survey", "catalogues", "target", package = "form.model")
  file.copy(list.files(example, full.names = TRUE), source, recursive = TRUE)
  configuration <- form.model::read_catalogues_configuration(
    file.path(source, "catalogues-configuration.yaml"),
    sources_path = file.path(source, "catalogues-sources.yaml"))
  registry_directory <- configuration$catalogues$registries$source$url
  alias_path <- file.path(registry_directory, "catalogue_aliases.csv")
  aliases <- utils::read.csv(alias_path, colClasses = "character")
  aliases <- rbind(aliases, data.frame(table = "contacts", column = "name",
    alias = "Former contact", canonical = "Alice Example"))
  utils::write.csv(aliases, alias_path, row.names = FALSE)
  catalogue_path <- file.path(registry_directory, "catalogue.csv")
  inventory <- utils::read.csv(catalogue_path, colClasses = "character")
  inventory$sha256[inventory$id == "_aliases_"] <- form.model::compute_file_sha256(alias_path)
  dir.create(file.path(registry_directory, "tables"))
  expect_true(all(file.rename(file.path(registry_directory, inventory$csv_path),
    file.path(registry_directory, "tables", inventory$csv_path))))
  inventory$csv_path <- paste0("tables/", inventory$csv_path)
  utils::write.csv(inventory, catalogue_path, row.names = FALSE)
  metadata_path <- file.path(registry_directory, "catalogue.yaml")
  writeLines(c(
    sprintf('published_at: "%s"', inventory$published_at[[1L]]),
    sprintf('sha256: "%s"', form.model::compute_file_sha256(catalogue_path))
  ), metadata_path)
  for (group in names(configuration$catalogues)) {
    configuration$catalogues[[group]]$source$cache <- file.path(root, "cache")
    configuration$catalogues[[group]]$source$headers <- c(Authorization = "private-test-token")
  }
  model <- form.model::read_form_model("examples/survey/form-model.yaml", "form.model")
  if (!select_observers) {
    definition <- form.model::form_definition(model)
    definition$sheets$Observations$fields$observer$reference <- NULL
    model <- form.model::as_form_model(definition)
  }
  directory <- prepare_ros_catalogue_snapshot(file.path(root, "snapshot"),
    configuration$catalogues$code_lists$source, configuration$catalogues$registries$source,
    list(model, model), configuration)
  list(root = root, source = source, directory = directory, model = model)
}

test_that("snapshot aliases work after source removal and snapshot relocation", {
  fixture <- snapshot_alias_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE))
  original <- read_ros_catalogue_snapshot(fixture$directory, list(fixture$model))
  unlink(c(fixture$source, file.path(fixture$root, "cache")), recursive = TRUE)
  relocated <- file.path(fixture$root, "relocated")
  expect_true(file.rename(fixture$directory, relocated))
  restored <- read_ros_catalogue_snapshot(relocated, list(fixture$model))
  for (id in names(restored)) {
    expect_s3_class(restored[[id]], "lookup_index")
    expect_identical(restored[[id]]$aliases, original[[id]]$aliases)
    expect_identical(restored[[id]]$alias_rows, original[[id]]$alias_rows)
  }
  station <- restored[["code_lists/stations/code"]]
  expect_identical(form.model::find_matching_row_indices(station, c("OLD-STATION", "old-station")),
    list(1L, integer()))
  contact <- restored[["registries/contacts/email"]]
  expect_identical(form.model::find_matching_row_indices(contact, "OLD-ALICE@EXAMPLE.ORG"), list(1L))
  provenance <- attr(restored, "provenance")
  contact_source <- provenance[["registries/contacts/email"]]
  relocated <- normalizePath(relocated, winslash = "/")
  expect_identical(contact_source$path, file.path(relocated, "registries", "tables", "contacts.csv"))
  expect_identical(contact_source$aliases$path,
    file.path(relocated, "registries", "tables", "catalogue_aliases.csv"))
  for (id in names(provenance)) {
    expect_true(file.exists(provenance[[id]]$path))
    expect_true(file.exists(provenance[[id]]$aliases$path))
    expect_identical(form.model::compute_file_sha256(provenance[[id]]$aliases$path),
      provenance[[id]]$aliases$sha256)
  }
  expect_false(any(grepl("Authorization|private-test-token|password",
    readLines(file.path(relocated, "catalogues-sources-snapshot.yaml")))))
  expect_false(dir.exists(file.path(relocated, ".cache")))
})

test_that("snapshots contain aliases only for selected lookups without duplicates", {
  fixture <- snapshot_alias_fixture(select_observers = FALSE)
  on.exit(unlink(fixture$root, recursive = TRUE))
  aliases <- utils::read.csv(file.path(fixture$directory, "code_lists", "catalogue_aliases.csv"),
    colClasses = "character")
  expect_identical(aliases$table, "stations")
  expect_identical(aliases$column, "code")
  expect_identical(aliases$alias, "OLD-STATION")
  expect_false(file.exists(file.path(fixture$directory, "code_lists", "observers.csv")))
  restored <- read_ros_catalogue_snapshot(fixture$directory, list(fixture$model))
  expect_false("code_lists/observers/code" %in% names(restored))
  expect_identical(restored[["code_lists/stations/code"]]$aliases, c("OLD-STATION" = "001"))
  contact_aliases <- utils::read.csv(
    file.path(fixture$directory, "registries", "tables", "catalogue_aliases.csv"), colClasses = "character")
  expect_identical(contact_aliases$column, "email")
  expect_identical(contact_aliases$alias, "old-alice@example.org")
})

test_that("changed or missing snapshot alias files cannot reuse previously verified data", {
  fixture <- snapshot_alias_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE))
  read_ros_catalogue_snapshot(fixture$directory, list(fixture$model))
  path <- file.path(fixture$directory, "code_lists", "catalogue_aliases.csv")
  aliases <- utils::read.csv(path, colClasses = "character")
  aliases$canonical[aliases$table == "stations"] <- "002"
  utils::write.csv(aliases, path, row.names = FALSE)
  expect_error(read_ros_catalogue_snapshot(fixture$directory, list(fixture$model)), "SHA-256 mismatch")
  unlink(path)
  expect_error(read_ros_catalogue_snapshot(fixture$directory, list(fixture$model)), "Cannot read reference resource")
})

test_that("snapshots preserve strict lookup policies instead of current defaults", {
  fixture <- snapshot_alias_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE))
  configuration <- form.model::read_catalogues_snapshot_configuration(fixture$directory)
  resolved <- resolve_ros_lookups(fixture$model, configuration)
  attr(resolved, "reference_lookups")[["code_lists/stations/code"]]$ignore_case <- TRUE
  expect_error(read_ros_catalogue_snapshot(fixture$directory, list(resolved)), "Snapshot lookup differs")
})

test_that("a sources YAML prepares one snapshot for the selected ROS model", {
  workspace <- tempfile("ros-snapshot-")
  dir.create(workspace)
  on.exit(unlink(workspace, recursive = TRUE))
  catalogue <- file.path(workspace, "code_lists")
  dir.create(catalogue)
  # Reuse a synthetic survey table under the ROS country catalogue ID.
  survey <- system.file("examples", "survey", "catalogues", "target", "code_lists",
    package = "form.model", mustWork = TRUE)
  table_id <- "refs_admin.countries"
  table_file <- paste0(table_id, ".csv")
  file.copy(file.path(survey, "stations.csv"), file.path(catalogue, table_file))
  inventory <- utils::read.csv(file.path(survey, "catalogue.csv"), colClasses = "character")
  inventory <- inventory[inventory$id == "stations", , drop = FALSE]
  inventory$id <- table_id
  inventory$csv_path <- table_file
  catalogue_path <- file.path(catalogue, "catalogue.csv")
  utils::write.csv(inventory, catalogue_path, row.names = FALSE)
  writeLines(c(
    sprintf('published_at: "%s"', inventory$published_at[[1L]]),
    sprintf('sha256: "%s"', form.model::compute_file_sha256(catalogue_path))
  ), file.path(catalogue, "catalogue.yaml"))

  model <- form.model::read_form_model("examples/survey/form-model.yaml", "form.model")
  definition <- form.model::form_definition(model)
  definition$sheets <- list(Observations = definition$sheets$Observations)
  definition$sheets$Observations$fields$station$reference$table <- table_id
  definition$sheets$Observations$fields$observer$reference <- NULL
  model <- form.model::as_form_model(definition)

  sources_path <- file.path(workspace, "catalogues-sources.yaml")
  writeLines(c('schema_version: "1.0.0"', 'catalogues:',
    '  code_lists: {url: code_lists}'), sources_path)
  directory <- file.path(workspace, "snapshot")
  expect_error(prepare_ros_catalogue_snapshot(directory, models = list(model),
    sources_path = sources_path, configuration = read_ros_catalogues_configuration()),
    "Use sources_path or supply catalogue sources")

  snapshot <- prepare_ros_catalogue_snapshot(directory, models = list(model), sources_path = sources_path)
  expect_identical(snapshot, normalizePath(directory, mustWork = TRUE))
  lookups <- read_ros_catalogue_snapshot(snapshot, list(model))
  expect_named(lookups, "code_lists/refs_admin.countries/code")
  expect_identical(form.model::find_matching_row_indices(lookups[[1L]], "001"), list(1L))
})

test_that("snapshot preparation requires a nonempty list of form models", {
  directory <- tempfile("snapshot-invalid-models-")
  on.exit(unlink(directory, recursive = TRUE))
  model <- load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0)

  for (models in list(list(), model, list(NULL))) {
    expect_error(prepare_ros_catalogue_snapshot(directory, models = models),
      "models must be a nonempty list of form models", fixed = TRUE)
  }
  expect_false(dir.exists(directory))
})

test_that("snapshot preparation rejects a resolved model with different lookup settings", {
  fixture <- snapshot_alias_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE))
  configuration <- form.model::read_catalogues_snapshot_configuration(fixture$directory)
  model <- resolve_ros_lookups(fixture$model, configuration)
  configuration$catalogues$code_lists$tables$stations$code$ignore_case <- TRUE
  output <- file.path(fixture$root, "incompatible-snapshot")

  expect_error(prepare_ros_catalogue_snapshot(output,
    code_lists = configuration$catalogues$code_lists$source,
    registries = configuration$catalogues$registries$source,
    models = list(model), configuration = configuration),
    "Model lookup settings differ from the snapshot configuration", fixed = TRUE)
  expect_false(dir.exists(output))
})

test_that("snapshot preparation and reading reject conflicting frozen lookups", {
  fixture <- snapshot_alias_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE))
  configuration <- form.model::read_catalogues_snapshot_configuration(fixture$directory)
  original <- resolve_ros_lookups(fixture$model, configuration)
  configuration$catalogues$code_lists$tables$stations$code$ignore_case <- TRUE
  conflicting <- resolve_ros_lookups(fixture$model, configuration)
  output <- file.path(fixture$root, "conflicting-snapshot")

  expect_error(prepare_ros_catalogue_snapshot(output, models = list(original, conflicting),
    configuration = configuration),
    "Conflicting frozen lookup: stations/code", fixed = TRUE)
  expect_false(dir.exists(output))
  expect_error(read_ros_catalogue_snapshot(fixture$directory, list(original, conflicting)),
    "Conflicting frozen lookup definitions: code_lists/stations/code", fixed = TRUE)
})

test_that("snapshot preparation rejects conflicting labels for one catalogue", {
  directory <- tempfile("snapshot-conflicting-labels-")
  on.exit(unlink(directory, recursive = TRUE))
  model <- load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0)
  configuration <- read_ros_catalogues_configuration()
  original <- resolve_ros_lookups(model, configuration)
  configuration$catalogues$code_lists$label <- "Alternative code lists"
  conflicting <- resolve_ros_lookups(model, configuration)

  expect_error(prepare_ros_catalogue_snapshot(directory, models = list(original, conflicting),
    configuration = configuration),
    "Conflicting catalogue label", fixed = TRUE)
  expect_false(dir.exists(directory))
})

test_that("snapshot preparation leaves a file blocking its output intact", {
  fixture <- snapshot_alias_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE))
  configuration <- form.model::read_catalogues_snapshot_configuration(fixture$directory)
  blocked <- file.path(fixture$root, "blocked")
  writeLines("keep this file", blocked)

  expect_error(prepare_ros_catalogue_snapshot(file.path(blocked, "snapshot"),
    code_lists = configuration$catalogues$code_lists$source,
    registries = configuration$catalogues$registries$source,
    models = list(fixture$model), configuration = configuration),
    "Cannot create snapshot directory:", fixed = TRUE)
  expect_identical(readLines(blocked), "keep this file")
})

test_that("snapshot preparation rejects frozen lookup names that differ from their columns", {
  configuration <- read_ros_catalogues_configuration()
  model <- resolve_ros_lookups(load_ros_form_model(ROS_GEAR_LL, ROS_FORM_VERSION_4_2_0),
    configuration)
  lookups <- attr(model, "reference_lookups")
  lookups[["code_lists/refs_admin.countries/code"]]$name <- "country_code"
  attr(model, "reference_lookups") <- lookups
  output <- tempfile("snapshot-invalid-lookup-")

  expect_error(prepare_ros_catalogue_snapshot(output, models = list(model), configuration = configuration),
    "Frozen lookup name must equal its column: refs_admin.countries/country_code", fixed = TRUE)
  expect_false(file.exists(output))
})

test_that("directory-only snapshots select all packaged models and the hosted sources", {
  survey <- system.file("examples/survey", package = "form.model", mustWork = TRUE)
  model <- form.model::read_form_model(file.path(survey, "form-model.yaml"))
  target <- file.path(survey, "catalogues", "target")
  selected <- character()
  directory <- tempfile()
  on.exit(unlink(directory, recursive = TRUE))
  snapshot <- with_mocked_bindings(
    prepare_ros_catalogue_snapshot(directory),
    load_ros_form_model = function(gear, form_version) {
      selected <<- c(selected, paste(gear, form_version))
      model
    },
    read_ros_catalogues_configuration = function(sources_path, prompt) {
      expect_identical(sources_path, system.file("catalogues-sources.yaml", package = "ros.form.model"))
      expect_true(prompt)
      form.model::read_catalogues_configuration(file.path(target, "catalogues-configuration.yaml"),
        sources_path = file.path(target, "catalogues-sources.yaml"))
    }
  )
  expect_equal(sort(selected), sort(as.vector(outer(ROS_AVAILABLE_GEARS, ROS_AVAILABLE_FORM_VERSIONS, paste))))
  expect_true(length(read_ros_catalogue_snapshot(snapshot, list(model))) > 0)
})
