# Annual Cohort Ageing

Moves everyone up one single year of age, as on 1 January: age group 1
(age 0) empties, group `a` takes what was in group `a - 1`, and the
oldest group (100 and over) keeps its own people and takes group 99.
Between steps births enter age group 1 through the year, so during a
calendar year group `a + 1` holds exactly the cohort born `a` years
earlier, and at the end of the year (before the step) it holds those
aged `a` in completed years on 1 January.

## Usage

``` r
shift_cohort_array(x)
```

## Arguments

- x:

  Array with age as its first dimension.

## Value

`x` with every age moved up one group.

## Details

The model's own ageing is a daily exit from each age group at rate
1/365, which spreads a birth cohort over ages (after `T` years the true
age of a group has a standard deviation of about the square root of
`T + 1`, 4.6 years at age 20), so steps between cohorts in vaccine
introduction, second doses and campaigns were blurred.
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
sets the model's ageing rate to zero and calls this at the end of every
year.
