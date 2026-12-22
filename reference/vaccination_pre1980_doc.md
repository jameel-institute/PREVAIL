# Pre-1980 Routine Coverage Assumptions From the Method Document

Introduction year, starting coverage and 1970 coverage by disease,
income group and WHO region, transcribed from the pre-1980 tables of the
historical coverage method document and used to back-fill routine
coverage before 1980 in
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md).
Built by `data-raw/pre1980_backfill.R`.

## Usage

``` r
vaccination_pre1980_doc
```

## Format

A data frame of 72 rows with columns:

- disease:

  `"measles"`, `"diphtheria"` or `"pertussis"`.

- income_group:

  World Bank income group, as in
  [vaccination_pre1980](https://jameel-institute.github.io/PREVAIL/reference/vaccination_pre1980.md).

- who_region:

  WHO region (`AFRO`, `AMRO`, `EMRO`, `EURO`, `SEARO`, `WPRO`).

- introduction_year:

  First number in the document's introduction year (`"1970s"` is 1970).

- starting_coverage_percent:

  Coverage in the introduction year, percent.

- coverage_1970_percent:

  Coverage in 1970, percent ("\<10\\" is taken as 5).

- introduction_text,starting_coverage_text,coverage_1970_text:

  The document's text, kept verbatim.

## Source

OJ's method document, tab pre_1980.
