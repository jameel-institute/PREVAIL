# Waning Rates by Age Group and Stratum

The model takes vaccine waning rates by age group and vaccination
stratum (so that, for example, pertussis cohorts primed with whole-cell
vaccine can wane as whole-cell). A vector with one rate per stratum is
repeated for every age group; a matrix is returned as it is.

## Usage

``` r
waning_by_age(x, n_age)
```

## Arguments

- x:

  Rates: a vector (one per stratum) or a matrix (age group by stratum).

- n_age:

  Number of age groups.

## Value

A matrix with \`n_age\` rows.
