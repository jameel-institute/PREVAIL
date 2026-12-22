# Start Year of Each DTP Booster

Booster coverage before WHO's data start in 2018 is back-filled from a
start year (see
[`backfill_booster_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_booster_coverage.md)).
With `booster_since = "history"` each booster takes the documented start
year in
[dtp_booster_history](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_history.md)
for the disease, country and its scheduled age (for example the United
Kingdom's preschool pertussis booster from 2001, Sweden's from 2007). A
booster without a documented year starts in `default_year` (1980) in
high- and upper-middle-income countries, and in low- and
lower-middle-income countries in the first year with reported coverage
of that booster (of any booster of the country if it has none reported;
2018, the first year of WHO's booster coverage data, if the country
reports none). Most low- and lower-middle-income countries added the
second-year, school-entry and adolescent boosters after 2005, and WHO
recommended all three only in 2017 (WHO, Wkly Epidemiol Rec
2017;92:417-36), so a 1980 start gave school-age Td at DTP3 coverage to
cohorts that never had it. A number gives every booster that year, as
before. A history row with `year_type` `"at_or_before"` (a year by which
the booster was given, as from WHO's introduction flags, which start in
2002) only moves the default year earlier.

## Usage

``` r
booster_start_years(
  boosters,
  iso,
  disease,
  booster_since = "history",
  history = PREVAIL::dtp_booster_history,
  default_year = 1980,
  routine_vaccination = PREVAIL::WHO_vaccination_routine
)
```

## Arguments

- boosters:

  Output of
  [`dtp_booster_schedule()`](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_schedule.md).

- iso:

  Country code.

- disease:

  Disease name.

- booster_since:

  `"history"` or a year.

- history:

  Booster history table. Default
  [dtp_booster_history](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_history.md).

- default_year:

  Year used where the history has no row, in high- and
  upper-middle-income countries. Default 1980.

- routine_vaccination:

  WHO routine coverage data, for the first year of reported booster
  coverage.

## Value

One start year per booster.
