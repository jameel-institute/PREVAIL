# Recent Doses by Single Year of Age

The share of each single year of age that received a dose (routine or
campaign) in the past 1, 2 and 5 years, at the start of each of `years`.
Time since a dose is lost in the model's strata, which wane at a
constant rate, so it is computed from the same inputs the model uses:
routine coverage by dose and year, the scheduled age of each dose,
campaign coverage by year and age, and the coverage multipliers of
[`adjust_routine_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/adjust_routine_coverage.md)
(campaign coverage is taken as reported, as in the model).

## Usage

``` r
recent_doses(params, years, windows = c(1, 2, 5), max_age = 100)
```

## Arguments

- params:

  Parameter list from
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md)
  (with its `history` element).

- years:

  Years at whose start the shares are computed.

- windows:

  Windows in years. Default 1, 2 and 5.

- max_age:

  Oldest single year of age. Default 100.

## Value

A data frame with columns `year`, `age` (0 to `max_age`) and, for each
window `w`, `dose_<w>y`; for pertussis also `ap_<w>y` and `wp_<w>y`.

## Details

Someone aged `a` at the start of year `Y` is taken to be `a + 0.5` years
old. A routine dose scheduled at age `s` was given `a + 0.5 - s` years
ago, in the year that many years before `Y`, and is recent if that is
more than 0 and at most the window. Doses form a chain, so the share
with a recent routine dose is the cumulative coverage of the earliest
recent dose. A campaign in year `y` reached those it covered at that age
`Y - y - 0.5` years ago. Routine and campaign doses are taken as
independent.

For pertussis, doses are also split by vaccine (see
[`pertussis_dose_type()`](https://jameel-institute.github.io/PREVAIL/reference/pertussis_dose_type.md)),
as the model does by birth cohort (see
[`pertussis_cohort_arrays()`](https://jameel-institute.github.io/PREVAIL/reference/pertussis_cohort_arrays.md)).
