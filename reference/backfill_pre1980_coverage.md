# Back-fill Routine Coverage Before the First WUENIC Year

Adds pre-1980 rows to routine coverage, dose by dose, from each dose's
own first reported year. The ramp is linear in three points: coverage 0
at the introduction year, the method doc's 1970 coverage, then the
dose's first reported value at its first reported year. The 1970 value
is capped at the first reported value, so that the ramp does not rise
and then fall, except where a fall is documented (pertussis in Great
Britain, Ireland, Sweden and West Germany after the 1970s vaccine
scares, `fell_before_first_report` in
[vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md)).
The introduction year is the doc's for the country's WHO region and
income group, or a documented country year
([vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md)).
If the doc has no 1970 value or introduction is in 1970 or later,
coverage ramps from 0 at introduction straight to the first reported
value.

## Usage

``` r
backfill_pre1980_coverage(
  processed_vaccination,
  disease,
  iso,
  year_start,
  doc = PREVAIL::vaccination_pre1980_doc,
  introduction_years = PREVAIL::vaccination_introduction_years,
  max_first_year = 1995,
  reported = NULL,
  scale_up_years = 5
)
```

## Arguments

- processed_vaccination:

  Routine coverage (percent) with columns `year`, `dose_order` and
  `coverage`.

- disease:

  Disease name (lowercase).

- iso:

  3-letter ISO country code.

- year_start:

  First model year.

- doc, introduction_years:

  Tables like
  [vaccination_pre1980_doc](https://jameel-institute.github.io/PREVAIL/reference/vaccination_pre1980_doc.md)
  and
  [vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md).

- max_first_year:

  Latest first reported year of a second or later dose that is still
  back-filled.

- reported:

  Coverage before overrides, or `NULL`; where an override lowers a
  dose's first value the years before are back-filled to the reported
  value.

- scale_up_years:

  Years over which a later dose with a documented introduction year
  reaches its first reported value.

## Value

`processed_vaccination` with extra rows before each dose's first
reported year.

## Details

A ramp from an introduction year before `year_start` (1950) starts at
its value in `year_start`: Great Britain's diphtheria ramp from 1941
gives coverage above zero in 1950 (up to 0.2.0.9000 introduction was
moved to 1950 at zero coverage, so cohorts born in the early 1950s were
nearly unvaccinated). Second and later doses whose first reported year
is after `max_first_year` (1995) are not back-filled; a first dose
always is, as is a dose borrowed from a predecessor or parent state
before the country's first report (see
[`borrow_proxy_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/borrow_proxy_coverage.md)).

For measles only the first dose follows this ramp: the second dose
(MCV2), introduced decades after the first, starts at its own first
report, unless
[vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md)
gives its introduction year. Then it rises linearly from 0 at
introduction to its first reported value over `scale_up_years` (5, or by
its first report if that is sooner), and is held there until its first
report (WUENIC reports MCV2 from 2000, while Sweden and Finland gave it
from 1982, the United States from 1989 and Great Britain from 1996). A
linear scale-up from zero follows EPI50 (Shattock et al. 2024), which
ramps coverage over the six years 1974-80. Coverage of a dose does not
exceed that of the dose before it in the same year. Boosters (doses 4
and over) are not back-filled.
