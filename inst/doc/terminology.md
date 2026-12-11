# Terminology

## Main concepts

| Term       | Meaning                                                              |
| ---------- | -------------------------------------------------------------------- |
| ROS        | The IOTC Regional Observer Scheme.                                   |
| Form       | An Excel workbook used to report observations.                       |
| Form model | A YAML definition of the form's expected structure and constraints.  |
| Consumer   | Software that uses a form model, such as an exporter or a validator. |

## Selecting a form model

| Term         | Meaning                                                    |
| ------------ | ---------------------------------------------------------- |
| Gear         | Longline (LL) or purse seine (PS).                         |
| Form version | The explicit version of a ROS form definition.             |
| Sheet        | A named worksheet described by the form model.             |
| Field        | One declared value, located in a cell or a table column.   |
| Layout       | The positions of fixed cells or the start of a data table. |

### Constraints and keys

| Term        | Meaning                                                            |
| ----------- | ------------------------------------------------------------------ |
| Constraint  | A requirement on a field or record.                                |
| Primary key | Fields whose combined values identify a record within a sheet.     |
| Parent key  | Fields linking a record to a record in another sheet.              |
| Unique key  | Fields whose combined values must be unique when all are supplied. |

### Catalogues

| Term               | Meaning                                                              |
| ------------------ | -------------------------------------------------------------------- |
| Catalogue          | An inventory of catalogue tables and their versions.                 |
| Catalogue table    | Rows of values used by form model consumers.                         |
| Catalogue binding  | The catalogue, table and lookup used by a field.                     |
| Lookup             | A table column and its matching settings.                            |
| Alias              | An alternate value mapped to a canonical value in a catalogue table. |
| Prepared catalogues | Searchable records, aliases and lookup settings that can be saved together in an RDS file. |
| Provenance         | The recorded source paths and checksums of catalogue data.           |

ROS code lists and registries are catalogues. The form model declares the
bindings, and the catalogue configuration supplies the lookup settings.
