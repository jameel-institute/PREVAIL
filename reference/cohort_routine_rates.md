# Routine Vaccination Rates for One Birth Cohort Under Annual Cohort Ageing

With annual cohort ageing a birth cohort spends its year of birth in age
group 0 (entering through the year) and each later calendar year in the
next group, so a rate in age group \`a\` and year \`y\` applies to one
cohort only. This finds, dose by dose, the constant daily probabilities
that take the cohort's cumulative coverage to its targets, following the
cohort through each year with births spread evenly over the year of
birth and each dose given only to those who hold the dose before it (as
the model does). A cohort reaches scheduled age \`s\` in its calendar
year of age \`floor(s)\` for a share \`1 - (s - floor(s))\` of its
members and in the next for the rest, so dose \`d\` is given in those
two age groups, with the coverage of the calendar year in which each
part reaches the age: by the end of age group \`floor(s)\` the cohort
reaches \`(1 - f) \* target\[1, d\]\`, and by the end of the next \`(1 -
f) \* target\[1, d\] + f \* target\[2, d\]\`, with \`f = s - floor(s)\`.
Targets that cannot be reached (more than hold the dose before) are
reached as far as possible.

## Usage

``` r
cohort_routine_rates(targets, ages)
```

## Arguments

- targets:

  Matrix with two rows (coverage of each dose in the two calendar years
  in which the cohort reaches its scheduled age) and one column per
  dose: cumulative coverage, each dose's share of the cohort.

- ages:

  Scheduled age of each dose in years.

## Value

Matrix of daily probabilities, one row per age group from 0 and one
column per dose.
