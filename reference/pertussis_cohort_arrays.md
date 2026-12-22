# Pertussis Protection and Waning by Birth Cohort

Whole-cell and acellular vaccine differ in protection and above all in
how long it lasts (whole-cell 8 + 16 years, acellular 4 + 8), and many
countries switched from one to the other (China from 2007), so cohorts
primed with whole-cell vaccine keep whole-cell waning for life. The
model's strata are by dose, not by vaccine, so protection and waning are
given by age group and stratum and recomputed each year: the people of
age `a` in stratum of dose `d` in year `Y` were born in `Y - a` and had
dose `d` in `Y - a` (primary doses) or
`Y - a + floor(age of the booster)` (see
[`pertussis_dose_type()`](https://jameel-institute.github.io/PREVAIL/reference/pertussis_dose_type.md)).
Up to 0.2.0.9000 every cohort took the type of the country's current
schedule.

## Usage

``` r
pertussis_cohort_arrays(cohort, year, n_risk = 1)
```

## Arguments

- cohort:

  Element `history$pertussis_cohort` of the parameter list: the strata
  of both vaccines (`ap`, `wp`, from
  [`vaccine_strata_parameters()`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_strata_parameters.md)),
  `switch_year`, `booster_codes`, `booster_ages`, `current` and `ages`
  (lower age of each age group).

- year:

  Calendar year.

- n_risk:

  Number of risk groups.

## Value

A list with `age_vaccination_beta_modifier` (age by stratum by risk
group), `short_term_waning` and `long_term_waning` (age by stratum,
daily probabilities).
