# Start Years of DTP Booster Doses

Documented years from which a country gave a pertussis-containing
booster dose at a given age, used to set when each modelled booster
starts (see
[`booster_start_years()`](https://jameel-institute.github.io/PREVAIL/reference/booster_start_years.md)).
A booster in the latest WHO schedule matches a row when its age is
within `age_min` to `age_max`; for boosters without a row see
[`booster_start_years()`](https://jameel-institute.github.io/PREVAIL/reference/booster_start_years.md).
Built by `data-raw/dtp_booster_history.R` from the pertussis vaccination
history notes and, for diphtheria, the ESEN/ESEN2 schedules, national
sources and WHO introduction flags (`data-raw/diph_boosters_2026.csv`).

## Usage

``` r
dtp_booster_history
```

## Format

A data frame with columns `disease`, `iso3`, `age_min`, `age_max`
(years), `from_year`, `source`, `note` and `year_type`
(`"introduction"`, the start year, or `"at_or_before"`, a year by which
the booster was given).

## Source

Sources are given by row in the `source` column.
