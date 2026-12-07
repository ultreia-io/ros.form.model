# ros.form.model

[![Build](https://img.shields.io/github/actions/workflow/status/ultreia-io/ros.form.model/Build.yaml?branch=develop&label=Build&logo=githubactions&logoColor=white)](https://github.com/ultreia-io/ros.form.model/actions/workflows/Build.yaml?query=branch%3Adevelop)
[![Website](https://img.shields.io/badge/website-documentation-blue?logo=readthedocs&logoColor=white)](https://ultreia-io.github.io/ros.form.model/index.html)
[![License](https://img.shields.io/badge/license-GPL--3-blue?logo=gnu&logoColor=white)](https://github.com/ultreia-io/ros.form.model/blob/main/LICENSE)

[![Latest release](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fapi.github.com%2Frepos%2Fultreia-io%2Fros.form.model%2Freleases%2Flatest&query=%24.tag_name&label=Latest%20release&color=blue&logo=github&logoColor=white)](https://github.com/ultreia-io/ros.form.model/releases/latest)
![CRAN release](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fcrandb.r-pkg.org%2Fros.form.model&query=%24.Version&label=CRAN%20release&color=brightgreen&logo=r&logoColor=white)

[![Coverage develop](https://img.shields.io/codecov/c/github/ultreia-io/ros.form.model/develop?label=coverage%20develop&logo=codecov)](https://app.codecov.io/gh/ultreia-io/ros.form.model/tree/develop)
[![Coverage main](https://img.shields.io/codecov/c/github/ultreia-io/ros.form.model/main?label=coverage%20main&logo=codecov)](https://app.codecov.io/gh/ultreia-io/ros.form.model/tree/main)

## About this project

> `ros.form.model` supplies versioned ROS form models and catalogue configuration for longline and purse-seine data.

Read the [Terminology](https://ultreia-io.github.io/ros.form.model/terminology.html) for the concepts used throughout this project.

A ROS form is an Excel workbook used to report observations to the Indian Ocean Tuna Commission.

Its form model describes the expected sheets, fields, cell locations, keys and constraints in YAML.

The package provides form definitions for both LL and PS across all supported versions (3.3.0, 4.0.0, 4.1.0 and 4.2.0).

## How ROS form models are used

Choose a gear and form version to load the corresponding ROS form model. Use `form.model` to inspect its structure.

The same model can be shared across the tools below. `ros.form.model` also configures the IOTC code lists and ROS registries used by each model. Tools that use these catalogues can save a snapshot of the required tables, aliases and lookup settings for later runs.

| Name              | Purpose                                                                            | Sources                                                                                                   |
| ----------------- | ---------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| Validator         | Checks submitted ROS workbooks and produces reports.                               | [ros.form.validation project](https://ultreia-io.github.io/ros.form.validation/)                          |
| Exporter          | Fills ROS workbooks with ObServe trip data.                                        | [ros.form.observe project](https://ultreia-io.github.io/ros.form.observe/)                                |
| Workbook splitter | Splits a ROS workbook containing several fishing trips into one workbook per trip. | [Split a workbook by trip guide](https://ultreia-io.github.io/ros.form.model/articles/form-03-split.html) |
| Importer          | Imports ROS forms into the ROS database.                                           | Planned                                                                                                   |

## Install and use

Once `ros.form.model` is available on CRAN (publication pending), install it with R.

```r
install.packages("ros.form.model")
```

To install from GitHub, use `pak`. Install it first if you don’t already have it.

```r
install.packages("pak")
```

To install the latest release from GitHub, use this command.

```r
pak::pkg_install("ultreia-io/ros.form.model@*release")
```

To try the development version, use the `develop` branch.

```r
pak::pkg_install("ultreia-io/ros.form.model@develop")
```

Load `ros.form.model` at the start of each R session where you use it.

```r
library(ros.form.model)
```

## Docs

1. [Understand ROS form models](https://ultreia-io.github.io/ros.form.model/doc-01-form-overview.html) — see how tools use ROS form models and where to find the reference.
2. [Understand ROS catalogues](https://ultreia-io.github.io/ros.form.model/doc-02-catalogue-overview.html) — see what the ROS catalogues contain and which source to use.

## Guides

### Forms

1. [Load a form model](https://ultreia-io.github.io/ros.form.model/articles/form-01-load.html) — select the gear and version and load the model in R.
2. [Inspect a form model](https://ultreia-io.github.io/ros.form.model/articles/form-02-inspect.html) — inspect worksheets, fields and keys.
3. [Split a workbook by trip](https://ultreia-io.github.io/ros.form.model/articles/form-03-split.html) — write one workbook per observed trip.

### Catalogues

1. [Use ROS catalogues](https://ultreia-io.github.io/ros.form.model/articles/catalogue-01-use.html) — load the catalogues used by a form and look up a value.
2. [Configure catalogue sources](https://ultreia-io.github.io/ros.form.model/articles/catalogue-02-sources.html) — use a different account, server or local directory.
3. [Save and reuse a snapshot](https://ultreia-io.github.io/ros.form.model/articles/catalogue-03-snapshot.html) — save the catalogue data and lookup settings for a later run.
4. [Explore catalogue records](https://ultreia-io.github.io/ros.form.model/articles/catalogue-04-search.html) — inspect aliases, narrow down several matches and filter a table.

## Further information

* [Function reference](https://ultreia-io.github.io/ros.form.model/reference/index.html).
* [Contributing](https://ultreia-io.github.io/ros.form.model/CONTRIBUTING.html).
* [Maintainer guide](https://ultreia-io.github.io/ros.form.model/DEVELOPMENT.html).

## Related packages

* [form.model](https://ultreia-io.github.io/form.model/) reads the form definitions, retrieves catalogue tables and matches catalogue values.
* [form.tools](https://ultreia-io.github.io/form.tools/) provides the workbook splitter that writes one ROS workbook per trip.
