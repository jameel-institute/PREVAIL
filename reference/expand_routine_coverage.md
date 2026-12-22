# Pre-1980 Routine Coverage

Applies the documented overrides and the pre-1980 back-fill to a
country's routine coverage.

## Usage

``` r
expand_routine_coverage(
  processed_vaccination,
  disease,
  iso,
  year_start,
  doc = PREVAIL::vaccination_pre1980_doc,
  introduction_years = PREVAIL::vaccination_introduction_years,
  overrides = PREVAIL::vaccination_overrides
)
```

## Arguments

- processed_vaccination:

  Routine coverage (percent).

- disease:

  Disease name (lowercase).

- iso:

  3-letter ISO country code.

- year_start:

  First model year.

- doc, introduction_years, overrides:

  Tables like
  [vaccination_pre1980_doc](https://jameel-institute.github.io/PREVAIL/reference/vaccination_pre1980_doc.md),
  [vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md)
  and
  [vaccination_overrides](https://jameel-institute.github.io/PREVAIL/reference/vaccination_overrides.md).

## Value

Routine coverage with pre-1980 rows added.
