# Length of the Endemic Burn-In

Resolves the \`burn_in_years\` argument of the wrappers: \`"default"\`
is no burn-in for measles and 100 years for diphtheria and pertussis
(see \[endemic_burn_in()\]).

## Usage

``` r
resolve_burn_in_years(burn_in_years, disease)
```

## Arguments

- burn_in_years:

  \`"default"\` or a number of years (0 for none).

- disease:

  Disease name.

## Value

Number of years.
