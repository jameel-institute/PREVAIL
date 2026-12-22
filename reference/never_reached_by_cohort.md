# Never-Reached Share by Birth Cohort

The share of each birth cohort that campaigns reach only after everyone
else
([`sia_stratum_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/sia_stratum_coverage.md)),
as a mix between a fixed share (`base`, DynaMICE's 7.7\\ birth year, the
country-specific zero-dose share): \\h = (1 - u) \\ base + u (1 -
DTP1)\\. DTP1 before its first report takes the first reported value,
and after the last the last.

## Usage

``` r
never_reached_by_cohort(
  iso,
  years,
  mix,
  base = 0.077,
  routine_vaccination = PREVAIL::WHO_vaccination_routine
)
```

## Arguments

- iso:

  Country code.

- years:

  Birth years.

- mix:

  The mix `u`, between 0 and 1.

- base:

  Fixed share. Default 0.077.

- routine_vaccination:

  WHO routine coverage data.

## Value

Shares named by birth year.
