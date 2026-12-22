# Build the Vaccination Rate Array

Converts routine coverage by dose and supplementary immunisation
activity (SIA) coverage into the daily vaccination probabilities the
model uses, indexed by age group, the stratum people are vaccinated out
of, risk group and year.

## Usage

``` r
build_vaccination_rates(
  routine_coverage,
  dose_ages,
  sia,
  years,
  n_vacc,
  population,
  aggregate_age,
  new_age_breaks,
  coverage_accuracy = 1,
  annual_ageing = FALSE,
  mcv2_reach = 0
)
```

## Arguments

- routine_coverage:

  Matrix from
  [`routine_dose_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/routine_dose_coverage.md).

- dose_ages:

  Matrix from
  [`routine_dose_ages()`](https://jameel-institute.github.io/PREVAIL/reference/routine_dose_ages.md).

- sia:

  Data frame of SIA coverage with columns `year`, `age` (single years)
  and `coverage` (proportion), and optionally `coverage_zero_dose` and
  `coverage_vaccinated`, or `NULL`.

- years:

  Model years.

- n_vacc:

  Number of vaccination strata.

- population:

  Matrix of population by year (rows) and single year of age (columns, 0
  to 100).

- aggregate_age, new_age_breaks:

  Age structure of the model.

- coverage_accuracy:

  Multiplier on the odds of vaccination.

- annual_ageing:

  Logical; does the model age cohorts once a year (single years of age
  only)? Default `FALSE`.

- mcv2_reach:

  Measles only: how far dose 2 reaches children without dose 1, between
  0 (default, dose 2 only after dose 1) and 1 (dose 2 independent of
  dose 1); see
  [`mcv2_reach_split()`](https://jameel-institute.github.io/PREVAIL/reference/mcv2_reach_split.md).
  Those reached are given one dose, out of the unvaccinated stratum, at
  the age of dose 2. With annual ageing the split uses the cohort's
  dose-1 coverage and its dose-2 coverage in each of the two years it
  reaches the dose-2 age
  ([`cohort_routine_rates()`](https://jameel-institute.github.io/PREVAIL/reference/cohort_routine_rates.md));
  otherwise both of the same year, as the conditional rates are.

## Value

A data frame with columns `dim1` (age group), `dim2` (stratum left),
`dim3`, `dim4` (year index), `year` and `value` (daily probability),
holding non-zero entries only.

## Details

Routine doses are given in the model age group that contains the
scheduled age, at the rate that makes the share vaccinated on leaving
that group equal to the reported coverage (see
[`coverage_to_daily_rate()`](https://jameel-institute.github.io/PREVAIL/reference/coverage_to_daily_rate.md)).
With annual cohort ageing (`annual_ageing = TRUE`, single years of age)
a cohort reaches a scheduled age `s` in its calendar year of age
`floor(s)` for a share `1 - (s - floor(s))` of its members and in the
next for the rest, so the dose is split between those two age groups,
each part at the coverage of the calendar year it reaches the age in,
and the rates are solved cohort by cohort so that the cohort's coverage
of every dose reaches its target, with each dose given only to holders
of the one before (see
[`cohort_routine_rates()`](https://jameel-institute.github.io/PREVAIL/reference/cohort_routine_rates.md)).
Doses are counted per person: each cohort is offered the doses in force
when it reaches their ages, and the k-th of them moves people from k - 1
to k doses (a school booster for a cohort too old for a toddler booster
that started the same year is its fourth dose); MCV1 at 9 months is
given to a quarter of the cohort in its year of birth and three quarters
in the year after. Dose 1 moves people out of the unvaccinated stratum.
Dose `d > 1` moves people out of both strata of dose `d - 1`, at the
rate that reproduces the coverage of dose `d` among those who have had
dose `d - 1`.

An SIA is applied in its year at the rate that reaches its coverage
within the year, in every stratum that can still receive a dose. Its
coverage by single year of age is averaged over the model age group,
weighted by population, before it is converted to a rate. Where `sia`
has `coverage_zero_dose` and `coverage_vaccinated` columns (see
[`sia_stratum_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/sia_stratum_coverage.md)),
the unvaccinated and vaccinated strata take those coverages instead.
