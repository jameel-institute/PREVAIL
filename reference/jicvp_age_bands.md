# Which Wider Age Band Each Age Group Falls In

Works out, from a history's own age breaks, which of a set of wider age
bands each of its age groups belongs to. The bands have to be built out
of whole age groups, so that no age group is split between two of them.

## Usage

``` r
jicvp_age_bands(age_breaks, n_src, lower)
```

## Arguments

- age_breaks:

  The history's `age_breaks`: lower bounds separated by semicolons and
  ending in `Inf` for a run in age bands, or one entry per age group for
  a run at single years of age, where the groups are ages 0 to 100.

- n_src:

  How many age groups the history has, which says which of the two
  `age_breaks` is.

- lower:

  Lower bounds of the target bands, for example
  `c(0:4, seq(5, 80, by = 5))` for single years of age under five and
  five-year bands above.

## Value

A list with `group` (the band each age group falls in), `n_band`,
`n_src`, `breaks` (the new age break string), `width` and `src_width`
(the width in years of each band and of each age group, the open-ended
last one running to 101 as the model's do; see
[`model_aging_rate()`](https://jameel-institute.github.io/PREVAIL/reference/model_aging_rate.md))
and `indicator`, a band-by-age-group matrix of ones and zeros that does
the summing.
