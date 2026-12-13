# ros.form.model

[![Build](https://img.shields.io/github/actions/workflow/status/ultreia-io/ros.form.model/R-CMD-check-linux-release.yaml?branch=develop&label=Build&logo=githubactions&logoColor=white)](https://github.com/ultreia-io/ros.form.model/actions/workflows/R-CMD-check-linux-release.yaml?query=branch%3Adevelop)
[![Website](https://img.shields.io/badge/website-documentation-blue?logo=readthedocs&logoColor=white)](https://ultreia-io.github.io/ros.form.model/index.html)
[![License](https://img.shields.io/badge/license-GPL--3-blue?logo=gnu&logoColor=white)](https://github.com/ultreia-io/ros.form.model/blob/main/LICENSE)

[![Latest release](https://img.shields.io/github/v/release/ultreia-io/ros.form.model?sort=date&label=Latest%20release&color=blue&logo=github&logoColor=white)](https://github.com/ultreia-io/ros.form.model/releases/latest)
[![CRAN release](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fcrandb.r-pkg.org%2Fros.form.model&query=%24.Version&label=CRAN%20release&color=brightgreen&logo=r&logoColor=white)](https://CRAN.R-project.org/package=ros.form.model)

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

The same model can be shared across the tools below. `ros.form.model` also loads the official IOTC code lists and private ROS registries from `data.iotc.org`. Tools that use these catalogues can save the prepared catalogues in an RDS file for later runs.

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

## Guides

### Forms

1. [Load a form model](https://ultreia-io.github.io/ros.form.model/articles/form-01-load.html) — select the gear and version and load the model in R.
2. [Inspect a form model](https://ultreia-io.github.io/ros.form.model/articles/form-02-inspect.html) — inspect worksheets, fields and keys.
3. [Split a workbook by trip](https://ultreia-io.github.io/ros.form.model/articles/form-03-split.html) — write one workbook per observed trip.

### Catalogues

1. [Find a catalogue record](https://ultreia-io.github.io/ros.form.model/articles/catalogue-01-use.html) — look up a species code or find a vessel by name.
2. [Save and reuse catalogues](https://ultreia-io.github.io/ros.form.model/articles/catalogue-02-save.html) — repeat a search offline with the same catalogue data.

## Further information

* [Function reference](https://ultreia-io.github.io/ros.form.model/reference/index.html).
* [Contributing](https://ultreia-io.github.io/ros.form.model/CONTRIBUTING.html).
* [Maintainer guide](https://ultreia-io.github.io/ros.form.model/DEVELOPMENT.html).
* [CI workflows](https://ultreia-io.github.io/ros.form.model/CI.html).

## Related packages

* [form.model](https://ultreia-io.github.io/form.model/) reads the form definitions, retrieves catalogue tables and matches catalogue values.
* [form.tools](https://ultreia-io.github.io/form.tools/) provides the workbook splitter that writes one ROS workbook per trip.
