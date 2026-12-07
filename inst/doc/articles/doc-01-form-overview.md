# Docs 1 — Understand ROS form models

A ROS form model describes the layout and constraints of a particular workbook. The validator uses it to check submissions, the exporter uses it to populate workbooks, and the splitter uses it to keep related records together.

## Choose a model for your workbook

Use the model for the workbook’s fishing gear and form version. `ros.form.model` includes models for longline and purse seine. [Load a form model](https://ultreia-io.github.io/ros.form.model/articles/form-01-load.html) shows how to check the available versions, select a model and download its YAML definition.

## Find the details you need

Use [Inspect a form model](https://ultreia-io.github.io/ros.form.model/articles/form-02-inspect.html) to locate a field, see where worksheet data begins or find the keys used to link records. Use [Split a workbook by trip](https://ultreia-io.github.io/ros.form.model/articles/form-03-split.html) to turn one submission with several trips into separate workbooks.

For the YAML syntax, worksheet properties, constraints and downloadable schema, see the [Form model reference in form.model](https://ultreia-io.github.io/form.model/model-specification.html).

## What’s next?

In [Load a form model](https://ultreia-io.github.io/ros.form.model/articles/form-01-load.html), you’ll select the gear and version for a workbook and load its model in R.
