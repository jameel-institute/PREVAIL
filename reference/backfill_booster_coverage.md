# Coverage of DTP Booster Doses

WHO booster coverage (the 4th to 6th diphtheria-containing doses) only
starts in 2018. Before the first year with data, each booster's coverage
is taken as the same share of DTP3 coverage as in its first years with
data (the mean over up to three years), from `booster_since` on, and
zero before that. This keeps a booster that was already routine in 2018
for the earlier cohorts that serosurveys sample. Where a booster was
introduced recently, set `booster_since` to its introduction year, or
give coverage directly with `custom_routine_vaccination`.

## Usage

``` r
backfill_booster_coverage(
  routine_coverage,
  years,
  booster_since = 1980,
  reported = TRUE,
  unreported_share = 0.95
)
```

## Arguments

- routine_coverage:

  Matrix from
  [`routine_dose_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/routine_dose_coverage.md)
  (proportions; doses 1 to 3 then the boosters).

- years:

  Model years.

- booster_since:

  First year in which boosters can be given before their coverage data
  start: one year for every booster, or one per booster (doses 4
  onwards, in order).

- reported:

  Logical, one per booster: does WHO report its coverage? Default `TRUE`
  for all.

- unreported_share:

  Coverage of a booster without reported coverage, as a share of the
  dose before it.

## Value

`routine_coverage` with booster coverage filled in before its data, and
no dose above the one before it.

## Details

A booster in the schedule for which WHO reports no coverage
(`reported = FALSE`, see
[`dtp_booster_schedule()`](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_schedule.md))
takes `unreported_share` (0.95) of the coverage of the dose before it
from `booster_since` on: where WHO does report booster coverage (2018
onwards), it is a median 94-96\\ 81-100\\
