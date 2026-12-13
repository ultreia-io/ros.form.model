# ros.form.model 0.8.0

* [dependencies] Require form.model 0.14.0.
* [catalogues] Register catalogue aliases through `form.model::create_catalogue()`.
* [models] Report invalid trip ID formats as warnings for LL and PS forms from 4.0.0 to 4.2.0.
* [ci] Reuse the checked package across platform checks, site builds and releases.
* [docs] Document the CI workflows.

# ros.form.model 0.7.0

* [dependencies] Require form.model 0.12.0.
* [feature] Save and reuse prepared ROS catalogues as RDS files.
* [feature] Build the ROS code-list catalogue with `write_ros_catalogue()`.
* [feature] Read the ROS code-list manifest with `read_ros_code_list_manifest()`.
* [feature] List the catalogue tables required by ROS models with `get_ros_catalogue_table_ids()`.
* [catalogues] Use official IOTC catalogue sources by default.
* [catalogues] Provide separate Ultreia.io sources and caches.
* [models] Use `refs_biology.all_species` for species lookups.
* [models] Move trip ID patterns to the `pattern_warning` rule in ros.form.validation.
* [docs] Update the guides to use the official IOTC catalogues.

# ros.form.model 0.6.0

* [dependencies] Require form.model 0.11.0.
* [dependencies] Require form.tools 0.5.1.
* [feature] Load searchable catalogues for all supported ROS forms with `load_ros_catalogues()`.
* [feature] `prepare_ros_catalogue_snapshot()` now includes all supported forms by default.
* [docs] Organize the guides into three form walkthroughs and two catalogue walkthroughs.

# ros.form.model 0.5.0

* [dependencies] Require form.model 0.10.0 and form.tools 0.5.0.
* [feature] Replace `ros_form()` with `load_ros_form_model(gear, form_version)`.
* [feature] Use `ROS_GEAR_LL` and `ROS_GEAR_PS` to select the gear.
* [feature] Configure catalogue sources separately from table and lookup definitions.
* [feature] Use `form.model::write_form_catalogue_snapshot()` to save a snapshot for one or more ROS forms.
* [feature] Split a multi-trip workbook into one workbook per fishing trip.
* [docs] Add practical guides for ROS forms and catalogues.

# ros.form.model 0.4.0

* [feature] Integrate the catalogue lookups and reference snapshots from `ros.form.references` into `ros.form.model`.
* [feature] Specify how each ROS field is matched to its code list or registry.
* [feature] Allow longline branchline and bite-off records without a configuration ID, and warn when a row contains no details.
* [dependencies] Require `form.model` 0.7.0 from CRAN.
* [tests] Check all supported ROS form versions, catalogue lookups and reference snapshots.
* [docs] Add Getting started and Terminology guides, form model downloads and a private catalogue configuration example.
* [build] Improve CI for package checks, releases and website builds.

# ros.form.model 0.3.0

* Add LL 4.2.0 fields for buoy counts, floatline lengths and branchline distance.
* Update LL 4.2.0 mitigation fields and PS 4.2.0 specimen fields.
* Correct form version declarations for LL and PS 4.1.0 and 4.2.0.

# ros.form.model 0.2.0

* Define primary keys for ROS table sheets.
* Declare code lists and registries separately, with field-level checks in all six models.
* Align the V4 data-source reference with the IOTC catalogue.
* Document the code-list and registry inventory.
* Update `form.model` from 0.3.1 to 0.4.0.

# ros.form.model 0.1.1

* Update dependency from `form.model` 0.3.0 to 0.3.1.
* Prepare for CRAN submission: include generated help, preserve the vignette index and update maintainer details.
* Improve website branding, GitHub navigation and contributor guidance.
* Update Linux CI containers and website dependency caching.

# ros.form.model 0.1.0

* Provide LL and PS form definitions for versions 3.3.0, 4.0.0 and 4.1.0.
* Describe sheets, fields, cell locations and validation constraints.
* Load and inspect definitions using `form.model` 0.3.0.
* Provide usage guides and automated releases.
